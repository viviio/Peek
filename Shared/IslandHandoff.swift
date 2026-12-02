/**
 * [INPUT]: 依赖 AppGroup 的容器目录
 * [OUTPUT]: 对外提供 IslandHandoff
 * [POS]: Shared 的灵动岛交接。盖层启动失败时写下译文，主 App 的后台意图再读走。
 * [PROTOCOL]: 变更时更新此头部，然后检查 CLAUDE.md
 */

import Foundation

struct IslandPayload: Codable, Sendable {
    var text: String
    var targetName: String
}

enum IslandHandoff {
    static func clear() {
        guard let url = fileURL() else { return }
        try? FileManager.default.removeItem(at: url)
    }

    static func write(text: String, targetName: String) {
        guard let url = fileURL() else { return }
        guard let data = try? JSONEncoder().encode(IslandPayload(text: text, targetName: targetName)) else { return }
        try? data.write(to: url, options: .atomic)
    }

    static func consume() -> IslandPayload? {
        guard let url = fileURL(),
              let data = try? Data(contentsOf: url),
              let payload = try? JSONDecoder().decode(IslandPayload.self, from: data) else {
            return nil
        }
        try? FileManager.default.removeItem(at: url)
        return payload
    }

    private static func fileURL() -> URL? {
        AppGroup.containerURL()?.appendingPathComponent("island.json")
    }
}
