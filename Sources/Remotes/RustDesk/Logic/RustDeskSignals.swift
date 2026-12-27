import Foundation
import RustDeskSnugCore

package struct RustDeskSignals: Equatable, Sendable {
    package enum Status: Equatable, Sendable {
        case noEndpoint
        case unavailable
        case count(UInt)
        case streams(Int)
        case logFailure(String)
    }

    package struct IPCFailure: Equatable, Sendable {
        package enum Stage: String, Sendable {
            case connect = "连接端点"
            case verify = "核对进程"
            case response = "读取桌面计数"
        }

        package let stage: Stage
        package let code: Int32?

        package init(stage: Stage, code: Int32?) {
            self.stage = stage
            self.code = code
        }

        package var detail: String {
            code.map { "\(stage.rawValue)失败（errno \($0)）" } ?? "\(stage.rawValue)失败"
        }
    }

    package enum Capture: Equatable, Sendable {
        case waiting
        case unsupportedVersion
        case logsUnavailable
        case offline(DisplayID)
        case confirmed(DisplayID)
    }

    /// 首轮实测编码器重建时出现约 2.6 秒的 IPC 失读。给两拍采样留余量，超过四秒交给核心处理断开。
    private static let freshness: TimeInterval = 4
    package let status: Status
    private let observedAt: TimeInterval
    package let capture: Capture
    package let failure: IPCFailure?
    private let verifiedPID: Int32?
    private var priorPresenceAt: TimeInterval?

    package var failed: Bool {
        if case .logFailure = status { return true }
        return status == .unavailable
    }

    package var captureDisplay: DisplayID? {
        guard status == .count(1) || status == .streams(1), case .confirmed(let display) = capture else { return nil }
        return display
    }

    package init(status: Status, observedAt: TimeInterval, capture: Capture = .waiting,
                 failure: IPCFailure? = nil, verifiedPID: Int32? = nil) {
        self.status = status
        self.observedAt = observedAt
        self.capture = capture
        self.failure = failure
        self.verifiedPID = verifiedPID
    }

    package func interrupted(samePeer: Bool, at now: TimeInterval, failure: IPCFailure? = nil) -> Self {
        var next = Self(status: .unavailable, observedAt: now, failure: failure)
        if samePeer {
            if case .count(let count) = status, count > 0 {
                next.priorPresenceAt = observedAt
            } else {
                next.priorPresenceAt = priorPresenceAt
            }
        }
        return next
    }

    package func observation(at now: TimeInterval) -> RemoteObservation {
        let present: Bool
        let evidence: String
        switch status {
        case .streams(let count):
            let fresh = now - observedAt < Self.freshness
            present = fresh && count > 0
            evidence = fresh ? "被控端日志：桌面推流 \(count) 路" : "被控端日志采样已过期"
        case .logFailure(let reason):
            (present, evidence) = (false, reason)
        case .noEndpoint:
            (present, evidence) = (false, "当前用户的本机 IPC 端点不存在")
        case .count(let count) where now - observedAt < Self.freshness:
            (present, evidence) = (count > 0, "本机 IPC：授权桌面连接 \(count)")
        default:
            present = priorPresenceAt.map { now - $0 < Self.freshness } ?? false
            evidence = present ? "本机 IPC 暂时不可读，沿用同一实例的最近状态" : "本机 IPC 不可读或已过期"
        }
        let display = present ? captureDisplay : nil
        var result = RemoteObservation(present: present, controllers: [], streamedDisplay: display, evidence: evidence)
        let inputValidUntil = observedAt + 1.5
        if case .count(1) = status, display != nil, let verifiedPID, now < inputValidUntil {
            result.clickSource = PointerClickSource(pid: verifiedPID, userData: RustDeskRemote.inputMarker, validUntil: inputValidUntil)
        }
        return result
    }
}
