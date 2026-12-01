import Foundation

package struct PointerClickAlignment {
    /// 原版会紧接着移动发按键，由系统读取光标位置。只补偿这一小段事件间隔。
    private static let interval: TimeInterval = 0.012
    private var move: PointerEvent?
    private var press: (original: PointerEvent, target: CGPoint)?

    package init() {}

    package mutating func correctedLocation(for event: PointerEvent, in region: CGRect) -> CGPoint? {
        let previousMove = move
        let previousPress = press
        move = nil
        press = nil
        switch event.kind {
        case .move:
            if region.contains(event.location) { move = event }
        case .leftDown:
            if let previousMove,
               Self.follows(event, previousMove),
               region.contains(event.location), region.contains(previousMove.location),
               event.location != previousMove.location {
                press = (event, previousMove.location)
                return previousMove.location
            }
        case .leftUp:
            if let previousPress,
               Self.follows(event, previousPress.original),
               event.location == previousPress.original.location,
               region.contains(event.location), region.contains(previousPress.target) {
                return previousPress.target
            }
        case .leftDrag:
            break
        }
        return nil
    }

    private static func follows(_ event: PointerEvent, _ previous: PointerEvent) -> Bool {
        let elapsed = event.time - previous.time
        return elapsed >= 0 && elapsed <= interval
    }
}

/// 可补偿坐标的注入进程和本机单调时钟上的有效期，由适配器在核验会话与画面后提交。
package struct PointerClickSource: Equatable, Sendable {
    package let pid: Int32
    package let userData: Int64
    package let validUntil: TimeInterval

    package init(pid: Int32, userData: Int64, validUntil: TimeInterval) {
        self.pid = pid
        self.userData = userData
        self.validUntil = validUntil
    }
}
