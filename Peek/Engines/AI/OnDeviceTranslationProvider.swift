/**
 * [INPUT]: 依赖 Translation 的 TranslationSession 与 highFidelity 策略
 * [OUTPUT]: 对外提供 OnDeviceTranslationProvider
 * [POS]: Engines/AI 的本机翻译实现。会话由 SwiftUI translationTask 提供，语言包下载走系统界面。
 * [PROTOCOL]: 变更时更新此头部，然后检查 CLAUDE.md
 */

import Foundation
import Translation

extension TranslationSession: @retroactive @unchecked Sendable {}

@MainActor
protocol UnderstandingProvider {
    func understand(_ request: UnderstandingRequest, session: TranslationSession) async throws -> UnderstandingResult
}

@MainActor
struct OnDeviceTranslationProvider: UnderstandingProvider {
    func understand(_ request: UnderstandingRequest, session: TranslationSession) async throws -> UnderstandingResult {
        guard request.task == .translate else { throw PeekError.unsupportedLanguage }
        do {
            try await session.prepareTranslation()
            let response = try await session.translate(request.text)
            return UnderstandingResult(
                sourceText: request.text,
                translatedText: response.targetText,
                sourceLanguage: LanguageRouter.code(for: response.sourceLanguage),
                targetLanguage: LanguageRouter.code(for: response.targetLanguage)
            )
        } catch {
            throw Self.map(error)
        }
    }

    private static func map(_ error: Error) -> Error {
        if TranslationError.notInstalled ~= error { return PeekError.languagePackMissing }
        if TranslationError.unsupportedLanguagePairing ~= error { return PeekError.unsupportedLanguage }
        if TranslationError.unsupportedSourceLanguage ~= error { return PeekError.unsupportedLanguage }
        if TranslationError.unsupportedTargetLanguage ~= error { return PeekError.unsupportedLanguage }
        if TranslationError.nothingToTranslate ~= error { return PeekError.noText }
        if TranslationError.alreadyCancelled ~= error { return PeekError.cancelled }
        if error is CancellationError { return PeekError.cancelled }
        return error
    }
}
