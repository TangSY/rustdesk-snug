import Darwin
import Foundation
import RemoteRustDesk
import RustDeskSnugCore

/// 只读原版进程实际打开的当前日志。目录名由原版的启动角色决定。
package struct RustDeskCaptureLog {
    private struct FileID: Equatable {
        let device: Int32
        let inode: UInt64

        init(_ info: stat) {
            device = info.st_dev
            inode = info.st_ino
        }
    }

    private struct LogFile {
        let url: URL
        let handle: FileHandle
        let info: stat

        var id: FileID { FileID(info) }
        var size: UInt64 { UInt64(info.st_size) }

        static func open(_ url: URL) throws -> Self? {
            let fd = Darwin.open(url.path, O_RDONLY | O_NOFOLLOW | O_NONBLOCK | O_CLOEXEC)
            guard fd >= 0 else {
                if errno == ENOENT { return nil }
                throw POSIXError(POSIXErrorCode(rawValue: errno) ?? .EIO)
            }
            let handle = FileHandle(fileDescriptor: fd, closeOnDealloc: true)
            return try Self(url: url, handle: handle, info: metadata(for: handle))
        }

        static func metadata(for handle: FileHandle) throws -> stat {
            var info = stat()
            guard fstat(handle.fileDescriptor, &info) == 0, isOwnedLog(info) else { throw POSIXError(.EINVAL) }
            return info
        }

        static func isOwnedLog(_ info: stat) -> Bool {
            info.st_uid == geteuid() && info.st_size >= 0 && info.st_mode & S_IFMT == S_IFREG
        }
    }

    // 当前日志约 16 MiB 轮转。中途启动也要覆盖文件开头的开推记录。
    private static let readLimit: UInt64 = 17 * 1024 * 1024
    private static let files: [URL] = {
        let directory = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/Logs/RustDesk")
        return [directory, directory.appendingPathComponent("server")].map { $0.appendingPathComponent("RustDesk_rCURRENT.log") }
    }()

    private let files: [URL]
    private let parser = RustDeskCaptureParser()
    package private(set) var streams = RustDeskStreams()
    private var capture = RustDeskCapture()
    private var current: (file: LogFile, writerFD: Int32)?
    private var offset: UInt64 = 0
    private var partial = Data()
    private var earliest = Date.distantPast
    package var display: DisplayID? { capture.display }

    package init(files: [URL]? = nil) {
        self.files = files ?? Self.files
    }

    package mutating func reset(since date: Date) {
        earliest = date
        clear()
    }

    private mutating func clear() {
        current = nil
        clearCapture()
    }

    private mutating func clearCapture() {
        streams = RustDeskStreams()
        capture = RustDeskCapture()
        offset = 0
        partial.removeAll()
    }

    package mutating func poll(pid: pid_t, now: Date) throws {
        do {
            var openFailure: Error?
            for url in files {
                let file: LogFile
                do {
                    guard let candidate = try LogFile.open(url) else { continue }
                    file = candidate
                } catch {
                    // GUI 的日志不可读时，仍可独立核验服务进程的日志，反之亦然。
                    openFailure = error
                    continue
                }
                guard let writerFD = verifiedWriter(pid: pid, id: file.id) else {
                    // 文件仍原名留在原处但原进程已停止写入。重新打开也不能回放失去关联前的旧屏。
                    if file.id == current?.file.id { reset(since: max(earliest, now)) }
                    continue
                }
                if file.id != current?.file.id {
                    try followRotation(to: file, now: now)
                }
                if file.size < offset || file.size - offset > Self.readLimit {
                    clearCapture()
                    offset = file.size - min(file.size, Self.readLimit)
                    if offset > 0 {
                        // 开始处可能是半行，先标记它作废。未见到开启和订阅的服务不会被确认。
                        try file.handle.seek(toOffset: offset - 1)
                        if try file.handle.read(upToCount: 1) != Data([0x0A]) { partial = Data([0]) }
                    }
                }
                try read(file.handle, through: file.size, now: now)
                current = (file, writerFD)
                return
            }
            if let openFailure { throw openFailure }
        } catch {
            clear()
            throw error
        }
        // 原版先改名归档，再创建新文件。这一拍无证据，下一拍可核对归档并续读。
        throw POSIXError(.ENOENT)
    }

    private mutating func followRotation(to next: LogFile, now: Date) throws {
        guard let previous = current?.file, previous.url == next.url, try Self.isPredecessor(previous, of: next) else {
            clearCapture()
            return
        }
        let oldSize = UInt64(try LogFile.metadata(for: previous.handle).st_size)
        guard oldSize >= offset, oldSize - offset <= Self.readLimit else {
            clearCapture()
            return
        }
        try read(previous.handle, through: oldSize, now: now)
        if !partial.isEmpty { clearCapture() }
        offset = 0
    }

    private static func isPredecessor(_ previous: LogFile, of next: LogFile) throws -> Bool {
        // 文件名里的时间只有秒精度。用文件创建时间和 inode 确认归档未被跳过。
        let birth = creationTime(previous.info)
        guard birth.0 > 0, creationTime(next.info) > birth else { return false }
        let directory = previous.url.deletingLastPathComponent()
        let archives = try FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil)
        var found = false
        for archive in archives {
            let name = archive.lastPathComponent
            guard name != next.url.lastPathComponent, name.hasPrefix("RustDesk_r"), name.hasSuffix(".log") else { continue }
            var info = stat()
            guard lstat(archive.path, &info) == 0, LogFile.isOwnedLog(info) else { return false }
            if FileID(info) == previous.id {
                found = true
            } else if creationTime(info) >= birth {
                return false
            }
        }
        return found
    }

    private static func creationTime(_ info: stat) -> (Int, Int) {
        (info.st_birthtimespec.tv_sec, info.st_birthtimespec.tv_nsec)
    }

    private mutating func read(_ handle: FileHandle, through size: UInt64, now: Date) throws {
        guard size > offset else { return }
        try handle.seek(toOffset: offset)
        let count = Int(size - offset)
        guard let chunk = try handle.read(upToCount: count), chunk.count == count else { throw POSIXError(.EIO) }
        offset = size
        partial.append(chunk)
        let lines = partial.split(separator: 0x0A, omittingEmptySubsequences: false)
        for line in lines.dropLast() {
            guard let record = parser.parse(Substring(String(decoding: line, as: UTF8.self))),
                  record.date >= earliest, record.date <= now.addingTimeInterval(2) else { continue }
            streams.take(record.event, at: record.date)
            capture.take(record.event)
        }
        partial = Data(lines.last ?? Data.SubSequence())
        if partial.count > 64 * 1024 { throw POSIXError(.EBADMSG) }
    }

    private func verifiedWriter(pid: pid_t, id: FileID) -> Int32? {
        if let current, current.file.id == id, Self.isWriter(pid: pid, fd: current.writerFD, id: id) {
            return current.writerFD
        }
        var descriptors = [proc_fdinfo](repeating: proc_fdinfo(), count: 1024)
        let stride = MemoryLayout<proc_fdinfo>.stride
        let used = descriptors.withUnsafeMutableBytes { buffer in
            proc_pidinfo(pid, PROC_PIDLISTFDS, 0, buffer.baseAddress, Int32(buffer.count))
        }
        guard used > 0 else { return nil }
        return descriptors.prefix(Int(used) / stride).first { entry in
            entry.proc_fdtype == PROX_FDTYPE_VNODE && Self.isWriter(pid: pid, fd: entry.proc_fd, id: id)
        }?.proc_fd
    }

    private static func isWriter(pid: pid_t, fd: Int32, id: FileID) -> Bool {
        var info = vnode_fdinfo()
        let size = Int32(MemoryLayout<vnode_fdinfo>.size)
        guard proc_pidfdinfo(pid, fd, PROC_PIDFDVNODEINFO, &info, size) == size,
              info.pfi.fi_openflags & UInt32(FWRITE) != 0 else { return false }
        return info.pvi.vi_stat.vst_dev == id.device && info.pvi.vi_stat.vst_ino == id.inode
    }
}
