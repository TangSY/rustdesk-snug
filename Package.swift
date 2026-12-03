// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "rustdesk-snug",
    platforms: [.macOS(.v14)],
    products: [
        .executable(name: "rustdesk-snug", targets: ["RustDeskSnug"]),
        .executable(name: "rustdesk-snug-release", targets: ["RustDeskSnugRelease"]),
    ],
    dependencies: [
        // 权限引导：打开系统设置隐私页 + 拖拽授权悬浮面板（MIT，内置副本见 Vendor/PermissionFlow/VENDORED.md）
        .package(path: "Vendor/PermissionFlow"),
    ],
    targets: [
        // 纯逻辑：远控适配层的端口与会话判定、各家共用的推流日志解析与推流表、屏幕调度（ScreenPlan、ScreenSet、DeskSet、Desk）、手势翻译、持久化、日志、启动参数。
        // 只依赖 Foundation（含 os.Logger）和 CoreGraphics 的几何类型，不碰 AppKit、不调系统接口，全部可以用假的系统能力测试。
        // 不认识任何一家远控：RustDeskSnugCore、RustDeskSnugSystem 都不依赖 Remote* 目标
        .target(name: "RustDeskSnugCore"),
        // 私有 API（CGVirtualDisplay）头文件
        .target(name: "CGVirtualDisplayBridge"),
        // 系统层：建屏撤屏、切模式、设主屏、搬窗口、发按键、事件监听、截图、盯推流日志（log 子进程）。实现 RustDeskSnugCore 定义的系统能力
        .target(name: "RustDeskSnugSystem", dependencies: ["RustDeskSnugCore", "CGVirtualDisplayBridge"]),
        // RustDesk 会话与捕获判定在 Logic，本机 IPC 和日志读取在 System。
        .target(name: "RemoteRustDesk", dependencies: ["RustDeskSnugCore"], path: "Sources/Remotes/RustDesk/Logic"),
        .target(name: "RemoteRustDeskSystem", dependencies: ["RemoteRustDesk", "RustDeskSnugCore", "RustDeskSnugSystem"], path: "Sources/Remotes/RustDesk/System"),
        // 程序坞功能由 App 接线，核心与系统层无需依赖。
        .target(name: "Dock", dependencies: ["RustDeskSnugCore"], path: "Sources/Dock/Logic"),
        .target(name: "DockSystem", dependencies: ["Dock", "RustDeskSnugCore"], path: "Sources/Dock/System"),
        .executableTarget(
            name: "RustDeskSnug",
            dependencies: [
                "RustDeskSnugCore",
                "RustDeskSnugSystem",
                "RemoteRustDeskSystem",
                "DockSystem",
                .product(name: "PermissionFlow", package: "PermissionFlow"),
            ]
        ),
        // 发版工具（只由 rustdesk-snug release 调）：打更新包、写 update.json。和 App 共用 RustDeskSnugCore 里的包格式
        .executableTarget(name: "RustDeskSnugRelease", dependencies: ["RustDeskSnugCore"]),
        .testTarget(name: "RustDeskSnugCoreTests", dependencies: ["RustDeskSnugCore"]),
        .testTarget(name: "RemoteRustDeskTests", dependencies: ["RemoteRustDesk", "RemoteRustDeskSystem", "RustDeskSnugCore"], path: "Tests/Remotes/RustDesk", resources: [.copy("Fixtures")]),
        .testTarget(name: "DockTests", dependencies: ["Dock", "RustDeskSnugCore"], path: "Tests/Dock"),
        .testTarget(name: "RemoteContractTests", dependencies: ["RustDeskSnugCore", "RemoteRustDesk"]),
    ]
)
