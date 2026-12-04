// 只听不改：记录远控注入 Mac 的鼠标事件，本机触控板、鼠标不记。用 lab events 调：
//   events --pid <进程号> [秒]      按来源进程认
//   events --marker <8 个字符> [秒]  按 ASCII 编码的 eventSourceUserData 认
//   events --user-data <整数> [秒]   按 eventSourceUserData 的十进制数记录，便于核对实际来源 PID
//   events --head …                在本次会话的手势监听启动后运行，记录处理前的原始事件
// 一行一个事件：「时刻 种类 (x,y) …」，时刻是墙钟到毫秒（和 rec 的记号、推流日志对得上），滚轮另记行数、像素、相位；ts 是 CGEvent 的纳秒时间戳，录成回放夹具时用
import CoreGraphics
import Foundation

var args = Array(CommandLine.arguments.dropFirst())
let head = args.first == "--head"
if head { args.removeFirst() }
guard (2...3).contains(args.count), ["--pid", "--marker", "--user-data"].contains(args[0]) else {
    print("用法：events [--head] (--pid <进程号> | --marker <8 个字符> | --user-data <整数>) [秒]")
    exit(2)
}
let pid = args[0] == "--pid" ? Int64(args[1]) : nil
// 8 个 ASCII 字符按大端拼成一个整数。
let marker: Int64? = switch args[0] {
case "--marker": args[1].utf8.prefix(8).reduce(Int64(0)) { $0 << 8 | Int64($1) }
case "--user-data": Int64(args[1])
default: nil
}
guard pid != nil || marker != nil else {
    print("进程号或数字标记须为十进制整数")
    exit(2)
}
let limit = args.count == 3 ? Double(args[2]) : 600
guard let limit, limit.isFinite, limit > 0 else {
    print("录制时长须为正数")
    exit(2)
}
let clock = DateFormatter()
clock.dateFormat = "HH:mm:ss.SSS"
setvbuf(stdout, nil, _IOLBF, 0)

let names: [CGEventType: String] = [
    .mouseMoved: "move", .leftMouseDown: "Ldown", .leftMouseUp: "Lup", .leftMouseDragged: "Ldrag",
    .rightMouseDown: "Rdown", .rightMouseUp: "Rup", .rightMouseDragged: "Rdrag",
    .otherMouseDown: "Odown", .otherMouseUp: "Oup", .otherMouseDragged: "Odrag", .scrollWheel: "scroll",
]
let mask = names.keys.reduce(CGEventMask(0)) { $0 | (CGEventMask(1) << $1.rawValue) }

let callback: CGEventTapCallBack = { _, type, event, _ in
    if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
        print("tap disabled: \(type.rawValue)")
        return Unmanaged.passUnretained(event)
    }
    let source = event.getIntegerValueField(.eventSourceUnixProcessID)
    let userData = event.getIntegerValueField(.eventSourceUserData)
    guard pid.map({ $0 == source }) ?? (userData == marker) else { return Unmanaged.passUnretained(event) }
    let p = event.location
    var line = "\(clock.string(from: Date())) \(names[type] ?? "t\(type.rawValue)") (\(Int(p.x)),\(Int(p.y)))"
    if type == .scrollWheel {
        line += " lines=\(event.getIntegerValueField(.scrollWheelEventDeltaAxis1)),\(event.getIntegerValueField(.scrollWheelEventDeltaAxis2))"
        line += " px=\(event.getIntegerValueField(.scrollWheelEventPointDeltaAxis1)),\(event.getIntegerValueField(.scrollWheelEventPointDeltaAxis2))"
        line += " continuous=\(event.getIntegerValueField(.scrollWheelEventIsContinuous))"
        line += " phase=\(event.getIntegerValueField(.scrollWheelEventScrollPhase)) momentum=\(event.getIntegerValueField(.scrollWheelEventMomentumPhase))"
    } else if type == .mouseMoved {
        line += " delta=\(event.getIntegerValueField(.mouseEventDeltaX)),\(event.getIntegerValueField(.mouseEventDeltaY))"
    } else {
        line += " clicks=\(event.getIntegerValueField(.mouseEventClickState))"
    }
    print(line + " pid=\(source) ud=\(userData) ts=\(event.timestamp)")
    return Unmanaged.passUnretained(event)
}

guard let tap = CGEvent.tapCreate(tap: .cgSessionEventTap, place: head ? .headInsertEventTap : .tailAppendEventTap, options: .listenOnly,
                                  eventsOfInterest: mask, callback: callback, userInfo: nil) else {
    print("建不起事件监听：给跑它的终端开「辅助功能」或「输入监控」")
    exit(2)
}
CFRunLoopAddSource(CFRunLoopGetCurrent(), CFMachPortCreateRunLoopSource(nil, tap, 0), .commonModes)
CGEvent.tapEnable(tap: tap, enable: true)
print("listening")
DispatchQueue.main.asyncAfter(deadline: .now() + limit) { print("time limit"); exit(0) }
CFRunLoopRun()
