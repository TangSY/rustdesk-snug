import Foundation
import RustDeskSnugCore

package enum RustDeskCaptureEvent: Equatable {
    case opened(Int)
    case target(slot: Int, display: DisplayID)
    case subscribed(Int)
    case closed(Int)
    case serviceEnded(Int)
    case auxiliaryOpened(Int)
    case auxiliaryClosed(Int)
    case initialized
    case captureChanged
}

/// 授权状态独立由 IPC 提供。这里只追踪同一 RustDesk 进程的捕获服务。
package struct RustDeskCapture {
    private struct Capture {
        var target: DisplayID?
        var subscribed = false
    }

    private var slots: [Int: Capture] = [:]
    private var confirmed: [Int: DisplayID] = [:]
    private var auxiliary: Set<Int> = []

    package init() {}

    package var display: DisplayID? {
        guard slots.count == 1, let only = slots.values.first, only.subscribed else { return nil }
        return only.target
    }

    package mutating func take(_ event: RustDeskCaptureEvent) {
        switch event {
        case .opened(let slot):
            slots[slot] = Capture()
        case .target(let slot, let id):
            guard slots[slot] != nil else { return }
            slots[slot] = Capture(target: id)
            if confirmed[slot] != id { confirmed.removeValue(forKey: slot) }
        case .subscribed(let slot):
            guard let target = slots[slot]?.target else { return }
            slots[slot]?.subscribed = true
            confirmed[slot] = target
        case .closed(let slot):
            slots.removeValue(forKey: slot)
        case .serviceEnded(let slot):
            // 捕获失败可以重建并保留订阅。正常退出循环时，旧订阅已不适用于下一次捕获。
            slots.removeValue(forKey: slot)
            confirmed.removeValue(forKey: slot)
        case .auxiliaryOpened(let slot):
            auxiliary.insert(slot)
        case .auxiliaryClosed(let slot):
            auxiliary.remove(slot)
        case .initialized:
            // 同屏重建捕获时，原有订阅者不会再产生 snapshot。只有单路视频服务时才能归属这条无编号的初始化日志。
            guard slots.count == 1, auxiliary.isEmpty, let (slot, capture) = slots.first,
                  let target = capture.target, confirmed[slot] == target else { return }
            slots[slot]?.subscribed = true
        case .captureChanged:
            // 上游也会在第一帧前给拓扑更新调用 snapshot。丢掉尚未确认的目标，等捕获服务重建。
            for slot in Array(slots.keys) where slots[slot]?.subscribed == false {
                slots[slot]?.target = nil
            }
        }
    }
}

package struct RustDeskCaptureParser {
    private let formatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd HH:mm:ss.SSSSSS XXXXX"
        return formatter
    }()

    package init() {}

    package func parse(_ line: Substring) -> (date: Date, event: RustDeskCaptureEvent)? {
        guard line.first == "[", let timestampEnd = line.firstIndex(of: "]"),
              let sourceStart = line[timestampEnd...].firstIndex(of: "["),
              let sourceEnd = line[sourceStart...].firstIndex(of: "]") else { return nil }
        let source = line[line.index(after: sourceStart)..<sourceEnd]
        let message = line[line.index(after: sourceEnd)...].dropFirst()
        guard let event = Self.event(source: source, message: message),
              let date = formatter.date(from: String(line[line.index(after: line.startIndex)..<timestampEnd])) else { return nil }
        return (date, event)
    }

    private static func event(source: Substring, message: Substring) -> RustDeskCaptureEvent? {
        switch source {
        case "src/server/video_service.rs:1043":
            return slot(after: "new video service: monitor", in: message).map(RustDeskCaptureEvent.opened)
                ?? slot(after: "new video service: camera", in: message).map(RustDeskCaptureEvent.auxiliaryOpened)
        case "src/server/video_service.rs:1055":
            return slot(after: "stop video service: monitor", in: message).map(RustDeskCaptureEvent.closed)
                ?? slot(after: "stop video service: camera", in: message).map(RustDeskCaptureEvent.auxiliaryClosed)
        case "src/server/service.rs:196":
            return slot(after: "Call snapshot of monitor", before: " service", in: message).map(RustDeskCaptureEvent.subscribed)
        case "src/server/service.rs:321":
            return slot(after: "Exit monitor", before: " service inner loop", in: message).map(RustDeskCaptureEvent.serviceEnded)
        case "src/server/service.rs:326":
            return slot(after: "Service monitor", before: " exit", in: message).map(RustDeskCaptureEvent.serviceEnded)
        case "src/server/video_service.rs:707":
            return message.hasPrefix("initial quality: ") ? .initialized : nil
        case "src/server/video_service.rs:1397":
            return message.hasPrefix("Display ") && message.hasSuffix(" changed") ? .captureChanged : nil
        case "src/server/video_service.rs:487":
            guard let match = message.wholeMatch(of: /#displays=([0-9]+), current=([0-9]+), origin: \([^)]*\), width=[0-9]+, height=[0-9]+, cpus=[0-9]+\/[0-9]+, name:([0-9]+)/),
                  let count = Int(match.1), let slot = Int(match.2), slot < count, slot < 64,
                  let display = DisplayID(match.3), display != 0 else { return nil }
            return .target(slot: slot, display: display)
        default:
            return nil
        }
    }

    private static func slot(after prefix: String, before suffix: String = "", in message: Substring) -> Int? {
        guard message.hasPrefix(prefix), suffix.isEmpty || message.hasSuffix(suffix) else { return nil }
        let tail = message.dropFirst(prefix.count).dropLast(suffix.count)
        guard tail.allSatisfy(\.isNumber), let slot = Int(tail), (0..<64).contains(slot) else { return nil }
        return slot
    }
}
