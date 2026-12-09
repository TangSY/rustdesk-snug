// 笔记本的盖子。合着盖时 macOS 的屏幕规则不一样：内建屏还亮着时撤掉一块外接屏而还剩别的，macOS 立刻关掉内建屏（#88，见 ScreenSet.releasable）。
// 读电源管理根节点（IOPMrootDomain）的 AppleClamshellState，和 `ioreg -r -k AppleClamshellState` 看到的是同一个值；没有盖子的 Mac 上没有这一项
import IOKit
import RustDeskSnugCore

enum Lid {
    static var closed: Bool? {
        let root = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching("IOPMrootDomain"))
        guard root != IO_OBJECT_NULL else {
            Log.warn("读不到电源管理根节点（IOPMrootDomain），暂缓撤屏")
            return nil
        }
        defer { IOObjectRelease(root) }
        let state = IORegistryEntryCreateCFProperty(root, "AppleClamshellState" as CFString, kCFAllocatorDefault, 0)?.takeRetainedValue()
        guard let state else { return false }
        return state as? Bool
    }
}
