// 更新源由本项目打包时写入 Info.plist。没有配置时，本地构建不访问网络检查更新。
import Foundation

public enum UpdateSource: String, Codable, CaseIterable, Sendable {
    case tencent
    case github

    public var title: String {
        switch self {
        case .tencent: "腾讯云"
        case .github: "GitHub"
        }
    }

    public var endpoint: UpdateEndpoint? {
        let key = self == .tencent ? "RustDeskSnugDownloadBase" : "RustDeskSnugGitHubReleaseBase"
        return endpoint(configuredBase: Bundle.main.object(forInfoDictionaryKey: key) as? String)
    }

    public func endpoint(configuredBase: String?) -> UpdateEndpoint? {
        guard let configuredBase, let components = URLComponents(string: configuredBase),
              components.scheme == "https", let host = components.host?.lowercased(),
              !host.isEmpty, components.user == nil, components.password == nil,
              components.query == nil, components.fragment == nil,
              let base = components.url else { return nil }
        let path = base.pathComponents.dropFirst().map { $0.lowercased() }
        switch self {
        case .tencent:
            guard path.last == "rustdesk-snug" else { return nil }
        case .github:
            guard host == "github.com", components.port == nil, path.count == 3, path.last == "releases",
                  !path.starts(with: ["zephyr4123", "snug"]) else { return nil }
        }
        return UpdateEndpoint(source: self, base: base)
    }

    public static var configured: [Self] { allCases.filter { $0.endpoint != nil } }

    public var availableEndpoint: UpdateEndpoint? { endpoint ?? Self.configured.first?.endpoint }
}

public struct UpdateEndpoint: Sendable {
    public let source: UpdateSource
    fileprivate let base: URL

    public var feedURL: URL {
        switch source {
        case .tencent: base.appendingPathComponent("latest/update.json")
        case .github: base.appendingPathComponent("latest/download/update.json")
        }
    }

    public func url(of file: String, in version: Version) -> URL {
        switch source {
        case .tencent: base.appendingPathComponent("v\(version)").appendingPathComponent(file)
        case .github: base.appendingPathComponent("download/v\(version)").appendingPathComponent(file)
        }
    }

    public var downloadPage: URL {
        switch source {
        case .tencent: base.appendingPathComponent("latest/rustdesk-snug.dmg")
        case .github: base.appendingPathComponent("latest")
        }
    }
}
