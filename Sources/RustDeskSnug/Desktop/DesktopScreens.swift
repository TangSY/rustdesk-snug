// 桌面模式的屏上 rustdesk-snug 自己的东西：每块就绪的桌面模式的屏一份 App 资源库（左边缘的小竖条，点开贴在旁边的浮层，见 DesktopLibrary）。
// 只在有人用 rustdesk-snug 的屏时显示（远程中、等重连、预览自测）。
// 和触摸模式的面板（ScreenPanels）平级、互不依赖；对外只经 DesktopIntents 动窗口，读 AppState 和 AppCatalog
import AppKit
import RustDeskSnugCore

/// 桌面模式资源库要的动作，都落在这块屏上
@MainActor
protocol DesktopIntents: AnyObject {
    /// 这块屏上的窗口原地提到前面；已经离开这块屏就放过来（见 DeskSet.focus）
    func focus(_ window: WindowInfo)
    /// 移到此屏幕：挪过来居中，不铺满、不调字号，记账、可还原
    func pull(_ window: WindowInfo)
    /// 打开 App（启动或唤回），新窗口放到这块屏
    func open(_ app: AppInfo)
    /// 把 rustdesk-snug 挪过来的这个窗口放回原处
    func putBack(_ window: WindowKey)
    /// 换这块屏的模式
    func setBehavior(_ behavior: ScreenBehavior)
    /// 置顶、取消置顶（见 AppIntents.setPinned）
    func setPinned(_ app: AppInfo, _ on: Bool)
    func dismissNotice()
}

@MainActor
final class DesktopScreens {
    private let state: AppState
    private let catalog: AppCatalog
    private let intents: (ScreenID) -> any DesktopIntents
    private var libraries: [ScreenID: DesktopLibrary] = [:]

    init(state: AppState, catalog: AppCatalog, intents: @escaping (ScreenID) -> any DesktopIntents) {
        self.state = state
        self.catalog = catalog
        self.intents = intents
        follow()
    }

    private func follow() {
        withObservationTracking {
            update()
        } onChange: { [weak self] in
            DispatchQueue.main.async { MainActor.assumeIsolated { self?.follow() } }
        }
    }

    /// 每块就绪的桌面模式的屏都挂，不管远控此刻在推哪块：没被推的屏谁都看不见，挂着无害；在远控里切过去时它已经在了
    private func update() {
        // 远程结束时由 DesktopLibrary 先隐藏，留到撤屏时才能按窗口编号等淡出结束。
        let ready = Set(state.desks.desks.filter { $0.value.display != nil && $0.value.behavior == .desktop }.keys)
        for id in libraries.keys where !ready.contains(id) { _ = clear(id) }
        for id in ready where libraries[id] == nil {
            libraries[id] = DesktopLibrary(id: id, state: state, catalog: catalog, intents: intents(id))
        }
    }

    func clear(_ id: ScreenID) -> [WindowKey] { libraries.removeValue(forKey: id)?.close() ?? [] }
}
