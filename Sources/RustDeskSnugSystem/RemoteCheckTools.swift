// RustDesk 兼容自检读取的本机应用版本、rustdesk-snug 日志和在线显示器。
import AppKit
import RustDeskSnugCore

@MainActor
public enum RemoteCheckTools {
    /// rustdesk-snug 日志的原文，滚动过的旧日志在前（见 FileLogSink），读不到的跳过
    public static func projectLog() -> [Substring] {
        let current = RustDeskSnugPaths.standard.logFile
        return [FileLogSink.rotatedURL(of: current), current].flatMap { url -> [Substring] in
            guard let text = try? String(contentsOf: url, encoding: .utf8) else { return [] }
            return text.split(separator: "\n")
        }
    }

    /// 远控装在哪、什么版本；没装为 nil
    public static func installedApp(bundleID: String) -> (url: URL, version: String?)? {
        guard let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID) else { return nil }
        return (url, Bundle(url: url)?.infoDictionary?["CFBundleShortVersionString"] as? String)
    }

    /// 此刻在线的 rustdesk-snug 的屏：设为主屏的那块常驻，建屏的日志可能早在回看之前
    public static func onlineProjectDisplays() -> Set<DisplayID> {
        Set((Screens.online() ?? []).filter { CGDisplayVendorNumber($0) == ScreenSpec.vendorID })
    }
}
