/**
 * [INPUT]: 依赖 NaturalLanguage 的 NLLanguageRecognizer，依赖 Foundation 的 Locale.Language
 * [OUTPUT]: 对外提供 LanguageRouter.detect 与 LanguageRouter.target
 * [POS]: Engines/AI 的语言路由。中文译到英文，其他语言译到简体中文。
 * [PROTOCOL]: 变更时更新此头部，然后检查 CLAUDE.md
 */

import Foundation
import NaturalLanguage

struct LanguageDetection: Equatable, Sendable {
    var language: Locale.Language?
    var isUncertain: Bool
}

enum LanguageRouter {
    static let chinese = Locale.Language(identifier: "zh-Hans")
    static let english = Locale.Language(identifier: "en")

    static func detect(_ text: String) -> LanguageDetection {
        let recognizer = NLLanguageRecognizer()
        recognizer.processString(text)
        let hypotheses = recognizer.languageHypotheses(withMaximum: 3)
        guard let best = hypotheses.max(by: { $0.value < $1.value }) else {
            return LanguageDetection(language: nil, isUncertain: true)
        }
        return LanguageDetection(
            language: Locale.Language(identifier: best.key.rawValue),
            isUncertain: best.value < 0.5
        )
    }

    static func target(for source: Locale.Language?) -> Locale.Language {
        guard let source else { return chinese }
        return isChinese(source) ? english : chinese
    }

    static func isChinese(_ language: Locale.Language) -> Bool {
        let identifier = language.minimalIdentifier.lowercased()
        return identifier == "zh" || identifier.hasPrefix("zh-")
    }

    static func code(for language: Locale.Language) -> String {
        if isChinese(language) { return "zh-Hans" }
        let identifier = language.minimalIdentifier.lowercased()
        if identifier == "en" || identifier.hasPrefix("en-") { return "en" }
        if identifier == "ja" || identifier.hasPrefix("ja-") { return "ja" }
        return language.minimalIdentifier
    }

    static func sameLanguage(_ source: Locale.Language?, _ target: Locale.Language) -> Bool {
        guard let source else { return false }
        if isChinese(source), isChinese(target) { return true }
        return source.minimalIdentifier == target.minimalIdentifier
    }

    static func language(from code: String) -> Locale.Language? {
        guard !code.isEmpty else { return nil }
        return Locale.Language(identifier: code)
    }
}
