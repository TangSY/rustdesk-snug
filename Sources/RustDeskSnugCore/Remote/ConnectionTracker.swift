// 按单调时间判断连入和断开。连入即时响应，断开须经过消抖和拓扑变更静默期。
// 控制端名称用于状态与日志，适配器读不到名称时仍可确认会话。
import Foundation

public enum ConnectionEvent: Equatable, Sendable {
    /// 连入时认出的控制端（可能还没读到，为空）
    case connected(controllers: [String])
    /// 同时连着的控制端变了：有人加入、有人离开
    case controllersChanged([String])
    case disconnected
}

public struct ConnectionTracker: Sendable {
    public static let disconnectDebounce: TimeInterval = 1.5
    public static let quietWindow: TimeInterval = 5

    public private(set) var isConnected = false
    /// 此刻同时连着的控制端，按适配器给的顺序；没认出过为空
    public private(set) var controllers: [String] = []

    private var lastPresentAt: Date?
    private var quietUntil: Date?

    public init() {}

    /// 本工具即将或刚刚引起屏幕 / 窗口扰动（改显示拓扑、挪窗口……）时调用
    public mutating func noteSelfInducedChange(at date: Date) {
        let until = date.addingTimeInterval(Self.quietWindow)
        quietUntil = max(quietUntil ?? until, until)
    }

    /// remote：观测来自哪家远控（日志名），只用来写日志
    public mutating func update(_ observation: RemoteObservation, from remote: String, now: Date) -> ConnectionEvent? {
        let names = observation.controllers
        if observation.present { lastPresentAt = now }

        guard isConnected else {
            guard observation.present else { return nil }
            isConnected = true
            controllers = names
            log(.connected(controllers: names), remote, observation, now: now)
            return .connected(controllers: controllers)
        }

        if observation.present {
            // 没认出控制端时保留原来的：主窗口切走了不代表换了人
            guard !names.isEmpty, Set(names) != Set(controllers) else { return nil }
            controllers = names
            log(.controllersChanged(names), remote, observation, now: now)
            return .controllersChanged(names)
        }

        guard let last = lastPresentAt, now.timeIntervalSince(last) > Self.disconnectDebounce, quietPassed(now) else { return nil }
        log(.disconnected, remote, observation, now: now)
        isConnected = false
        controllers = []
        return .disconnected
    }

    private func quietPassed(_ now: Date) -> Bool {
        guard let until = quietUntil else { return true }
        return now > until
    }

    /// 每次连接事件都留下信号快照，排查误判时才知道是哪一路信号在变
    private func log(_ event: ConnectionEvent, _ remote: String, _ observation: RemoteObservation, now: Date) {
        let quietLeft = quietUntil.flatMap { until -> TimeInterval? in
            let remaining = until.timeIntervalSince(now)
            return remaining >= 0 ? remaining : nil
        }
        Log.info(Self.logLine(event, remote: remote, evidence: observation.evidence,
                              sincePresent: lastPresentAt.map { now.timeIntervalSince($0) }, quietLeft: quietLeft))
    }

    /// 连接事件写进日志的一行。RustDeskSnugLogDigest 按「检测到 <远控> 连入（<快照> 距上次在场」解析，往返测试钉住两边
    static func logLine(_ event: ConnectionEvent, remote: String, evidence: String, sincePresent: TimeInterval?, quietLeft: TimeInterval?) -> String {
        let what = switch event {
        case .connected: "检测到 \(remote) 连入"
        case .controllersChanged(let names): "控制端变为 \(names.joined(separator: "、"))"
        case .disconnected: "检测到 \(remote) 断开"
        }
        let since = sincePresent.map { String(format: "%.2f", $0) } ?? "-"
        let quiet = quietLeft.map { String(format: " 静默期剩 %.2fs", $0) } ?? ""
        return "\(what)（\(evidence) 距上次在场 \(since)s\(quiet)）"
    }
}
