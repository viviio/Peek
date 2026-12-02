/**
 * [INPUT]: 依赖 Foundation 的 Locale.Language
 * [OUTPUT]: 对外提供 UnderstandingTask、UnderstandingRequest、UnderstandingResult、CapturePhase、PeekError
 * [POS]: Engines/AI 的请求契约。Phase 1 只有翻译。后续模型实现同一请求，不改画布。
 * [PROTOCOL]: 变更时更新此头部，然后检查 CLAUDE.md
 */

import Foundation

enum UnderstandingTask: String, Sendable {
    case translate
}

struct UnderstandingRequest: Sendable, Equatable {
    var text: String
    var sourceLanguage: Locale.Language?
    var targetLanguage: Locale.Language
    var task: UnderstandingTask
}

struct UnderstandingResult: Sendable, Equatable {
    var sourceText: String
    var translatedText: String
    var sourceLanguage: String
    var targetLanguage: String
}

enum CapturePhase: Equatable {
    case idle
    case recognizing
    case translating
    case ready
    case failed(String)
}

enum PeekError: LocalizedError, Equatable {
    case unreadableImage
    case noText
    case languagePackMissing
    case unsupportedLanguage
    case cancelled
    case importFailed

    var errorDescription: String? {
        switch self {
        case .unreadableImage:
            "这张图片无法读取。"
        case .noText:
            "没有识别到文字。"
        case .languagePackMissing:
            "翻译语言还没有下载。"
        case .unsupportedLanguage:
            "系统翻译不支持这个语言。"
        case .cancelled:
            "翻译已取消。"
        case .importFailed:
            "图片没有进入 PEEK。"
        }
    }
}
