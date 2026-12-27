import Foundation
import RemoteRustDesk
import Testing

@Suite("RustDesk 原版捕获屏")
struct RustDeskCaptureTests {
    @Test("上游 1.5.5 实录：切屏短时双路，服务重启清除最后一路")
    func desktopStreamsReplay() throws {
        // zephyr4123/snug dd700f3 的 rustdesk-155-log-20261210，仅含服务、推流和屏号。
        let url = try #require(Bundle.module.url(forResource: "desktop-streams-1.5.5", withExtension: "log", subdirectory: "Fixtures"))
        let parser = RustDeskCaptureParser()
        var streams = RustDeskStreams()
        var capture = RustDeskCapture()
        var counts: [Int] = []
        for line in try String(contentsOf: url, encoding: .utf8).split(separator: "\n") {
            let record = try #require(parser.parse(line))
            streams.take(record.event, at: record.date)
            capture.take(record.event)
            counts.append(streams.count)
            #expect(capture.display == nil)
        }
        #expect(counts.count == 52)
        #expect(counts.max() == 2)
        #expect(Array(counts.suffix(4)) == [2, 2, 1, 0])
    }

    @Test("两份日志换手后不恢复旧推流，同一进程内时钟回拨不影响判定")
    func streamOwner() {
        var service = RustDeskStreamOwner<Int>()
        let start = Date(timeIntervalSince1970: 100)
        let samples: [(Int, TimeInterval)] = [(1, 0), (2, 10), (1, 0), (2, -1), (1, 0), (1, 20)]
        let accepted = samples.map { service.accepts($0.0, since: start.addingTimeInterval($0.1)) }
        #expect(accepted == [true, true, false, true, false, true])
    }

    @Test("手机实测回放：主屏、建屏、切换、退出和重连各自归属")
    func phoneReplay() throws {
        let url = try #require(Bundle.module.url(forResource: "phone-display-1.5.1", withExtension: "log", subdirectory: "Fixtures"))
        let parser = RustDeskCaptureParser()
        let records = try String(contentsOf: url, encoding: .utf8).split(separator: "\n").compactMap { parser.parse($0) }
        var capture = RustDeskCapture()
        var changes: [UInt32?] = []
        for record in records {
            capture.take(record.event)
            if changes.isEmpty || changes.last! != capture.display { changes.append(capture.display) }
        }
        #expect(changes == [nil, 1, nil, 1, nil, 1, nil, 9, nil, 1, nil, 9])
    }

    @Test("原版 1.5.3 回放：同一路重建能恢复，切回同一屏等待新订阅")
    func monitorResubscribe() throws {
        let url = try #require(Bundle.module.url(forResource: "monitor-resubscribe-1.5.3", withExtension: "log", subdirectory: "Fixtures"))
        let parser = RustDeskCaptureParser()
        let records = try String(contentsOf: url, encoding: .utf8).split(separator: "\n").compactMap { parser.parse($0) }
        var capture = RustDeskCapture()
        var initializedDisplays: [UInt32?] = []
        for record in records {
            capture.take(record.event)
            if record.event == .initialized { initializedDisplays.append(capture.display) }
        }
        #expect(initializedDisplays == [nil, 16, nil, nil])
        #expect(capture.display == 16)
    }

    @Test("捕获服务线程退出后，丢弃其旧订阅")
    func serviceThreadExit() throws {
        let parser = RustDeskCaptureParser()
        let prefix = "[2000-01-01 00:00:00.000001 +08:00]"
        #expect(parser.parse("\(prefix) INFO [src/server/service.rs:326] Service clipboard exit") == nil)
        let exit = try #require(parser.parse("\(prefix) INFO [src/server/service.rs:326] Service monitor1 exit"))
        var capture = RustDeskCapture()
        capture.take(.opened(1))
        capture.take(.target(slot: 1, display: 9))
        capture.take(.subscribed(1))
        #expect(capture.display == 9)
        capture.take(exit.event)
        #expect(capture.display == nil)
        capture.take(.opened(1))
        capture.take(.target(slot: 1, display: 9))
        capture.take(.initialized)
        #expect(capture.display == nil)
    }

    @Test("只有目标日志时保持未知，两个候选重叠时也保持未知")
    func requiresSubscribedCapture() {
        var capture = RustDeskCapture()
        capture.take(.opened(0))
        capture.take(.target(slot: 0, display: 1))
        #expect(capture.display == nil)
        capture.take(.subscribed(0))
        #expect(capture.display == 1)
        capture.take(.opened(1))
        capture.take(.target(slot: 1, display: 9))
        capture.take(.subscribed(1))
        #expect(capture.display == nil)
        capture.take(.closed(0))
        #expect(capture.display == 9)
        capture.take(.opened(1))
        capture.take(.subscribed(1))
        #expect(capture.display == nil)
    }

    @Test("拓扑变化的快照不确认刚启动的捕获，下次真实订阅才可用")
    func topologySnapshot() {
        var capture = RustDeskCapture()
        capture.take(.opened(1))
        capture.take(.target(slot: 1, display: 9))
        capture.take(.captureChanged)
        capture.take(.subscribed(1))
        #expect(capture.display == nil)
        capture.take(.closed(1))
        capture.take(.opened(1))
        capture.take(.target(slot: 1, display: 10))
        capture.take(.subscribed(1))
        #expect(capture.display == 10)
    }

    @Test("同一块屏重建捕获后恢复，摄像头并行时等待带编号的证据")
    func captureRestart() {
        var capture = RustDeskCapture()
        capture.take(.opened(1))
        capture.take(.target(slot: 1, display: 9))
        capture.take(.initialized)
        #expect(capture.display == nil)
        capture.take(.subscribed(1))
        capture.take(.closed(1))
        capture.take(.opened(1))
        capture.take(.target(slot: 1, display: 9))
        capture.take(.auxiliaryOpened(0))
        capture.take(.initialized)
        #expect(capture.display == nil)
        capture.take(.auxiliaryClosed(0))
        capture.take(.initialized)
        #expect(capture.display == 9)
        capture.take(.closed(1))
        capture.take(.opened(1))
        capture.take(.target(slot: 1, display: 10))
        capture.take(.initialized)
        #expect(capture.display == nil)
    }

    @Test("只把屏幕编号和服务行纳入观测，忽略摄像头、地址及坏值")
    func exactSource() {
        let parser = RustDeskCaptureParser()
        let prefix = "[2000-01-01 00:00:00.000001 +08:00]"
        #expect(parser.parse("\(prefix) INFO [src/server/service.rs:196] Call snapshot of camera0 service") == nil)
        #expect(parser.parse("\(prefix) INFO [src/server/connection.rs:1511] new video service: monitor0") == nil)
        #expect(parser.parse("\(prefix) DEBUG [src/server/video_service.rs:487] #displays=2, current=2, origin: (0, 0), width=1, height=1, cpus=8/8, name:9") == nil)
        #expect(parser.parse("\(prefix) INFO [src/server/video_service.rs:1043] new video service: monitor-1") == nil)
    }
}
