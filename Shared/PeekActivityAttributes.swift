/**
 * [INPUT]: 依赖 ActivityKit 的 ActivityAttributes
 * [OUTPUT]: 对外提供 PeekActivityAttributes
 * [POS]: Shared 的灵动岛数据。主 App 与盖层写入状态，Widget 扩展只负责显示。状态包含一句译文和目标语言名。
 * [PROTOCOL]: 变更时更新此头部，然后检查 CLAUDE.md
 */

import ActivityKit
import Foundation

public struct PeekActivityAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable, Sendable {
        public var status: String
        public var detail: String
        public var targetName: String

        public init(status: String, detail: String, targetName: String = "") {
            self.status = status
            self.detail = detail
            self.targetName = targetName
        }
    }

    public var title: String

    public init(title: String) {
        self.title = title
    }
}
