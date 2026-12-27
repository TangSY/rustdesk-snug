import Darwin
import Foundation
import RemoteRustDesk
import RustDeskSnugCore
import RustDeskSnugSystem
import Security

/// 新版按已验签的日志写入进程跟踪推流，旧版保留只读 IPC 计数。
struct RustDeskHost {
    private struct Peer: Hashable {
        let pid: pid_t
        let startedAt: UInt64
        let startedMicroseconds: UInt64

        var start: Date {
            Date(timeIntervalSince1970: Double(startedAt) + Double(startedMicroseconds) / 1_000_000)
        }

        init?(_ pid: pid_t) {
            var info = proc_bsdinfo()
            let size = Int32(MemoryLayout<proc_bsdinfo>.size)
            guard pid > 0, proc_pidinfo(pid, PROC_PIDTBSDINFO, 0, &info, size) == size,
                  info.pbi_uid == geteuid(), info.pbi_uid != 0 else { return nil }
            self.pid = pid
            startedAt = info.pbi_start_tvsec
            startedMicroseconds = info.pbi_start_tvusec
        }
    }

    private var readers: [Peer: RustDeskCaptureLog] = [:]
    private var service = RustDeskStreamOwner<Peer>()
    private var verifiedPeer: Peer?
    private var supportsCapture = false
    private var captureLog = RustDeskCaptureLog()
    private var captureLogWarning = false
    private let requirement: SecRequirement? = {
        let expression = "anchor apple generic and identifier \"\(RustDeskRemote.bundleID)\" and certificate leaf[subject.OU] = \"HZF9JMC8YN\""
        var requirement: SecRequirement?
        guard SecRequirementCreateWithString(expression as CFString, [], &requirement) == errSecSuccess else { return nil }
        return requirement
    }()

    mutating func sample(previous: RustDeskSignals) -> RustDeskSignals {
        do {
            if let signals = try sampleLogs() {
                verifiedPeer = nil
                return signals
            }
        } catch {
            return Self.logFailure("RustDesk 无法核对当前用户的日志写入进程：\(error)")
        }
        let previousPeer = verifiedPeer
        let wallClock = Date()
        let deadline = ProcessInfo.processInfo.systemUptime + 0.2
        var stage = RustDeskSignals.IPCFailure.Stage.connect
        do {
            let fd = try Self.openSocket(deadline: deadline)
            defer { close(fd) }
            stage = .verify
            try verifyPeer(fd)
            // 首次查运行中进程的签名可能要启动系统服务，通信超时从验完签名再算。
            stage = .response
            let count = try Self.requestCount(fd, deadline: ProcessInfo.processInfo.systemUptime + 0.2)
            let capture = captureState(count: count, samePeer: previousPeer == verifiedPeer, at: wallClock)
            return RustDeskSignals(status: .count(count), observedAt: ProcessInfo.processInfo.systemUptime, capture: capture,
                                   verifiedPID: verifiedPeer?.pid)
        } catch let error as POSIXError where stage == .connect && error.code == .ENOENT {
            verifiedPeer = nil
            return RustDeskSignals(status: .noEndpoint, observedAt: ProcessInfo.processInfo.systemUptime)
        } catch {
            let samePeer = previousPeer.map { verifiedPeer == $0 && Peer($0.pid) == $0 } ?? false
            let failure = RustDeskSignals.IPCFailure(stage: stage, code: (error as? POSIXError)?.code.rawValue)
            return previous.interrupted(samePeer: samePeer, at: ProcessInfo.processInfo.systemUptime, failure: failure)
        }
    }

    private mutating func captureState(count: UInt, samePeer: Bool, at date: Date) -> RustDeskSignals.Capture {
        guard let peer = verifiedPeer else { return .waiting }
        if !samePeer { captureLog.reset(since: peer.start) }
        if count == 0 {
            captureLog.reset(since: date)
            return .waiting
        }
        guard supportsCapture else { return .unsupportedVersion }
        do {
            try captureLog.poll(pid: peer.pid, now: Date())
            if captureLogWarning { Log.info("RustDesk 捕获日志恢复") }
            captureLogWarning = false
        } catch {
            if !captureLogWarning { Log.warn("RustDesk 捕获日志不可读：\(error)") }
            captureLogWarning = true
            return .logsUnavailable
        }
        return count == 1 ? Self.onlineCapture(captureLog.display) : .waiting
    }

    private static func onlineCapture(_ display: DisplayID?) -> RustDeskSignals.Capture {
        guard let display else { return .waiting }
        guard Screens.online()?.contains(display) == true else { return .offline(display) }
        return .confirmed(display)
    }

    private mutating func verifyPeer(_ fd: Int32) throws {
        var uid: uid_t = 0
        var gid: gid_t = 0
        var pid: pid_t = 0
        var size = socklen_t(MemoryLayout<pid_t>.size)
        guard getpeereid(fd, &uid, &gid) == 0, uid == geteuid(),
              getsockopt(fd, SOL_LOCAL, LOCAL_PEERPID, &pid, &size) == 0,
              let peer = Peer(pid) else {
            verifiedPeer = nil
            throw POSIXError(.EPERM)
        }
        if verifiedPeer == peer { return }
        verifiedPeer = nil
        try verifySignature(peer)
        verifiedPeer = peer
        supportsCapture = Self.bundle(of: pid).map { RustDeskCheck.captureVersions.contains(Self.version(of: $0)) } ?? false
    }

    private func verifySignature(_ peer: Peer) throws {
        let pid = peer.pid
        var code: SecCode?
        guard let requirement,
              SecCodeCopyGuestWithAttributes(nil, [kSecGuestAttributePid as String: pid] as CFDictionary, [], &code) == errSecSuccess,
              let code, SecCodeCheckValidity(code, [], requirement) == errSecSuccess,
              Peer(pid) == peer else { throw POSIXError(.EPERM) }
    }

    private static func logFailure(_ reason: String) -> RustDeskSignals {
        RustDeskSignals(status: .logFailure(reason), observedAt: ProcessInfo.processInfo.systemUptime)
    }

    /// GUI 与 --server 可以同时运行。每个进程独立续读自己打开的日志，换手后不再采信旧进程残留的开推。
    private mutating func sampleLogs() throws -> RustDeskSignals? {
        var next: [Peer: RustDeskCaptureLog] = [:]
        var current: RustDeskCaptureLog?
        var failure: String?
        let now = Date()
        for peer in try Self.runningPeers() {
            var reader: RustDeskCaptureLog
            if let existing = readers[peer] {
                reader = existing
            } else {
                guard let bundle = Self.bundle(of: peer.pid), RustDeskCheck.usesLogs(Self.version(of: bundle)) else { continue }
                do {
                    try verifySignature(peer)
                } catch {
                    failure = "RustDesk 进程 #\(peer.pid) 签名或身份核验失败：\(error)"
                    continue
                }
                reader = RustDeskCaptureLog()
                reader.reset(since: peer.start)
            }
            do {
                try reader.poll(pid: peer.pid, now: now)
                guard Peer(peer.pid) == peer else { continue }
                if let since = reader.streams.since, service.accepts(peer, since: since) {
                    current = reader
                }
            } catch {
                failure = "RustDesk 推流日志不可读或写入者不匹配：\(error)"
            }
            next[peer] = reader
        }
        readers = next
        guard !readers.isEmpty else {
            service = RustDeskStreamOwner<Peer>()
            if let failure { return Self.logFailure(failure) }
            return nil
        }
        if current == nil, let failure { return Self.logFailure(failure) }
        let count = current?.streams.count ?? 0
        return RustDeskSignals(status: .streams(count), observedAt: ProcessInfo.processInfo.systemUptime,
                               capture: count == 1 ? Self.onlineCapture(current?.display) : .waiting)
    }

    /// 服务进程可能没有图形应用身份，按内核进程名粗筛，再核对路径、用户和签名。
    private static func runningPeers() throws -> [Peer] {
        var pids = [pid_t](repeating: 0, count: Int(max(proc_listallpids(nil, 0), 0)) + 64)
        let filled = proc_listallpids(&pids, Int32(pids.count * MemoryLayout<pid_t>.stride))
        guard filled > 0 else { throw lastError() }
        var name = [CChar](repeating: 0, count: 2 * Int(MAXCOMLEN))
        return pids.prefix(Int(filled)).compactMap { pid in
            let length = Int(proc_name(pid, &name, UInt32(name.count)))
            guard length == RustDeskRemote.executable.utf8.count,
                  name.prefix(length).map({ UInt8(bitPattern: $0) }).elementsEqual(RustDeskRemote.executable.utf8) else { return nil }
            return Peer(pid)
        }
    }

    private static func bundle(of pid: pid_t) -> URL? {
        var buffer = [UInt8](repeating: 0, count: Int(MAXPATHLEN))
        guard proc_pidpath(pid, &buffer, UInt32(buffer.count)) > 0,
              let end = buffer.firstIndex(of: 0), end > 0 else { return nil }
        let executable = URL(fileURLWithPath: String(decoding: buffer[..<end], as: UTF8.self))
        guard executable.lastPathComponent == RustDeskRemote.executable else { return nil }
        return executable.deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    }

    static func version(of bundle: URL) -> String {
        let info = Bundle(url: bundle)?.infoDictionary
        let version = info?["CFBundleShortVersionString"] as? String ?? "未知"
        let build = info?["CFBundleVersion"] as? String ?? "未知"
        return "\(version) (\(build))"
    }

    private static func openSocket(deadline: TimeInterval) throws -> Int32 {
        let uid = geteuid()
        guard uid != 0 else { throw POSIXError(.EPERM) }
        let path = "/tmp/\(RustDeskRemote.executable)-\(uid)/ipc"
        let fd = socket(AF_UNIX, SOCK_STREAM, 0)
        guard fd >= 0 else { throw lastError() }
        do {
            var enabled: Int32 = 1
            guard setsockopt(fd, SOL_SOCKET, SO_NOSIGPIPE, &enabled, socklen_t(MemoryLayout<Int32>.size)) == 0,
                  fcntl(fd, F_SETFL, O_NONBLOCK) == 0,
                  fcntl(fd, F_SETFD, FD_CLOEXEC) == 0 else { throw lastError() }
            var address = sockaddr_un()
            address.sun_family = sa_family_t(AF_UNIX)
            address.sun_len = UInt8(MemoryLayout<sockaddr_un>.size)
            let pathBytes = Array(path.utf8) + [0]
            try withUnsafeMutableBytes(of: &address.sun_path) { buffer in
                guard pathBytes.count <= buffer.count else { throw POSIXError(.ENAMETOOLONG) }
                buffer.copyBytes(from: pathBytes)
            }
            let length = socklen_t(address.sun_len)
            let connected = withUnsafePointer(to: &address) {
                $0.withMemoryRebound(to: sockaddr.self, capacity: 1) { connect(fd, $0, length) }
            }
            if connected != 0 {
                guard errno == EINPROGRESS else { throw lastError() }
                try wait(fd, for: POLLOUT, deadline: deadline)
                var failure: Int32 = 0
                var size = socklen_t(MemoryLayout<Int32>.size)
                guard getsockopt(fd, SOL_SOCKET, SO_ERROR, &failure, &size) == 0 else { throw lastError() }
                if failure != 0 { throw lastError(failure) }
            }
            return fd
        } catch {
            close(fd)
            throw error
        }
    }

    private static func requestCount(_ fd: Int32, deadline: TimeInterval) throws -> UInt {
        try RustDeskIPC.request.withUnsafeBytes { bytes in
            var sent = 0
            while sent < bytes.count {
                try wait(fd, for: POLLOUT, deadline: deadline)
                let n = send(fd, bytes.baseAddress?.advanced(by: sent), bytes.count - sent, 0)
                if n < 0, errno == EINTR || errno == EAGAIN { continue }
                guard n > 0 else { throw n == 0 ? POSIXError(.EPIPE) : lastError() }
                sent += n
            }
        }
        var header = try read(fd, bytes: 1, deadline: deadline)
        let remaining = Int(header[0] & 3)
        if remaining > 0 { header += try read(fd, bytes: remaining, deadline: deadline) }
        guard let length = RustDeskIPC.payloadSize(header: header) else { throw POSIXError(.EBADMSG) }
        let payload = try read(fd, bytes: length, deadline: deadline)
        guard let count = RustDeskIPC.count(in: Data(payload)) else { throw POSIXError(.EBADMSG) }
        return count
    }

    private static func read(_ fd: Int32, bytes: Int, deadline: TimeInterval) throws -> [UInt8] {
        var result = [UInt8](repeating: 0, count: bytes)
        var received = 0
        while received < bytes {
            try wait(fd, for: POLLIN, deadline: deadline)
            let n = result.withUnsafeMutableBytes { buffer in
                recv(fd, buffer.baseAddress?.advanced(by: received), bytes - received, 0)
            }
            if n < 0, errno == EINTR || errno == EAGAIN { continue }
            guard n > 0 else { throw n == 0 ? POSIXError(.ECONNRESET) : lastError() }
            received += n
        }
        return result
    }

    private static func wait(_ fd: Int32, for events: Int32, deadline: TimeInterval) throws {
        var entry = pollfd(fd: fd, events: Int16(events), revents: 0)
        while true {
            let remaining = deadline - ProcessInfo.processInfo.systemUptime
            guard remaining > 0 else { throw POSIXError(.ETIMEDOUT) }
            let ready = poll(&entry, 1, Int32((remaining * 1000).rounded(.up)))
            if ready > 0 { return }
            if ready == 0 { throw POSIXError(.ETIMEDOUT) }
            guard errno == EINTR else { throw lastError() }
        }
    }

    private static func lastError(_ number: Int32 = errno) -> POSIXError {
        POSIXError(POSIXErrorCode(rawValue: number) ?? .EIO)
    }
}
