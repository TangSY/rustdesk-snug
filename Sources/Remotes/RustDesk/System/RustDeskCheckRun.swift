import Foundation
import RemoteRustDesk
import RustDeskSnugCore
import RustDeskSnugSystem

@MainActor
package enum RustDeskCheckRun {
    package static func run(hours: Int) -> Int32 {
        let remote = RustDeskRemote.identity
        let now = Date()
        let since = now.addingTimeInterval(-TimeInterval(hours) * 3600)
        let history = RustDeskSnugLogDigest(lines: RemoteCheckTools.projectLog(), since: since, remote: remote.logName)
        let items = RustDeskCheck.evaluate(version: RustDeskDump.installedVersion(), signals: RustDeskDump.current(), history: history,
                                           projectDisplays: RemoteCheckTools.onlineProjectDisplays())
        print(RemoteCheck.report(items, remote: remote, hours: hours, at: now))
        return RemoteCheck.exitCode(items)
    }
}
