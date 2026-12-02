import Foundation
import RustDeskSnugCore

package enum RustDeskCheck {
    package static let baseline = "1.5.1 (68)"
    package static let captureVersions = [baseline, "1.5.3 (71)"]

    package static func evaluate(version: String?, signals: RustDeskSignals, history: RustDeskSnugLogDigest,
                                 projectDisplays: Set<DisplayID> = []) -> [RemoteCheck.Item] {
        let remote = RustDeskRemote.identity
        guard let version else { return [RemoteCheck.notInstalled(remote, bundleID: RustDeskRemote.bundleID)] }
        let versionItem = RemoteCheck.Item(status: captureVersions.contains(version) ? .info : .warn, title: remote.displayName,
                                          detail: "已安装 \(version)，捕获日志格式已核对 \(captureVersions.joined(separator: "、"))")
        let session: RemoteCheck.Item
        switch signals.status {
        case .count(0):
            session = .init(status: .info, title: "授权桌面会话", detail: "本机 IPC 可读，当前空闲。连入桌面后可再次核对计数")
        case .count(let count):
            session = .init(status: .ok, title: "授权桌面会话", detail: "本机 IPC 可读，已授权 \(count) 条")
        case .noEndpoint:
            session = .init(status: .warn, title: "授权桌面会话", detail: "当前用户没有主 IPC 端点。打开应用并核对被控端是否在当前图形会话运行")
        case .unavailable:
            session = .init(status: .fail, title: "授权桌面会话", detail: signals.failure?.detail ?? "当前用户的主 IPC 不可读或无法验证来源")
        }
        return [versionItem, session, display(signals, projectDisplays: projectDisplays),
                .init(status: .info, title: "指针事件", detail: "上游注入标记为 \(RustDeskRemote.inputMarker)，确认推流的手机或平板屏可补偿左键坐标。App 资源库支持单指滚动。本次自检只读会话和日志"),
                .init(status: history.detections.isEmpty ? .warn : .info, title: "rustdesk-snug 会话记录",
                      detail: history.detections.isEmpty ? "范围内未记录连入，需要接入桌面验证" : "检测到 \(history.detections.count) 次连入，\(history.sessionEnds.count) 次会话结束")]
    }

    package static func display(_ signals: RustDeskSignals, projectDisplays: Set<DisplayID>) -> RemoteCheck.Item {
        let title = "显示器"
        guard case .count(let count) = signals.status, count > 0 else {
            let detail = signals.status == .count(0) ? "当前空闲，连入后在客户端选择 rustdesk-snug 屏" : "待确认授权桌面会话"
            return .init(status: .info, title: title, detail: detail)
        }
        guard count == 1 else {
            return .init(status: .warn, title: title, detail: "有 \(count) 条授权桌面会话，暂无法确认单一捕获屏。可保留一条会话后重试")
        }
        switch signals.capture {
        case .confirmed(let id):
            let detail = projectDisplays.contains(id) ? "当前捕获 rustdesk-snug 屏 #\(id)" : "当前捕获其他屏 #\(id)，可在客户端切到 rustdesk-snug 屏"
            return .init(status: .ok, title: title, detail: detail)
        case .waiting:
            return .init(status: .warn, title: title, detail: "等待原版日志确认捕获和订阅，可在手机上重新选择显示器后复查")
        case .unsupportedVersion:
            return .init(status: .warn, title: title, detail: "运行中的版本尚未核对捕获日志格式")
        case .logsUnavailable:
            return .init(status: .warn, title: title, detail: "当前会话进程的捕获日志无法读取或核对来源")
        case .offline(let id):
            return .init(status: .warn, title: title, detail: "日志指向 #\(id)，系统尚未确认这块屏在线")
        }
    }
}
