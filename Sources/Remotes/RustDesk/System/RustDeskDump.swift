import Foundation
import RemoteRustDesk
import RustDeskSnugCore
import RustDeskSnugSystem

@MainActor
package enum RustDeskDump {
    package static func run() -> Int32 {
        guard let version = installedVersion() else {
            print("RustDesk：未安装")
            return 1
        }
        let signals = current()
        print("RustDesk \(version)（捕获日志格式已核对 \(RustDeskCheck.captureVersions.joined(separator: "、"))）")
        print(signals.observation(at: ProcessInfo.processInfo.systemUptime).evidence)
        if let failure = signals.failure { print(failure.detail) }
        let display = signals.captureDisplay.map { "#\($0)" } ?? "未知"
        print("当前捕获屏：\(display)")
        print("确认推流的手机或平板屏可补偿左键坐标。App 资源库支持单指滚动")
        print(RustDeskCheck.display(signals, projectDisplays: RemoteCheckTools.onlineProjectDisplays()).detail)
        return signals.status == .unavailable ? 1 : 0
    }

    static func installedVersion() -> String? {
        guard let installed = RemoteCheckTools.installedApp(bundleID: RustDeskRemote.bundleID) else { return nil }
        return RustDeskHost.version(of: installed.url)
    }

    static func current() -> RustDeskSignals {
        var host = RustDeskHost()
        return host.sample(previous: RustDeskSignals(status: .unavailable, observedAt: ProcessInfo.processInfo.systemUptime))
    }
}
