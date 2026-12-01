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
        // 远控适配器，每家两个目标：Logic 是纯逻辑（只依赖 RustDeskSnugCore，可以单独测），System 调系统、实现 RemoteAdapter。
        // 接一家新的远控照 UU 的样子加两个目标和一个测试目标，再在 RustDeskSnug/App/Remotes.swift 登记（见 docs/remotes/README.md）
        // UU远程：三路信号怎么认、怎么算在场，抓屏方式，兼容自检的判定
        .target(name: "RemoteUU", dependencies: ["RustDeskSnugCore"], path: "Sources/Remotes/UU/Logic"),
        // UU远程：读 UU 的界面（辅助功能）、看进程和覆盖窗口；--dump-remote、--check-remote 的实现
        .target(name: "RemoteUUSystem", dependencies: ["RemoteUU", "RustDeskSnugCore", "RustDeskSnugSystem"], path: "Sources/Remotes/UU/System"),
        // CrossDesk：电源断言判在场、手势整理（绝对鼠标的方言）、跟读日志推算各格推的屏、兼容自检的判定
        .target(name: "RemoteCrossDesk", dependencies: ["RustDeskSnugCore"], path: "Sources/Remotes/CrossDesk/Logic"),
        // CrossDesk：查电源断言、读日志文件、看进程；--dump-remote、--check-remote 的实现
        .target(name: "RemoteCrossDeskSystem", dependencies: ["RemoteCrossDesk", "RustDeskSnugCore", "RustDeskSnugSystem"], path: "Sources/Remotes/CrossDesk/System"),
        // 连连控：浮窗加推流两路判在场、推流日志里连上时列出的屏推算这次连接选不到哪几块、兼容自检的判定
        .target(name: "RemoteAskLink", dependencies: ["RustDeskSnugCore"], path: "Sources/Remotes/AskLink/Logic"),
        // 连连控：看进程和浮窗、盯推流日志（log 子进程）；--dump-remote、--check-remote 的实现
        .target(name: "RemoteAskLinkSystem", dependencies: ["RemoteAskLink", "RustDeskSnugCore", "RustDeskSnugSystem"], path: "Sources/Remotes/AskLink/System"),
        .target(name: "RemoteRustDesk", dependencies: ["RustDeskSnugCore"], path: "Sources/Remotes/RustDesk/Logic"),
        .target(name: "RemoteRustDeskSystem", dependencies: ["RemoteRustDesk", "RustDeskSnugCore", "RustDeskSnugSystem"], path: "Sources/Remotes/RustDesk/System"),
        .executableTarget(
            name: "RustDeskSnug",
            dependencies: [
                "RustDeskSnugCore",
                "RustDeskSnugSystem",
                "RemoteUUSystem",
                "RemoteCrossDeskSystem",
                "RemoteAskLinkSystem",
                "RemoteRustDeskSystem",
                .product(name: "PermissionFlow", package: "PermissionFlow"),
            ]
        ),
        // 发版工具（只由 rustdesk-snug release 调）：打更新包、写 update.json。和 App 共用 RustDeskSnugCore 里的包格式
        .executableTarget(name: "RustDeskSnugRelease", dependencies: ["RustDeskSnugCore"]),
        .testTarget(name: "RustDeskSnugCoreTests", dependencies: ["RustDeskSnugCore"]),
        .testTarget(name: "RemoteUUTests", dependencies: ["RemoteUU", "RustDeskSnugCore"], path: "Tests/Remotes/UU", resources: [.copy("Fixtures")]),
        .testTarget(name: "RemoteCrossDeskTests", dependencies: ["RemoteCrossDesk", "RustDeskSnugCore"], path: "Tests/Remotes/CrossDesk", resources: [.copy("Fixtures")]),
        .testTarget(name: "RemoteAskLinkTests", dependencies: ["RemoteAskLink", "RustDeskSnugCore"], path: "Tests/Remotes/AskLink", resources: [.copy("Fixtures")]),
        .testTarget(name: "RemoteRustDeskTests", dependencies: ["RemoteRustDesk", "RemoteRustDeskSystem", "RustDeskSnugCore"], path: "Tests/Remotes/RustDesk", resources: [.copy("Fixtures")]),
        // 契约测试：每家远控一个驱动，跑同一组断言（接入新远控时的验收清单）
        .testTarget(name: "RemoteContractTests", dependencies: ["RustDeskSnugCore", "RemoteUU", "RemoteCrossDesk", "RemoteAskLink", "RemoteRustDesk"]),
    ]
)
