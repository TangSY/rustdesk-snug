// --check-remote uu [小时]：UU远程 兼容自检（rustdesk-snug dev remote-check uu 调）。收集事实交给 UUCheck 判定、打出报告，
// 并把原始材料写进 ~/Library/Logs/rustdesk-snug-uu-check/（每次覆盖，见 RemoteCheckTools）：UU 的推流日志、上一次远程前后 UURemoteServer 的全部日志、
// 这段时间的 rustdesk-snug 日志、UU 的界面树、哪些程序链接了抓屏框架。哪项不对直接看材料，不用再一步步复现。
// 只读：不点 UU、不碰屏幕
import AppKit
import RemoteUU
import RustDeskSnugCore
import RustDeskSnugSystem

@MainActor
package enum UUCheckRun {
    package static func run(hours: Int) -> Int32 {
        let now = Date()
        let since = now.addingTimeInterval(-TimeInterval(hours) * 3600)
        var files: [String: String] = [:]

        let installed = RemoteCheckTools.installedApp(bundleID: UURemote.bundleID)
        let bundle = installed?.url, version = installed?.version
        let scan = bundle.map { RemoteCheckTools.scanBundle($0, for: RemoteCheckTools.captureNeedles) }
        let servers = scan?.programs.filter { ($0 as NSString).lastPathComponent == UURemote.serverProcess } ?? []
        let linkers = scan?.hits[CaptureCheck.frameworkName] ?? []
        files["uu-binaries.txt"] = ([bundle.map { "UU远程：\($0.path)（\(version ?? "版本未知")）" } ?? "UU远程：没装"]
            + ["\(CaptureCheck.frameworkName)：\(linkers.joined(separator: "、"))"]
            + ["\(UURemote.serverProcess)：\(servers.joined(separator: "、"))"]).joined(separator: "\n")

        let captureLog = RemoteCheckTools.captureLog(UURemote.capture, hours: hours)
        files["uu-capture.ndjson"] = captureLog?.text

        let projectLines = RemoteCheckTools.projectLog()
        let digest = RustDeskSnugLogDigest(lines: projectLines, since: since, remote: UURemote.identity.logName)
        files["rustdesk-snug.log"] = RustDeskSnugLogDigest.recent(projectLines, since: since).joined(separator: "\n")
        files["uu-server-last-session.ndjson"] = RemoteCheckTools.lastSessionLog(UURemote.capture, digest: digest, now: now)

        let pid = UURemoteApp.pid()
        var table: ControllerTable?
        if AX.isTrusted, let pid {
            let windows = UUAccessibility.windows(pid: pid)
            table = windows.map(ControllerTable.init) ?? .unreadable
            files["uu-ax-tree.txt"] = windows.map { UUDump.treeLines($0).joined(separator: "\n") } ?? "读不到（UU 没有窗口、没响应，或界面超出遍历上限）"
        }
        files["displays.txt"] = RemoteCheckTools.displayLines().joined(separator: "\n")
        let server = UURemoteApp.serverPID().map { CaptureCheck.Process(pid: $0, start: RemoteCheckTools.processStart($0)) }

        let facts = UUCheck.Facts(hours: hours, since: since, version: version, appRunning: pid != nil, server: server,
                                  serverExecutables: servers, captureLinkers: linkers, capture: captureLog?.records, projectLog: projectLines.map(String.init),
                                  onlineProjectDisplays: RemoteCheckTools.onlineProjectDisplays(), controllersNow: table)
        return RemoteCheckTools.conclude(UUCheck.evaluate(facts), remote: UURemote.identity, hours: hours, at: now, files: files)
    }
}
