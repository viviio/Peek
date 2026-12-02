/**
 * [INPUT]: 依赖 ActivityKit 的 Live Activity，依赖 PeekActivityAttributes
 * [OUTPUT]: 对外提供 IslandCenter.publish
 * [POS]: Engines/Action 的灵动岛写入。译文用提示配置把岛展开，同一句不重复展开。
 * [PROTOCOL]: 变更时更新此头部，然后检查 CLAUDE.md
 */

import ActivityKit
import Foundation
import PeekActivity

@MainActor
enum IslandCenter {
    @discardableResult
    static func publish(status: String, detail: String, targetName: String = "", prominent: Bool = false) async -> Bool {
        let state = PeekActivityAttributes.ContentState(status: status, detail: detail, targetName: targetName)
        let content = ActivityContent(state: state, staleDate: nil)
        if let activity = Activity<PeekActivityAttributes>.activities.first {
            let current = activity.content.state
            if prominent, current.detail == detail, current.targetName == targetName {
                return true
            }
            if prominent {
                await activity.update(content, alertConfiguration: alert(status: status, detail: detail))
            } else {
                await activity.update(content)
            }
            return true
        }
        do {
            if prominent {
                _ = try Activity.request(
                    attributes: PeekActivityAttributes(title: "PEEK"),
                    content: content,
                    pushType: nil,
                    style: .standard,
                    alertConfiguration: alert(status: status, detail: detail),
                    start: Date()
                )
            } else {
                _ = try Activity.request(
                    attributes: PeekActivityAttributes(title: "PEEK"),
                    content: content,
                    pushType: nil
                )
            }
            return true
        } catch {
            return false
        }
    }

    private static func alert(status: String, detail: String) -> AlertConfiguration {
        let body = detail.trimmingCharacters(in: .whitespacesAndNewlines)
        return AlertConfiguration(
            title: "翻译",
            body: LocalizedStringResource(stringLiteral: body.isEmpty ? status : body),
            sound: .default
        )
    }
}
