import Foundation
import RemoteRustDesk
import RustDeskSnugCore
import Testing

@Suite("RustDesk 本机桌面会话")
struct RustDeskSignalsTests {
    @Test("推流路数不等于授权人数，不能用日志授予点击补偿")
    func logPresence() {
        let active = RustDeskSignals(status: .streams(1), observedAt: 10, capture: .confirmed(9), verifiedPID: 42)
        #expect(active.observation(at: 10).present)
        #expect(active.observation(at: 10).streamedDisplay == 9)
        #expect(active.observation(at: 10).clickSource == nil)
        #expect(!active.observation(at: 14).present)
        #expect(!RustDeskSignals(status: .streams(0), observedAt: 10).observation(at: 10).present)
        let multiple = RustDeskSignals(status: .streams(2), observedAt: 10, capture: .confirmed(9))
        #expect(multiple.observation(at: 10).present)
        #expect(multiple.observation(at: 10).streamedDisplay == nil)
        #expect(!RustDeskCheck.usesLogs("1.5.3 (71)"))
        #expect(RustDeskCheck.usesLogs("1.5.4 (72)"))
        #expect(RustDeskCheck.usesLogs("1.5.10 (80)"))
    }

    @Test("新版日志失读立即撤销在场判定并报告失败")
    func logFailure() {
        let signals = RustDeskSignals(status: .logFailure("日志不可读"), observedAt: 10)
        let observation = signals.observation(at: 10)
        #expect(!observation.present)
        #expect(observation.evidence == "日志不可读")
        #expect(signals.failed)
        let history = RustDeskSnugLogDigest(lines: [String](), since: .distantPast, remote: RustDeskRemote.identity.logName)
        let items = RustDeskCheck.evaluate(version: "1.5.5", signals: signals, history: history)
        #expect(RemoteCheck.exitCode(items) == 1)
    }

    @Test("只接受授权桌面数量响应，零表示空闲")
    func countResponse() {
        // 1.5.1 构建 68 的 GUI 空闲响应。其他响应为协议边界样本。
        #expect(RustDeskIPC.count(in: Data(#"{"t":"VideoConnCount","c":0}"#.utf8)) == 0)
        #expect(RustDeskIPC.count(in: Data(#"{"t":"VideoConnCount","c":2}"#.utf8)) == 2)
        for body in [#"{"t":"OnlineStatus","c":1}"#, #"{"t":"VideoConnCount","c":null}"#,
                     #"{"t":"VideoConnCount","c":-1}"#, #"{"t":"VideoConnCount","c":true}"#, "{"] {
            #expect(RustDeskIPC.count(in: Data(body.utf8)) == nil)
        }
    }

    @Test("IPC 短帧和长帧长度有上限")
    func frameHeader() {
        #expect(RustDeskIPC.request.first == UInt8((RustDeskIPC.request.count - 1) << 2))
        #expect(RustDeskIPC.payloadSize(header: [120]) == 30)
        #expect(RustDeskIPC.payloadSize(header: [1, 1]) == 64)
        #expect(RustDeskIPC.payloadSize(header: [1, 2]) == 128)
        for header: [UInt8] in [[], [0], [1], [5, 2], [0, 0], [3, 255, 255, 255]] {
            #expect(RustDeskIPC.payloadSize(header: header) == nil)
        }
    }

    @Test("至少一条授权桌面连接在场，不推断显示器或控制端")
    func connectedCount() {
        let signals = RustDeskSignals(status: .count(2), observedAt: 10)
        #expect(signals.observation(at: 10).present)
        #expect(signals.observation(at: 10).controllers.isEmpty)
        #expect(signals.observation(at: 10).streamedDisplay == nil)
        #expect(signals.observation(at: 10).unreachableDisplays == nil)
        #expect(!RustDeskSignals(status: .count(0), observedAt: 10).observation(at: 10).present)
    }

    @Test("只有当前单条授权会话可发布捕获屏，失读时释放屏幕归属")
    func captureOwnership() {
        let confirmed = RustDeskSignals(status: .count(1), observedAt: 10, capture: .confirmed(9))
        #expect(confirmed.observation(at: 10).streamedDisplay == 9)
        #expect(confirmed.observation(at: 14).streamedDisplay == nil)
        #expect(confirmed.interrupted(samePeer: true, at: 10.5).observation(at: 10.5).streamedDisplay == nil)
        let multiple = RustDeskSignals(status: .count(2), observedAt: 10, capture: .confirmed(9))
        #expect(multiple.observation(at: 10).streamedDisplay == nil)
    }

    @Test("只在已核验的单会话捕获期间下发短期坐标补偿来源")
    func inputScope() {
        let active = RustDeskSignals(status: .count(1), observedAt: 10, capture: .confirmed(9), verifiedPID: 42)
        let source = active.observation(at: 11).clickSource
        #expect(source?.pid == 42)
        #expect(source?.userData == RustDeskRemote.inputMarker)
        #expect(source?.validUntil == 11.5)
        #expect(active.observation(at: 11.5).clickSource == nil)
        #expect(active.interrupted(samePeer: true, at: 10.5).observation(at: 10.5).clickSource == nil)
        let several = RustDeskSignals(status: .count(2), observedAt: 10, capture: .confirmed(9), verifiedPID: 42)
        #expect(several.observation(at: 10).clickSource == nil)
        let noDisplay = RustDeskSignals(status: .count(1), observedAt: 10, verifiedPID: 42)
        #expect(noDisplay.observation(at: 10).clickSource == nil)
        let noPeer = RustDeskSignals(status: .count(1), observedAt: 10, capture: .confirmed(9))
        #expect(noPeer.observation(at: 10).clickSource == nil)
    }

    @Test("短时失读只延续同一个仍在运行的实例，零和进程退出立即清除")
    func observationExpiry() {
        let active = RustDeskSignals(status: .count(1), observedAt: 10)
        let interrupted = active.interrupted(samePeer: true, at: 10.5)
        #expect(interrupted.observation(at: 10.5).present)
        #expect(interrupted.interrupted(samePeer: true, at: 13).observation(at: 13).present)
        #expect(!interrupted.observation(at: 14).present)
        #expect(!active.observation(at: 14).present)
        #expect(!active.interrupted(samePeer: false, at: 10.5).observation(at: 10.5).present)
        let idle = RustDeskSignals(status: .count(0), observedAt: 10)
        #expect(!idle.interrupted(samePeer: true, at: 10.5).observation(at: 10.5).present)
        #expect(!RustDeskSignals(status: .noEndpoint, observedAt: 10).observation(at: 10).present)
    }

    @Test("回放原版 1.5.1 编码期 IPC 失读，同一条授权会话不中断")
    func transientFailureReplay() throws {
        struct Sample: Decodable {
            let time: TimeInterval
            let count: UInt?
        }
        let fixture = try #require(Bundle.module.url(forResource: "desktop-ipc-1.5.1", withExtension: "json", subdirectory: "Fixtures"))
        let samples = try JSONDecoder().decode([Sample].self, from: Data(contentsOf: fixture))
        let remote = RustDeskRemote.identity
        var session = RemoteSession()
        var signals = RustDeskSignals(status: .unavailable, observedAt: 0)
        let transitions = samples.flatMap { sample in
            if let count = sample.count {
                signals = RustDeskSignals(status: .count(count), observedAt: sample.time)
            } else {
                signals = signals.interrupted(samePeer: true, at: sample.time)
            }
            let reading = RemoteReading(remote: remote, observation: signals.observation(at: sample.time))
            return session.update([reading], now: Date(timeIntervalSinceReferenceDate: sample.time))
        }
        #expect(transitions == [.began(controllers: [])])
        #expect(session.isConnected)
    }

    @Test("诊断区分空闲、失读和端点缺失")
    func diagnostics() {
        let emptyHistory = RustDeskSnugLogDigest(lines: [String](), since: .distantPast, remote: RustDeskRemote.identity.logName)
        for (status, expected): (RustDeskSignals.Status, RemoteCheck.Status) in [(.count(0), .info), (.count(1), .ok),
                                                                               (.noEndpoint, .warn), (.unavailable, .fail)] {
            let signals = RustDeskSignals(status: status, observedAt: 10)
            let items = RustDeskCheck.evaluate(version: RustDeskCheck.baseline, signals: signals, history: emptyHistory)
            #expect(items.first { $0.title == "授权桌面会话" }?.status == expected)
            #expect(RemoteCheck.exitCode(items) == (expected == .fail ? 1 : 0))
        }
    }

    @Test("自检把物理屏、虚拟屏和各类未确认状态区分开")
    func captureDiagnostics() {
        func check(_ capture: RustDeskSignals.Capture, sessions: UInt = 1) -> RemoteCheck.Item {
            RustDeskCheck.display(RustDeskSignals(status: .count(sessions), observedAt: 10, capture: capture), projectDisplays: [9])
        }
        #expect(check(.confirmed(9)).detail.contains("rustdesk-snug 屏 #9"))
        #expect(check(.confirmed(1)).detail.contains("其他屏 #1"))
        #expect(check(.confirmed(9), sessions: 2).status == .warn)
        #expect(check(.confirmed(9), sessions: 2).detail.contains("2 条授权桌面会话"))
        #expect(check(.waiting).detail.contains("等待原版日志"))
        #expect(check(.logsUnavailable).detail.contains("捕获日志无法读取"))
        #expect(check(.unsupportedVersion).detail.contains("尚未核对"))
        #expect(check(.offline(9)).detail.contains("尚未确认这块屏在线"))
        #expect(check(.waiting, sessions: 0).status == .info)
    }

    @Test("自检报告 IPC 失读阶段和错误码，保留失败退出约定")
    func failureDiagnostics() {
        let history = RustDeskSnugLogDigest(lines: [String](), since: .distantPast, remote: RustDeskRemote.identity.logName)
        let failure = RustDeskSignals.IPCFailure(stage: .response, code: 60)
        let idle = RustDeskSignals(status: .count(0), observedAt: 10)
        let signals = idle.interrupted(samePeer: true, at: 10.5, failure: failure)
        let items = RustDeskCheck.evaluate(version: RustDeskCheck.baseline, signals: signals, history: history)
        #expect(items.first { $0.title == "授权桌面会话" }?.detail == "读取桌面计数失败（errno 60）")
        #expect(RemoteCheck.exitCode(items) == 1)
    }
}
