import Foundation

/// 原版客户端本机 IPC 的授权桌面连接数。仅编码这一条只读请求。
package enum RustDeskIPC {
    package static let request: [UInt8] = {
        let body = Array(#"{"t":"VideoConnCount","c":null}"#.utf8)
        return [UInt8(body.count << 2)] + body
    }()

    package static func payloadSize(header: [UInt8]) -> Int? {
        guard let first = header.first, header.count == Int(first & 3) + 1 else { return nil }
        let encoded = header.enumerated().reduce(0) { $0 | (Int($1.element) << ($1.offset * 8)) }
        let size = encoded >> 2
        return (1...128).contains(size) ? size : nil
    }

    private struct Reply: Decodable {
        let t: String
        let c: UInt
    }

    package static func count(in payload: Data) -> UInt? {
        guard let reply = try? JSONDecoder().decode(Reply.self, from: payload), reply.t == "VideoConnCount" else { return nil }
        return reply.c
    }
}
