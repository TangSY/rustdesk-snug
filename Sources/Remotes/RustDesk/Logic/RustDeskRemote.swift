import RustDeskSnugCore

package enum RustDeskRemote {
    package static let bundleID = "com.carriez.rustdesk"
    package static let executable = "RustDesk"
    package static let inputMarker: Int64 = 100

    package static let identity = RemoteIdentity(logName: "RustDesk", displayName: "RustDesk", bundleIDs: [bundleID],
                                                injector: InjectedEventSource(executableName: executable, userData: inputMarker),
                                                normalizer: RustDeskPassThrough.self, requiresConfirmedDisplay: true)
}

// 标记能区分注入路径。触屏与鼠标尚无可信区分时，保留原始输入。
private struct RustDeskPassThrough: TouchNormalizer {
    static let consumes: Set<PointerEvent.Kind> = []

    func normalize(_ event: PointerEvent) -> Normalized { .ignored }
}
