import Foundation
import Testing
@testable import RustDeskSnugCore

@Suite("更新源 UpdateSource")
struct UpdateSourceTests {
    private let version = Version(major: 2, minor: 1, patch: 0)

    @Test("腾讯云更新地址和发布工具生成的文件名一致")
    func tencent() throws {
        let endpoint = try #require(UpdateSource.tencent.endpoint(configuredBase: "https://downloads.example.com/rustdesk-snug"))
        #expect(endpoint.feedURL.absoluteString == "https://downloads.example.com/rustdesk-snug/latest/update.json")
        #expect(endpoint.url(of: "rustdesk-snug-2.1.0.pack", in: version).absoluteString
            == "https://downloads.example.com/rustdesk-snug/v2.1.0/rustdesk-snug-2.1.0.pack")
        #expect(endpoint.downloadPage.absoluteString == "https://downloads.example.com/rustdesk-snug/latest/rustdesk-snug.dmg")
    }

    @Test("GitHub 更新与手动下载指向配置的发布仓库")
    func github() throws {
        let endpoint = try #require(UpdateSource.github.endpoint(configuredBase: "https://github.com/example/rustdesk-snug/releases"))
        #expect(endpoint.feedURL.absoluteString == "https://github.com/example/rustdesk-snug/releases/latest/download/update.json")
        #expect(endpoint.url(of: "rustdesk-snug-2.1.0.pack", in: version).absoluteString
            == "https://github.com/example/rustdesk-snug/releases/download/v2.1.0/rustdesk-snug-2.1.0.pack")
        #expect(endpoint.downloadPage.absoluteString == "https://github.com/example/rustdesk-snug/releases/latest")
    }

    @Test("本地构建和上游地址不会被当成本项目的更新源")
    func unavailable() {
        #expect(UpdateSource.tencent.endpoint(configuredBase: nil) == nil)
        #expect(UpdateSource.github.endpoint(configuredBase: nil) == nil)
        #expect(UpdateSource.tencent.endpoint(configuredBase: "https://dl.zephyrxiang.com/snug") == nil)
        #expect(UpdateSource.github.endpoint(configuredBase: "https://github.com/zephyr4123/snug/releases") == nil)
        #expect(UpdateSource.tencent.endpoint(configuredBase: "http://downloads.example.com/rustdesk-snug") == nil)
    }
}
