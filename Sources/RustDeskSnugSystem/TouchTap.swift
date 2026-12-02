// 手势翻译的系统部分：一个事件监听，只接管登记的远控注入的指针事件，按是哪一家交给手势管线（TouchPipeline：
// 这家的整理 → 共用的翻译器），再照它交出的一步放行或吞掉原事件、补发点击、右键或滚动（事件怎么读、怎么拼见 TouchEvents）。
// 管的范围是每块要翻译手势的屏一块；本机的触控板、鼠标一律不碰。
// 跑在独立线程上：主线程会被建屏、搬窗口卡住，监听回调一慢，系统会让全机的鼠标跟着卡
import CoreGraphics
import Foundation
import os
import RustDeskSnugCore

package struct TouchClickTarget: Sendable {
    package let source: PointerClickSource
    package let screen: CGRect
    package let closeButton: CloseButton?

    package init(source: PointerClickSource, screen: CGRect, closeButton: CloseButton?) {
        self.source = source
        self.screen = screen
        self.closeButton = closeButton
    }
}

private struct TouchCoverage {
    var regions: [TouchRegion] = []
    var clickTarget: TouchClickTarget?
}

/// 主线程用的开关。每次开启是一个独立的监听会话：关掉马上再开，新旧两个线程互不共用状态
@MainActor
public final class TouchTap {
    /// 手势翻译管的范围（CGEvent 坐标），每块要翻译手势的屏一块。主线程写，监听线程读
    private let coverage = OSAllocatedUnfairLock(initialState: TouchCoverage())
    private var session: TapSession?
    /// 各家已登记的远控：认哪个进程注入的事件、怎么整理，按登记顺序
    private let remotes: [RemoteIdentity]
    /// 手机上点了屏上那个窗口的关闭按钮（核对过、点击已经吞掉了），交回窗口编号：在主线程上调
    public var onCloseWindow: ((UInt32) -> Void)?

    public init(remotes: [RemoteIdentity]) {
        self.remotes = remotes.filter { !$0.normalizer.consumes.isEmpty }
    }

    /// 只在这几块范围里翻译手势，一块都没有就关掉监听。范围变了（换档、屏幕重排）照样调，监听不用重开。
    /// 要翻译却建不起事件监听（多半是没有辅助功能权限）时交回 false，下次调用再试
    package func setRegions(_ regions: [TouchRegion], clickTarget: TouchClickTarget? = nil) -> Bool {
        coverage.withLock { $0 = TouchCoverage(regions: regions, clickTarget: clickTarget) }
        guard !regions.isEmpty else {
            stop()
            return true
        }
        return start()
    }

    /// 起监听线程，等它报告监听建没建成
    private func start() -> Bool {
        guard session == nil else { return true }
        let next = TapSession(coverage: coverage, remotes: remotes) { [weak self] window in
            DispatchQueue.main.async { MainActor.assumeIsolated { self?.onCloseWindow?(window) } }
        }
        guard next.start() else {
            Log.error("手势翻译开不起来：建事件监听失败（多半是没有辅助功能权限）")
            return false
        }
        session = next
        Log.info("手势翻译已开启（只接管 \(remotes.map(\.injector.executableName).joined(separator: "、")) 发来、在 rustdesk-snug 屏里的操作）")
        return true
    }

    /// 一次远程结束：手势层从头认（见 TouchPipeline.reset）。监听没开时没有要清的
    public func remoteEnded() {
        coverage.withLock { $0.clickTarget = nil }
        session?.reset()
    }

    private func stop() {
        guard let session else { return }
        session.stop()
        self.session = nil
        Log.info("手势翻译已关闭")
    }
}

/// 一次监听：自己的线程、自己的 run loop、自己的状态机。除了 start / stop，其余都只在这个线程上跑
private final class TapSession: @unchecked Sendable {
    private let coverage: OSAllocatedUnfairLock<TouchCoverage>
    private let closeWindow: @Sendable (UInt32) -> Void
    /// 监听线程的 run loop：start 等它建好才返回，之后只读
    private var runLoop: CFRunLoop?

    /// 监听的事件种类：各家整理要看的并集
    private let mask: CGEventMask

    // 以下只在监听线程上访问
    private var tap: CFMachPort?
    private var pipeline: TouchPipeline
    private var heldPress: CGEvent?
    private var coastTimer: CFRunLoopTimer?
    /// 整理要的超时拍（比如停多久算松手）：第一次有人要时才建
    private var deadlineTimer: CFRunLoopTimer?
    private var injected: InjectedEvents
    private var aligningTarget: TouchClickTarget?
    private var clickAlignment = PointerClickAlignment()
    private var pendingClose: (press: CGEvent, button: CloseButton, source: PointerClickSource)?

    init(coverage: OSAllocatedUnfairLock<TouchCoverage>, remotes: [RemoteIdentity], closeWindow: @escaping @Sendable (UInt32) -> Void) {
        self.coverage = coverage
        injected = InjectedEvents(injectors: remotes.map(\.injector))
        pipeline = TouchPipeline(normalizers: remotes.map(\.normalizer))
        mask = TouchEvents.mask(for: TouchPipeline.kinds(of: remotes.map(\.normalizer)).union([.move, .leftDown, .leftDrag, .leftUp]))
        self.closeWindow = closeWindow
    }

    func start() -> Bool {
        let ready = DispatchSemaphore(value: 0)
        let thread = Thread { [self] in
            let ok = installTap()
            if ok { runLoop = CFRunLoopGetCurrent() }
            ready.signal()
            if ok { CFRunLoopRun() }
        }
        thread.name = "local.rustdesk-snug.touch"
        thread.qualityOfService = .userInteractive
        thread.start()
        // 建监听是同步的、很快，不设超时：设了超时反而会在超时后留下一个关不掉的监听。
        // signal / wait 也保证监听线程对 runLoop 的写入在这里可见
        ready.wait()
        return runLoop != nil
    }

    func stop() {
        guard let runLoop else { return }
        CFRunLoopPerformBlock(runLoop, CFRunLoopMode.commonModes.rawValue) { [self] in
            if let tap {
                CGEvent.tapEnable(tap: tap, enable: false)
                CFMachPortInvalidate(tap)
            }
            tap = nil
            stopCoasting()
            if let deadlineTimer { CFRunLoopTimerInvalidate(deadlineTimer) }
            deadlineTimer = nil
            heldPress = nil
            pendingClose = nil
            CFRunLoopStop(CFRunLoopGetCurrent())
        }
        CFRunLoopWakeUp(runLoop)
    }

    /// 在监听线程上清掉这次远程留下的：管线从头来，扣着的按下、惯性作废。和事件回调同一线程，不会撞上处理到一半的事件
    func reset() {
        guard let runLoop else { return }
        CFRunLoopPerformBlock(runLoop, CFRunLoopMode.commonModes.rawValue) { [self] in
            pipeline.reset()
            injected.reset()
            clickAlignment = PointerClickAlignment()
            heldPress = nil
            pendingClose = nil
            stopCoasting()
            settle()
        }
        CFRunLoopWakeUp(runLoop)
    }

    private func installTap() -> Bool {
        guard let tap = CGEvent.tapCreate(tap: .cgSessionEventTap, place: .headInsertEventTap, options: .defaultTap,
                                          eventsOfInterest: mask, callback: Self.callback,
                                          userInfo: Unmanaged.passUnretained(self).toOpaque()) else { return false }
        self.tap = tap
        CFRunLoopAddSource(CFRunLoopGetCurrent(), CFMachPortCreateRunLoopSource(nil, tap, 0), .commonModes)
        CGEvent.tapEnable(tap: tap, enable: true)
        return true
    }

    private static let callback: CGEventTapCallBack = { proxy, type, event, info in
        guard let info else { return Unmanaged.passUnretained(event) }
        return Unmanaged<TapSession>.fromOpaque(info).takeUnretainedValue().handle(type, event, proxy: proxy)
    }

    private func handle(_ type: CGEventType, _ event: CGEvent, proxy: CGEventTapProxy?) -> Unmanaged<CGEvent>? {
        let pass = Unmanaged.passUnretained(event)
        if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
            injected.reset()
            clickAlignment = PointerClickAlignment()
            pendingClose = nil
            if let tap { CGEvent.tapEnable(tap: tap, enable: true) }
            Log.warn("手势翻译的事件监听被系统停用（\(type == .tapDisabledByTimeout ? "回调超时" : "用户输入")），已重新开启")
            return pass
        }
        guard let kind = TouchEvents.kind(of: type) else { return pass }
        let snapshot = coverage.withLock { $0 }
        let now = ProcessInfo.processInfo.systemUptime
        alignClick(kind, event: event, target: snapshot.clickTarget, now: now)
        if handleCloseClick(kind, event: event, target: snapshot.clickTarget, now: now, proxy: proxy) { return nil }
        guard !TouchEvents.isReplay(event), let source = injected.source(of: event) else { return pass }

        let raw = PointerEvent(kind, at: event.location, time: now)
        let step = pipeline.take(raw, from: source, regions: snapshot.regions)
        run(step, original: event)
        return step.passOriginal ? pass : nil
    }

    private func alignClick(_ kind: PointerEvent.Kind, event: CGEvent, target: TouchClickTarget?, now: TimeInterval) {
        if aligningTarget?.source.pid != target?.source.pid ||
            aligningTarget?.source.userData != target?.source.userData ||
            aligningTarget?.screen != target?.screen {
            clickAlignment = PointerClickAlignment()
        }
        aligningTarget = target
        guard let target else { return }
        let relativeMove = kind == .move &&
            (event.getIntegerValueField(.mouseEventDeltaX) != 0 || event.getIntegerValueField(.mouseEventDeltaY) != 0)
        guard now < target.source.validUntil, Self.matches(event, source: target.source),
              Self.unmodified(event), !relativeMove else {
            clickAlignment = PointerClickAlignment()
            return
        }
        let raw = PointerEvent(kind, at: event.location, time: TimeInterval(event.timestamp) / 1_000_000_000)
        if let location = clickAlignment.correctedLocation(for: raw, in: target.screen) {
            event.location = location
        }
    }

    /// 关闭按钮即使来自实体鼠标也表示同一个动作。只暂扣命中已核对按钮的左键，
    /// 拖走或按钮换了位置便按顺序补回原操作，不接管应用里的其他拖动。
    private func handleCloseClick(_ kind: PointerEvent.Kind, event: CGEvent, target: TouchClickTarget?,
                                  now: TimeInterval, proxy: CGEventTapProxy?) -> Bool {
        guard kind != .move, !TouchEvents.isReplay(event) else { return false }
        let pending = pendingClose
        pendingClose = nil
        if kind != .leftDown, let pending, Self.matches(event, source: pending.source) {
            let first = pending.press.getIntegerValueField(.mouseEventNumber)
            let last = event.getIntegerValueField(.mouseEventNumber)
            let paired = first == 0 || last == 0 || first == last
            guard kind != .leftUp || paired else { return false }
            if paired, let target, now < target.source.validUntil, target.closeButton == pending.button,
               Self.matches(event, source: target.source), Self.unmodified(event),
               event.timestamp >= pending.press.timestamp, event.timestamp - pending.press.timestamp <= 1_000_000_000,
               pending.button.frame.contains(event.location) {
                if kind == .leftDrag {
                    let scale = ScreenFit.scale(screen: target.screen.size)
                    if !TouchTranslator.movedPastSlop(from: pending.press.location, to: event.location, scale: scale) {
                        // 按下和轻微抖动先扣在一起，松手时才决定是否走先归位再关。
                        pendingClose = pending
                        return true
                    }
                } else if acceptClose(pending.button, at: pending.press.location) {
                    return true
                }
            }
            // 通过当前监听位置补发按下，系统会先处理它，再处理回调放行的拖动或抬起。
            pending.press.tapPostEvent(proxy)
            return false
        }
        guard kind == .leftDown, let target, now < target.source.validUntil,
              Self.matches(event, source: target.source), Self.unmodified(event),
              let button = target.closeButton, button.frame.contains(event.location),
              button.isFrontmost(at: event.location, onScreen: Self.onScreen()), let press = event.copy() else { return false }
        pendingClose = (press, button, target.source)
        return true
    }

    private static func matches(_ event: CGEvent, source: PointerClickSource) -> Bool {
        event.getIntegerValueField(.eventSourceUnixProcessID) == Int64(source.pid)
            && event.getIntegerValueField(.eventSourceUserData) == source.userData
    }

    private static func unmodified(_ event: CGEvent) -> Bool {
        event.flags.intersection([.maskShift, .maskControl, .maskAlternate, .maskCommand]).isEmpty
    }

    private func acceptClose(_ button: CloseButton, at point: CGPoint) -> Bool {
        guard button.isFrontmost(at: point, onScreen: Self.onScreen()) else { return false }
        closeWindow(button.window)
        return true
    }

    /// 照管线交出的一步做。original：这一步对应的原事件；超时拍没有
    private func run(_ step: TouchStep, original: CGEvent?) {
        for action in step.actions {
            switch action {
            case .holdOriginal: heldPress = original?.copy()
            case .perform(let command, let region): perform(command, current: original, region: region)
            case .dropHeld: heldPress = nil
            }
        }
        settle()
    }

    /// 管线变了之后：惯性、超时拍的计时器跟上
    private func settle() {
        if pipeline.isCoasting { startCoasting() }
        scheduleDeadline()
    }

    private func perform(_ command: TouchCommand, current: CGEvent?, region: TouchRegion?) {
        switch command {
        case .replayPress:
            TouchEvents.post(heldPress)
            heldPress = nil
        case .replayCurrent:
            guard let current else {
                Log.error("手势翻译要补发当前事件，可这一步没有原事件（超时拍）：跳过")
                return
            }
            TouchEvents.post(current.copy())
        case .rightClick(let point):
            TouchEvents.rightClick(at: point).forEach(TouchEvents.post)
        case .scroll(let step):
            TouchEvents.post(TouchEvents.scroll(step))
        case .closeWindow(let point):
            // 按钮位置是铺好时读的：点下去这一刻再问一次窗口服务器（不经过 App，很快），对不上就照常点
            if let button = region?.closeButton, acceptClose(button, at: point) {
                heldPress = nil
            } else {
                Log.info("点在屏上那个窗口原来的关闭按钮处，但那里已经不是它的关闭按钮（挪走、被盖住或全屏了），照常点击")
                perform(.replayPress, current: current, region: region)
                perform(.replayCurrent, current: current, region: region)
            }
        }
    }

    /// 指针那一层：窗口服务器画指针用的窗口，总在最前、跟着指针走，但不接点击
    private static let pointerLevel = Int(CGWindowLevelForKey(.cursorWindow))

    /// 窗口服务器里此刻在屏上的窗口，从前到后
    private static func onScreen() -> [(id: UInt32, frame: CGRect, isPointer: Bool)] {
        let list = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]]
        return (list ?? []).compactMap { info in
            guard let id = (info[kCGWindowNumber as String] as? NSNumber)?.uint32Value,
                  let bounds = info[kCGWindowBounds as String] as? NSDictionary,
                  let frame = CGRect(dictionaryRepresentation: bounds as CFDictionary) else { return nil }
            return (id, frame, ((info[kCGWindowLayer as String] as? NSNumber)?.intValue ?? 0) >= pointerLevel)
        }
    }

    /// 惯性：在监听线程的 run loop 上按 60fps 走，走完自己停
    private func startCoasting() {
        guard coastTimer == nil else { return }
        let timer = CFRunLoopTimerCreateWithHandler(nil, CFAbsoluteTimeGetCurrent(), 1 / Momentum.frameRate, 0, 0) { [self] _ in
            if let step = pipeline.momentumFrame() { TouchEvents.post(TouchEvents.scroll(step)) }
            if !pipeline.isCoasting { stopCoasting() }
        }
        coastTimer = timer
        CFRunLoopAddTimer(CFRunLoopGetCurrent(), timer, .commonModes)
    }

    private func stopCoasting() {
        guard let timer = coastTimer else { return }
        CFRunLoopTimerInvalidate(timer)
        coastTimer = nil
    }

    /// 超时拍：把计时器拨到整理要的下一个时刻（单调钟换算成 CFAbsoluteTime），没人要就拨到很远。
    /// 只有直通的整理时一直没人要，计时器从不建
    private func scheduleDeadline() {
        guard let due = pipeline.deadline else {
            if let deadlineTimer { CFRunLoopTimerSetNextFireDate(deadlineTimer, .greatestFiniteMagnitude) }
            return
        }
        let fire = CFAbsoluteTimeGetCurrent() + max(0, due - ProcessInfo.processInfo.systemUptime)
        if let deadlineTimer {
            CFRunLoopTimerSetNextFireDate(deadlineTimer, fire)
            return
        }
        // 间隔给得很大：每次都由 scheduleDeadline 拨下一次
        let timer = CFRunLoopTimerCreateWithHandler(nil, fire, 1e9, 0, 0) { [self] _ in
            let step = pipeline.tick(at: ProcessInfo.processInfo.systemUptime, regions: coverage.withLock { $0.regions })
            run(step, original: nil)
        }
        deadlineTimer = timer
        CFRunLoopAddTimer(CFRunLoopGetCurrent(), timer, .commonModes)
    }
}
