/**
 * [INPUT]: 依赖 SwiftUI 的 Color
 * [OUTPUT]: 对外提供 PeekColor 与语言名称
 * [POS]: Design 的视觉基线。选区蓝、系统标签色、中文语言名都从这里取。
 * [PROTOCOL]: 变更时更新此头部，然后检查 CLAUDE.md
 */

import SwiftUI

enum PeekColor {
    static let selection = Color.blue
}

enum LanguageLabel {
    static func name(for code: String) -> String {
        guard !code.isEmpty else { return "未识别" }
        return Locale(identifier: "zh-Hans").localizedString(forIdentifier: code) ?? code
    }

    static func shortName(for code: String) -> String {
        let identifier = code.lowercased()
        if identifier.hasPrefix("zh") { return "中文" }
        if identifier.hasPrefix("en") { return "英文" }
        if identifier.hasPrefix("ja") { return "日文" }
        return name(for: code)
    }
}
