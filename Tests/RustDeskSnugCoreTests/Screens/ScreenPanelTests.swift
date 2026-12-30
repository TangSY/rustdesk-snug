import Foundation
import Testing
@testable import RustDeskSnugCore

@Suite("撤屏前收面板（#74）")
@MainActor
struct ScreenPanelTests {
    @Test("先停止摆面板，再等窗口服务器确认最后一个面板消失，最后释放屏幕", arguments: ScreenBehavior.allCases)
    func waitsForPanels(_ behavior: ScreenBehavior) async throws {
        let rig = try Rig()
        var wish = rig.desk.wish
        wish.behavior = behavior
        rig.set.setWishes([wish])
        await rig.set.idle()
        rig.timeline.advance(10)
        rig.journal.clear()
        rig.set.clearPanels = { [unowned rig] id in
            #expect(rig.set.state.desks[id]?.display == nil)
            rig.journal.add("panels \(id)")
            return [rig.panel(900, hiddenAfter: 0.15), rig.panel(901, hiddenAfter: 0.05)]
        }
        let start = rig.timeline.now
        rig.set.setWishes([])
        await rig.set.idle()
        #expect(rig.journal.all == ["snapshot", "panels phone", "retire 101", "restore"])
        let waited = try #require(rig.displays.retiredAt[101]) - start
        #expect(waited >= 0.15 && waited < 0.2)
    }

    @Test("多个面板一直显示也只等一个超时周期")
    func timeout() async throws {
        let rig = try Rig()
        await rig.ready()
        rig.timeline.advance(10)
        rig.set.clearPanels = { [unowned rig] _ in [rig.panel(900), rig.panel(901)] }
        let start = rig.timeline.now
        rig.set.setWishes([])
        await rig.set.idle()
        let waited = try #require(rig.displays.retiredAt[101]) - start
        #expect(waited >= ScreenSet.panelTimeout && waited < ScreenSet.panelTimeout + 0.1)
    }
}

@MainActor
private extension Rig {
    func panel(_ id: UInt32, hiddenAfter delay: TimeInterval? = nil) -> WindowKey {
        let key = WindowKey(pid: 1, id: id)
        windows.add(key, frame: phoneArea)
        if let delay { windows.vanish(key, at: timeline.now + delay) }
        return key
    }
}
