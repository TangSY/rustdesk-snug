import Darwin
import Foundation
import RemoteRustDeskSystem
import Testing

@Suite("RustDesk 捕获日志轮转")
struct RustDeskCaptureLogTests {
    private final class LogFiles {
        let current: URL
        private var writer: FileHandle?

        init(current: URL) { self.current = current }

        func append(_ message: String) throws {
            let writer = try #require(writer)
            try writer.seekToEnd()
            try writer.write(contentsOf: Data(message.utf8))
        }

        func stopWriting() throws {
            try writer?.close()
            writer = nil
        }

        func startWriting() throws {
            writer = try FileHandle(forWritingTo: current)
        }

        func archive(_ serial: Int = 0) throws {
            try stopWriting()
            let archive = current.deletingLastPathComponent().appendingPathComponent("RustDesk_r2000-01-01_00-00-0\(serial).log")
            try FileManager.default.moveItem(at: current, to: archive)
        }

        func create() throws {
            try stopWriting()
            try Data().write(to: current)
            try startWriting()
        }
    }

    private static let start = """
        [2000-01-01 00:00:00.000001 +08:00] INFO [src/server/video_service.rs:1043] new video service: monitor1
        [2000-01-01 00:00:00.000002 +08:00] DEBUG [src/server/video_service.rs:487] #displays=2, current=1, origin: (0, 0), width=1, height=1, cpus=8/8, name:9
        [2000-01-01 00:00:00.000003 +08:00] INFO [src/server/service.rs:196] Call snapshot of monitor1 service

        """
    private static let stop = "[2000-01-01 00:00:00.000004 +08:00] INFO [src/server/video_service.rs:1055] stop video service: monitor1\n"

    @Test("第一份路径不是普通文件，仍可核验另一份日志的写入进程")
    func independentPaths() throws {
        try withCapture { files, _ in
            var log = RustDeskCaptureLog(files: [files.current.deletingLastPathComponent(), files.current])
            try poll(&log)
            #expect(log.streams.count == 1)
            #expect(log.display == 9)
        }
    }

    @Test("新版在订阅前已开推，主服务换手清除未停的流")
    func serverHandoff() throws {
        try withCapture { files, log in
            #expect(log.streams.count == 1)
            try files.append("""
                [2000-01-01 00:00:01.000001 +08:00] INFO [src/ipc.rs:776] Started ipc server at path: /tmp/RustDesk-501/ipc_url

                """)
            try poll(&log)
            #expect(log.streams.count == 1)
            try files.append("""
                [2000-01-01 00:00:02.000001 +08:00] INFO [src/ipc.rs:776] Started ipc server at path: /tmp/RustDesk-501/ipc
                [2000-01-01 00:00:03.000001 +08:00] INFO [src/server/video_service.rs:1043] new video service: monitor0

                """)
            try poll(&log)
            #expect(log.streams.count == 1)
            #expect(log.display == nil)
            try files.append("[2000-01-01 00:00:04.000001 +08:00] INFO [src/server/video_service.rs:1055] stop video service: monitor0\n")
            try poll(&log)
            #expect(log.streams.count == 0)
        }
    }

    @Test("原版进程跨日志轮转继续推同一块屏")
    func continuesAcrossRotation() throws {
        try withCapture { files, log in
            try files.archive()
            #expect(throws: POSIXError(.ENOENT)) { try poll(&log) }
            try files.create()
            try poll(&log)
            #expect(log.display == 9)
        }
    }

    @Test("先消费旧文件尾部的停止记录，再读取新文件")
    func drainsOldFile() throws {
        try withCapture { files, log in
            try files.append(Self.stop)
            try files.append("""
                [2000-01-01 00:00:00.000005 +08:00] INFO [src/server/video_service.rs:1043] new video service: monitor0
                [2000-01-01 00:00:00.000006 +08:00] DEBUG [src/server/video_service.rs:487] #displays=2, current=0, origin: (0, 0), width=1, height=1, cpus=8/8, name:10

                """)
            try files.archive()
            try files.create()
            try files.append("[2000-01-01 00:00:00.000007 +08:00] INFO [src/server/service.rs:196] Call snapshot of monitor0 service\n")
            try poll(&log)
            #expect(log.display == 10)
        }
    }

    @Test("进程关闭当前日志写入后，等新的捕获证据才恢复屏幕")
    func requiresFreshEvidenceAfterWriterStops() throws {
        try withCapture { files, log in
            try files.stopWriting()
            let loss = Date(timeIntervalSince1970: 978_307_200) // 2001-01-01，介于两段日志之间
            #expect(throws: POSIXError(.ENOENT)) { try log.poll(pid: getpid(), now: loss) }
            #expect(log.display == nil)

            try files.startWriting()
            try poll(&log)
            #expect(log.display == nil)
            try files.append(Self.start.replacingOccurrences(of: "2000-01-01", with: "2002-01-01"))
            try poll(&log)
            #expect(log.display == 9)
        }
    }

    @Test("只有只读文件描述符时，初次扫描不确认旧日志里的屏幕")
    func rejectsReadOnlyDescriptors() throws {
        try withCapture { files, _ in
            try files.stopWriting()
            var newReader = RustDeskCaptureLog(files: [files.current])
            #expect(throws: POSIXError(.ENOENT)) { try poll(&newReader) }
            #expect(newReader.display == nil)
        }
    }

    @Test("推流记录有缺口时丢弃旧屏", arguments: ["轮转间隙", "半行", "截断", "会话重置"])
    func discardsUncertainCapture(_ gap: String) throws {
        try withCapture { files, log in
            switch gap {
            case "轮转间隙":
                try files.archive()
                try files.create()
                try files.archive(1)
                try files.create()
            case "半行":
                try files.append(String(Self.stop.dropLast()))
                try files.archive()
                try files.create()
            case "截断":
                try files.create()
            default:
                log.reset(since: Date())
            }
            try poll(&log)
            #expect(log.display == nil)
        }
    }

    private func withCapture(_ body: (LogFiles, inout RustDeskCaptureLog) throws -> Void) throws {
        let directory = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
            .appendingPathComponent(".rustdesk-snug").appendingPathComponent("capture-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let files = LogFiles(current: directory.appendingPathComponent("RustDesk_rCURRENT.log"))
        try files.create()
        try files.append(Self.start)
        var log = RustDeskCaptureLog(files: [files.current])
        try poll(&log)
        try #require(log.display == 9)
        try body(files, &log)
    }

    private func poll(_ log: inout RustDeskCaptureLog) throws {
        try log.poll(pid: getpid(), now: Date())
    }
}
