// 按配置和连接状态算出需要的屏幕、分辨率与模式。设为主屏的屏在会话前就建立。
import Foundation

public enum ScreenPlan {
    /// 此刻要的屏，按屏幕列表的顺序。remote：在不在远程（含断开后等重连的那段）；discovery：这次远程的远控什么时候认得新建的屏
    /// （不在远程时随便给，只在启动时认的才有区别，见 RemoteIdentity.screenDiscovery）。
    /// trusted：没有辅助功能权限放不了窗口、翻译不了手势，一块都不建；preview：不等远程，建出所有开着的屏（--preview-screens）
    public static func wishes(config: AppConfig, remote: Bool, discovery: ScreenDiscovery = .anytime, trusted: Bool, preview: Bool = false) -> [ScreenWish] {
        guard trusted else { return [] }
        let held = Set(withheld(config: config, remote: remote, discovery: discovery, preview: preview))
        // 预览时屏不是因为「提前准备」才在的：远程结束不收拾（开发者正看着），和不开提前准备的预览一样
        let prepared = config.keepScreensReady && !preview
        return shown(config).filter { (remote || preview || config.keepScreensReady || $0.id == config.mainScreen) && !held.contains($0.id) }.map { screen in
            var wish = ScreenWish(id: screen.id, spec: spec(of: screen), fit: fit(of: screen), behavior: behavior(of: screen),
                                  zoomGroup: screen.device.kind.zoomGroup, main: config.mainScreen == screen.id, prepared: prepared)
            wish.staysOnDismiss = wish.resident && discovery == .atLaunch
            return wish
        }
    }

    /// 这次远程因为远控只在启动时认屏、又没提前准备而不建的屏（设为主屏的那块照常常驻，不算）：
    /// 状态里据此提示打开「提前准备虚拟屏」再重启远控，日志也记一句。参数同 wishes
    public static func withheld(config: AppConfig, remote: Bool, discovery: ScreenDiscovery, preview: Bool = false) -> [ScreenID] {
        guard remote, discovery == .atLaunch, !preview, !config.keepScreensReady else { return [] }
        return shown(config).map(\.id).filter { $0 != config.mainScreen }
    }

    private static func shown(_ config: AppConfig) -> ArraySlice<ScreenConfig> {
        config.screens.filter(\.enabled).prefix(ScreenConfig.limit)
    }

    /// 配置里的一项 → 屏的身份：竖横各一个产品号，像素上限和方向一致（V4、V5）
    public static func spec(of screen: ScreenConfig) -> ScreenSpec {
        let portrait = screen.orientation == .portrait
        return ScreenSpec(name: screen.name, productID: portrait ? ScreenSpec.portraitProductID : ScreenSpec.landscapeProductID,
                          serials: screen.serials, maxPixels: portrait ? ScreenFit.portraitPixels : ScreenFit.landscapePixels)
    }

    /// 配置里的一项 → 比例和档位（带上选的分辨率）
    public static func fit(of screen: ScreenConfig) -> ScreenFit { fit(screen.device, screen.orientation, width: screen.baseWidth) }

    /// 这台设备、这个方向的比例和档位（换型号时先算出来记日志）；width 是选的分辨率，nil 用默认
    public static func fit(_ device: DeviceChoice, _ orientation: Orientation, width: Int? = nil) -> ScreenFit {
        ScreenFit(device: device.screen, kind: device.kind, orientation: orientation, width: width)
    }

    /// 这块屏的模式：拨过开关按开关，没拨过按类别
    public static func behavior(of screen: ScreenConfig) -> ScreenBehavior {
        screen.behavior ?? defaultBehavior(for: screen.device.kind)
    }

    /// 没拨过开关时这一类用哪种：触屏设备触摸，电脑桌面（见 DeviceKind.isTouch）
    public static func defaultBehavior(for kind: DeviceKind) -> ScreenBehavior {
        kind.isTouch ? .touch : .desktop
    }
}
