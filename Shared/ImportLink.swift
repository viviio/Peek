/**
 * [INPUT]: 依赖 Foundation 的 URL 与 UUID
 * [OUTPUT]: 对外提供 ImportLink.make 与 ImportLink.id
 * [POS]: Shared 的启动链接。Share Extension 写入链接，主 App 从链接取回导入编号。
 * [PROTOCOL]: 变更时更新此头部，然后检查 CLAUDE.md
 */

import Foundation

enum ImportLink {
    static func make(id: UUID) -> URL {
        URL(string: "\(AppGroup.scheme)://import?id=\(id.uuidString)")!
    }

    static func id(from url: URL) -> UUID? {
        guard url.scheme == AppGroup.scheme, url.host == "import" else { return nil }
        guard let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems else { return nil }
        guard let value = items.first(where: { $0.name == "id" })?.value else { return nil }
        return UUID(uuidString: value)
    }
}
