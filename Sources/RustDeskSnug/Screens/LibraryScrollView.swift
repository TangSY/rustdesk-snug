import AppKit
import RustDeskSnugCore
import SwiftUI

/// RustDesk 把单指滑动传成左键拖动。Snug 自己的列表可以用和 UU 一样的手势翻译。
struct LibraryScrollView<Content: View>: View {
    let source: () -> PointerClickSource?
    @ViewBuilder let content: () -> Content

    var body: some View {
        ScrollView {
            content().background(DragScrollAttachment(source: source).frame(width: 0, height: 0))
        }
        .scrollIndicators(.never)
    }
}

private struct DragScrollAttachment: NSViewRepresentable {
    let source: () -> PointerClickSource?

    func makeNSView(context: Context) -> DragScrollView { DragScrollView() }

    func updateNSView(_ view: DragScrollView, context: Context) {
        view.source = source
        view.attach()
    }

    static func dismantleNSView(_ view: DragScrollView, coordinator: ()) { view.detach() }
}

/// 保留 SwiftUI 的点击、滚轮、置顶页签和程序化滚动。手势只附着在这一段滚动内容的容器上。
private final class DragScrollView: NSView {
    var source: () -> PointerClickSource? = { nil }
    private weak var scrollView: NSScrollView?
    private var monitor: Any?
    private var translator = TouchTranslator()
    private var timer: Timer?
    private var press: Press?

    private struct Press {
        let event: NSEvent
        let source: PointerClickSource
    }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        attach()
    }

    func attach() {
        let container = window == nil ? nil : enclosingScrollView
        guard scrollView !== container else { return }
        detach()
        guard let container else { return }
        scrollView = container
        monitor = NSEvent.addLocalMonitorForEvents(matching: [.leftMouseDown, .leftMouseDragged, .leftMouseUp]) { [weak self] event in
            guard let self else { return event }
            return self.take(event)
        }
    }

    func detach() {
        if let monitor { NSEvent.removeMonitor(monitor) }
        self.monitor = nil
        scrollView = nil
        press = nil
        stopTimer()
        translator = TouchTranslator()
    }

    private func take(_ event: NSEvent) -> NSEvent? {
        if event.type == .leftMouseDown { return begin(event) }
        guard let press else { return event }
        guard event.matchesPointerSource(press.source) else { return event }
        guard event.window === window else { self.press = nil; return event }
        let released = event.type == .leftMouseUp
        if released { self.press = nil }
        guard !released || press.event.eventNumber == 0 || event.eventNumber == 0 || press.event.eventNumber == event.eventNumber else {
            translator = TouchTranslator()
            return event
        }
        guard currentSource().map(event.matchesTouchSource) == true else {
            stopTimer()
            translator = TouchTranslator()
            return nil
        }

        let response = translator.handle(.init(released ? .release : .drag, at: point(for: event), time: event.timestamp), in: nil)
        if response.passOriginal || response.commands.contains(.replayPress) || response.commands.contains(where: {
            if case .rightClick = $0 { return true }
            return false
        }) {
            return replay(press.event, then: event)
        }
        apply(response)
        if released { startTimer(source: press.source) }
        return nil
    }

    private func begin(_ event: NSEvent) -> NSEvent? {
        press = nil
        guard let source = currentSource(), event.matchesTouchSource(source), let window, event.window === window,
              let scroll = scrollView, scroll.documentView != nil,
              scroll.contentView.bounds.contains(scroll.contentView.convert(event.locationInWindow, from: nil)) else { return event }
        // 型号页把搜索和宽高输入放在同一个滚动容器内，文本框优先接收按下和拖动。
        if let parent = scroll.superview, let hit = scroll.hitTest(parent.convert(event.locationInWindow, from: nil)),
           sequence(first: hit, next: { $0.superview }).contains(where: { $0 is NSTextField || $0 is NSTextView }) {
            stopTimer()
            translator = TouchTranslator()
            return event
        }
        let point = point(for: event)
        let frame = CGRect(x: 0, y: -window.frame.height, width: window.frame.width, height: window.frame.height)
        // 内容放得下也要区分点按和滑动，以免短列表把横划当成点开一行。
        let response = translator.handle(.init(.press, at: point, time: event.timestamp), in: TouchRegion(screen: frame))
        stopTimer()
        apply(response)
        guard !response.passOriginal else { return event }
        press = Press(event: event, source: source)
        return nil
    }

    private func replay(_ down: NSEvent, then event: NSEvent) -> NSEvent? {
        press = nil
        translator = TouchTranslator()
        // 直接交给目标窗口，绕过本地监听；放行当前事件之前，SwiftUI 已接到原来的按下。
        window?.sendEvent(down)
        return event
    }

    private func point(for event: NSEvent) -> CGPoint {
        // 窗口坐标不会随列表滚动。翻成手指向下为正，和共享手势翻译一致。
        CGPoint(x: event.locationInWindow.x, y: -event.locationInWindow.y)
    }

    private func currentSource() -> PointerClickSource? {
        guard window?.isVisible == true, let source = source(),
              source.validUntil > ProcessInfo.processInfo.systemUptime else { return nil }
        return source
    }

    private func apply(_ response: TouchResponse) {
        for command in response.commands {
            guard case .scroll(let step) = command else { continue }
            scroll(by: step.deltaY)
        }
    }

    private func scroll(by dy: CGFloat) {
        guard dy != 0, let scroll = scrollView else { return }
        let clip = scroll.contentView
        let bounds = clip.constrainBoundsRect(clip.bounds.offsetBy(dx: 0, dy: clip.isFlipped ? -dy : dy))
        clip.scroll(to: bounds.origin)
        scroll.reflectScrolledClipView(clip)
    }

    private func startTimer(source: PointerClickSource) {
        guard translator.isCoasting else { return }
        let timer = Timer(timeInterval: 1 / Momentum.frameRate, repeats: true) { [weak self] timer in
            guard let self else { timer.invalidate(); return }
            MainActor.assumeIsolated {
                guard let current = self.currentSource(), current.pid == source.pid, current.userData == source.userData,
                      let step = self.translator.momentumFrame() else {
                    self.stopTimer()
                    self.translator = TouchTranslator()
                    return
                }
                self.scroll(by: step.deltaY)
                if !self.translator.isCoasting { self.stopTimer() }
            }
        }
        self.timer = timer
        RunLoop.main.add(timer, forMode: .common)
    }

    private func stopTimer() {
        timer?.invalidate()
        timer = nil
    }
}

extension NSEvent {
    func matchesTouchSource(_ source: PointerClickSource) -> Bool {
        modifierFlags.intersection([.command, .control, .option, .shift]).isEmpty && matchesPointerSource(source)
    }

    fileprivate func matchesPointerSource(_ source: PointerClickSource) -> Bool {
        guard let raw = cgEvent else { return false }
        return raw.getIntegerValueField(.eventSourceUnixProcessID) == Int64(source.pid)
            && raw.getIntegerValueField(.eventSourceUserData) == source.userData
    }
}
