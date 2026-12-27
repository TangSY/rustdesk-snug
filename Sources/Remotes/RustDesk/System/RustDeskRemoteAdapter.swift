import Foundation
import RemoteRustDesk
import RustDeskSnugCore

@MainActor
package final class RustDeskRemoteAdapter: RemoteAdapter {
    package static let identity = RustDeskRemote.identity
    private var latest: Locked<RustDeskSignals>?
    private var poller: Task<Void, Never>?

    package init() {}

    package func start() {
        guard poller == nil else { return }
        let latest = Locked(RustDeskSignals(status: .unavailable, observedAt: ProcessInfo.processInfo.systemUptime))
        self.latest = latest
        poller = Task.detached(priority: .utility) {
            let clock = ContinuousClock()
            var host = RustDeskHost()
            var previous = latest.withLock { $0 }
            var lastStatus: RustDeskSignals.Status?
            while !Task.isCancelled {
                let nextPoll = clock.now.advanced(by: .milliseconds(500))
                let next = host.sample(previous: previous)
                if lastStatus != next.status {
                    if case .logFailure(let reason) = next.status {
                        Log.warn(reason)
                    } else if case .streams = next.status {
                        if case .logFailure = lastStatus { Log.info("RustDesk 推流日志恢复") }
                    } else if next.status == .unavailable {
                        let detail = next.failure.map { "：\($0.detail)" } ?? ""
                        Log.warn("RustDesk 当前用户的本机会话状态不可读\(detail)")
                    } else if lastStatus == .unavailable, case .count = next.status {
                        Log.info("RustDesk 当前用户的本机会话状态可读")
                    }
                }
                if previous.captureDisplay != next.captureDisplay {
                    let display = next.captureDisplay.map { "#\($0)" } ?? "未知"
                    Log.info("RustDesk 捕获屏：\(display)")
                }
                latest.withLock { $0 = next }
                previous = next
                lastStatus = next.status
                do { try await clock.sleep(until: nextPoll) } catch { break }
            }
        }
    }

    package func stop() {
        poller?.cancel()
        poller = nil
        latest = nil
    }

    package func sample(wallClock: Date) -> RemoteObservation {
        let now = ProcessInfo.processInfo.systemUptime
        return (latest?.withLock { $0 } ?? RustDeskSignals(status: .unavailable, observedAt: now)).observation(at: now)
    }
}
