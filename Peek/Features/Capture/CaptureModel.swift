/**
 * [INPUT]: 依赖 OCREngine、LanguageRouter、OnDeviceTranslationProvider 与 PeekRecord
 * [OUTPUT]: 对外提供 CaptureModel
 * [POS]: Features/Capture 的流程控制。选区结束之后，它按识别、判断语言、翻译的顺序推进同一条记录。
 * [PROTOCOL]: 变更时更新此头部，然后检查 CLAUDE.md
 */

import Foundation
import SwiftData
import Translation
import UIKit

@MainActor
@Observable
final class CaptureModel {
    let record: PeekRecord
    private let context: ModelContext
    private let provider: OnDeviceTranslationProvider

    var phase: CapturePhase = .idle
    var image: UIImage?
    var translationConfiguration: TranslationSession.Configuration?
    private var translationRequested = false
    private var work: Task<Void, Never>?
    private var activeSession: TranslationSession?
    private var didDiscard = false

    init(record: PeekRecord, context: ModelContext, provider: OnDeviceTranslationProvider = OnDeviceTranslationProvider()) {
        self.record = record
        self.context = context
        self.provider = provider
        self.image = ImageFileStore.load(record.imageFilename)
        if record.hasSelection, !record.ocrText.isEmpty {
            phase = .ready
        }
    }

    var showResult: Bool {
        switch phase {
        case .idle:
            return false
        case .recognizing, .translating, .ready, .failed:
            return record.hasSelection
        }
    }

    func selectionEnded(_ rect: UnitRect) {
        let clamped = rect.clamped()
        guard !clamped.isEmpty else { return }
        record.selection = clamped
        recognizeAndTranslate()
    }

    func recognizeFullImage() {
        record.selection = .full
        recognizeAndTranslate()
    }

    func resetSelection() {
        work?.cancel()
        activeSession?.cancel()
        record.selection = .empty
        record.ocrText = ""
        record.translatedText = ""
        record.uncertaintyNote = ""
        record.sourceLanguageCode = ""
        phase = .idle
        translationRequested = false
        translationConfiguration = nil
    }

    func setTarget(_ language: Locale.Language) {
        record.targetLanguageCode = LanguageRouter.code(for: language)
        guard !record.ocrText.isEmpty else { return }
        let source = LanguageRouter.language(from: record.sourceLanguageCode)
        if LanguageRouter.sameLanguage(source, language) {
            record.translatedText = record.ocrText
            record.uncertaintyNote = "原文已经是目标语言。"
            phase = .ready
            translationRequested = false
            save()
            return
        }
        requestTranslation()
    }

    func retry() {
        if record.ocrText.isEmpty {
            recognizeAndTranslate()
        } else {
            requestTranslation()
        }
    }

    func toggleFavorite() {
        record.isFavorite.toggle()
        save()
    }

    func discardDraftIfNeeded() {
        guard !didDiscard, record.isDraft else { return }
        didDiscard = true
        ImageFileStore.delete(record.imageFilename)
        context.delete(record)
        save()
    }

    func translate(using session: TranslationSession) async {
        guard translationRequested else { return }
        translationRequested = false
        let text = record.ocrText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        activeSession?.cancel()
        activeSession = session
        phase = .translating
        let source = LanguageRouter.language(from: record.sourceLanguageCode)
        let target = LanguageRouter.language(from: record.targetLanguageCode) ?? LanguageRouter.chinese
        let request = UnderstandingRequest(
            text: text,
            sourceLanguage: source,
            targetLanguage: target,
            task: .translate
        )
        do {
            let result = try await provider.understand(request, session: session)
            guard activeSession === session else { return }
            record.translatedText = result.translatedText
            if !result.sourceLanguage.isEmpty {
                record.sourceLanguageCode = result.sourceLanguage
            }
            record.targetLanguageCode = result.targetLanguage
            phase = .ready
            Task {
                await IslandCenter.publish(
                    status: "翻译",
                    detail: result.translatedText,
                    targetName: LanguageLabel.shortName(for: result.targetLanguage),
                    prominent: true
                )
            }
            save()
        } catch let error as PeekError where error == .cancelled {
            return
        } catch {
            guard activeSession === session else { return }
            phase = .failed(error.localizedDescription)
            Task { await IslandCenter.publish(status: "翻译没有完成", detail: error.localizedDescription) }
            save()
        }
    }

    private func recognizeAndTranslate() {
        work?.cancel()
        activeSession?.cancel()
        translationRequested = false
        work = Task { @MainActor in
            await self.recognize()
        }
    }

    private func recognize() async {
        guard let image else {
            phase = .failed(PeekError.unreadableImage.localizedDescription)
            return
        }
        phase = .recognizing
        record.translatedText = ""
        record.uncertaintyNote = ""
        Task { await IslandCenter.publish(status: "正在识别文字", detail: "") }
        do {
            let cropped = try croppedImage(from: image)
            let text = try await OCREngine.recognize(cropped)
            guard !Task.isCancelled else { return }
            let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
            record.ocrText = trimmed
            guard !trimmed.isEmpty else {
                phase = .failed(PeekError.noText.localizedDescription)
                Task { await IslandCenter.publish(status: "没有识别到文字", detail: "") }
                save()
                return
            }
            let detection = LanguageRouter.detect(trimmed)
            record.sourceLanguageCode = detection.language.map(LanguageRouter.code(for:)) ?? ""
            record.uncertaintyNote = detection.isUncertain ? "语言判断不确定。" : ""
            let target = LanguageRouter.target(for: detection.language)
            record.targetLanguageCode = LanguageRouter.code(for: target)
            if LanguageRouter.sameLanguage(detection.language, target) {
                record.translatedText = trimmed
                record.uncertaintyNote = "原文已经是目标语言。"
                phase = .ready
                Task {
                    await IslandCenter.publish(
                        status: "翻译",
                        detail: trimmed,
                        targetName: LanguageLabel.shortName(for: record.targetLanguageCode),
                        prominent: true
                    )
                }
                save()
                return
            }
            save()
            requestTranslation()
        } catch {
            guard !Task.isCancelled else { return }
            phase = .failed(error.localizedDescription)
        }
    }

    private func requestTranslation() {
        let source = LanguageRouter.language(from: record.sourceLanguageCode)
        let target = LanguageRouter.language(from: record.targetLanguageCode) ?? LanguageRouter.chinese
        var configuration = TranslationSession.Configuration(
            source: source,
            target: target,
            preferredStrategy: .highFidelity
        )
        configuration.invalidate()
        translationRequested = true
        phase = .translating
        translationConfiguration = configuration
        Task { await IslandCenter.publish(status: "正在翻译", detail: "") }
    }

    private func croppedImage(from image: UIImage) throws -> CGImage {
        guard let base = image.cgImage else { throw PeekError.unreadableImage }
        let selection = record.selection
        guard !selection.isFull, !selection.isEmpty else { return base }
        guard let pixels = selection.pixelRect(pixelWidth: base.width, pixelHeight: base.height),
              let cropped = base.cropping(to: pixels) else {
            throw PeekError.unreadableImage
        }
        return cropped
    }

    private func save() {
        try? context.save()
    }
}
