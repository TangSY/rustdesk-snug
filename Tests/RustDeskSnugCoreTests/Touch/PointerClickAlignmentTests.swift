import Foundation
import RustDeskSnugCore
import Testing

struct PointerClickAlignmentTests {
    private let screen = CGRect(x: -540, y: 0, width: 540, height: 950)
    private let stale = CGPoint(x: -540, y: 0)
    private let target = CGPoint(x: -387, y: 656)

    @Test("回放移动后仍落在上一位置的左键按下和抬起")
    func staleClick() {
        var alignment = PointerClickAlignment()
        #expect(alignment.correctedLocation(for: PointerEvent(.move, at: target, time: 0), in: screen) == nil)
        #expect(alignment.correctedLocation(for: PointerEvent(.leftDown, at: stale, time: 0.001390), in: screen) == target)
        #expect(alignment.correctedLocation(for: PointerEvent(.leftUp, at: stale, time: 0.001421), in: screen) == target)
        #expect(alignment.correctedLocation(for: PointerEvent(.leftUp, at: stale, time: 0.001422), in: screen) == nil)
    }

    @Test("保留同位置正常点击、跨屏、较早移动和未配对事件")
    func unrelatedClick() {
        let physical = CGPoint(x: 1, y: 440)
        for (move, down, delay) in [
            (target, target, 0.001),
            (target, physical, 0.001),
            (physical, stale, 0.001),
            (target, stale, 0.5),
            (target, stale, -0.001),
        ] {
            var alignment = PointerClickAlignment()
            #expect(alignment.correctedLocation(for: PointerEvent(.move, at: move, time: 1), in: screen) == nil)
            #expect(alignment.correctedLocation(for: PointerEvent(.leftDown, at: down, time: 1 + delay), in: screen) == nil)
            #expect(alignment.correctedLocation(for: PointerEvent(.leftUp, at: down, time: 1 + delay + 0.001), in: screen) == nil)
        }
    }

    @Test("拖动、超时或清除后不得再把抬起改到旧目标")
    func stopsPairing() {
        for intervening in [PointerEvent.Kind.leftDrag, .move, .leftUp, nil] {
            var alignment = PointerClickAlignment()
            _ = alignment.correctedLocation(for: PointerEvent(.move, at: target, time: 0), in: screen)
            #expect(alignment.correctedLocation(for: PointerEvent(.leftDown, at: stale, time: 0.001), in: screen) == target)
            if let intervening {
                #expect(alignment.correctedLocation(for: PointerEvent(intervening, at: stale, time: 0.2), in: screen) == nil)
            } else {
                alignment = PointerClickAlignment()
            }
            #expect(alignment.correctedLocation(for: PointerEvent(.leftUp, at: stale, time: 0.21), in: screen) == nil)
        }
    }
}
