import Foundation
import RemoteRustDesk
import RustDeskSnugCore

struct RustDeskDriver: RemoteDriver {
    let identity = RustDeskRemote.identity
    let namesControllers = false
    let reportsStreamedDisplay = true
    let injectorPath = "/Applications/RustDesk.app/Contents/MacOS/RustDesk"
    let appBundleID = RustDeskRemote.bundleID

    func idle() -> RemoteObservation { observation(.count(0)) }
    func unreadable() -> RemoteObservation { observation(.unavailable) }
    func connected(controllers: [String]) -> RemoteObservation { observation(.count(1)) }
    func streaming(_ display: DisplayID) -> RemoteObservation {
        var capture = RustDeskCapture()
        capture.take(.opened(0))
        capture.take(.target(slot: 0, display: display))
        capture.take(.subscribed(0))
        return RustDeskSignals(status: .count(1), observedAt: 10, capture: capture.display.map(RustDeskSignals.Capture.confirmed) ?? .waiting).observation(at: 10)
    }
    func reaching(listed: Set<DisplayID>, online: Set<DisplayID>) -> RemoteObservation? { nil }

    // 检查已知输入经过系统安排后原样通过。具体移动端序列另用实测夹具。
    func touchEvents(_ gesture: FingerGesture) -> [PointerEvent] {
        [.init(.leftDown, at: .init(x: 100, y: 100), time: 10),
         .init(.leftDrag, at: .init(x: 100, y: 200), time: 10.1),
         .init(.leftUp, at: .init(x: 100, y: 200), time: 10.2)]
    }

    func outcome(_ gesture: FingerGesture) -> GestureOutcome { GestureOutcome() }

    private func observation(_ status: RustDeskSignals.Status) -> RemoteObservation {
        RustDeskSignals(status: status, observedAt: 10).observation(at: 10)
    }
}
