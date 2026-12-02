/**
 * [INPUT]: 依赖 LanguageRouter 的语言路由
 * [OUTPUT]: 中文到英文、其他语言到简体中文的测试
 * [POS]: PeekTests 对默认目标语言的验收。
 * [PROTOCOL]: 变更时更新此头部，然后检查 CLAUDE.md
 */

import XCTest
@testable import Peek

final class LanguageRouterTests: XCTestCase {
    func testChineseRoutesToEnglish() {
        let source = Locale.Language(identifier: "zh-Hans")
        XCTAssertEqual(LanguageRouter.code(for: LanguageRouter.target(for: source)), "en")
    }

    func testEnglishRoutesToChinese() {
        let source = Locale.Language(identifier: "en")
        XCTAssertEqual(LanguageRouter.code(for: LanguageRouter.target(for: source)), "zh-Hans")
    }

    func testJapaneseRoutesToChinese() {
        let source = Locale.Language(identifier: "ja")
        XCTAssertEqual(LanguageRouter.code(for: LanguageRouter.target(for: source)), "zh-Hans")
    }

    func testUnknownRoutesToChinese() {
        XCTAssertEqual(LanguageRouter.code(for: LanguageRouter.target(for: nil)), "zh-Hans")
    }

    func testChineseVariantsAreSameLanguage() {
        let hans = Locale.Language(identifier: "zh-Hans")
        let hant = Locale.Language(identifier: "zh-Hant")
        XCTAssertTrue(LanguageRouter.sameLanguage(hans, hant))
        XCTAssertFalse(LanguageRouter.sameLanguage(hans, LanguageRouter.english))
    }

    func testDetectsEnglishSentence() {
        let detection = LanguageRouter.detect("The quick brown fox jumps over the lazy dog.")
        XCTAssertEqual(detection.language?.minimalIdentifier, "en")
        XCTAssertFalse(detection.isUncertain)
    }
}
