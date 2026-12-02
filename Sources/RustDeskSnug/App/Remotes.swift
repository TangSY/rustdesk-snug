// RustDesk 会话、手势翻译、资源库排除名单和诊断命令的入口。
import Foundation
import RemoteRustDeskSystem
import RustDeskSnugCore

@MainActor
enum Remotes {
    @MainActor
    struct Entry {
        let adapter: any RemoteAdapter.Type
        /// --dump-remote：打印读到的原始信号，返回退出码
        let dump: @MainActor () -> Int32
        /// --check-remote：兼容自检，返回退出码
        let check: @MainActor (_ hours: Int) -> Int32

        var identity: RemoteIdentity { adapter.identity }
        /// 命令行里的名字：日志名的小写
        var name: String { identity.logName.lowercased() }
    }

    static let all: [Entry] = [
        Entry(adapter: RustDeskRemoteAdapter.self, dump: RustDeskDump.run, check: RustDeskCheckRun.run(hours:)),
    ]

    static var names: [String] { all.map(\.name) }

    static func dump(_ name: String) -> Int32 {
        entry(name)?.dump() ?? 2
    }

    static func check(_ name: String, hours: Int) -> Int32 {
        entry(name)?.check(hours) ?? 2
    }

    private static func entry(_ name: String) -> Entry? {
        if let entry = all.first(where: { $0.name == name.lowercased() }) { return entry }
        FileHandle.standardError.write(Data("没有登记叫「\(name)」的远控（可选：\(names.joined(separator: " / "))）\n".utf8))
        return nil
    }
}
