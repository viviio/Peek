/**
 * [INPUT]: 依赖 ImageCanvas、OCREngine、LanguageRouter 与 OnDeviceTranslationProvider
 * [OUTPUT]: 对外提供 OverlayView 与 OverlayModel
 * [POS]: ShareExtension 的盖层。截图铺满当前画面，控件悬浮。译文交给灵动岛，不打开主 App。
 * [PROTOCOL]: 变更时更新此头部，然后检查 CLAUDE.md
 */

import SwiftUI
import Translation
import UIKit

struct OverlayView: View {
    @State private var model: OverlayModel
    var onFinish: (PendingRecognition?) -> Void

    init(image: UIImage, onFinish: @escaping (PendingRecognition?) -> Void) {
        _model = State(initialValue: OverlayModel(image: image))
        self.onFinish = onFinish
    }

    @State private var didFinish = false

    var body: some View {
        ZStack {
            ImageCanvas(
                image: model.image,
                imageToken: model.imageToken,
                selection: model.selection,
                fillsBounds: true,
                onSelectionEnded: { model.selectionEnded($0) }
            )
            .ignoresSafeArea()
            controls
        }
        .background(Color.black)
        .ignoresSafeArea()
        .translationTask(model.translationConfiguration) { session in
            await model.translate(using: session)
        }
        .onChange(of: model.phase) { _, phase in
            guard case .ready = phase else { return }
            finishIfNeeded()
        }
    }

    private var controls: some View {
        VStack(spacing: 16) {
            HStack {
                symbolButton("xmark") { onFinish(nil) }
                Spacer()
                symbolButton("arrow.counterclockwise") { model.resetSelection() }
                    .disabled(model.selection.isEmpty)
                    .opacity(model.selection.isEmpty ? 0.35 : 1)
            }
            Spacer()
            if let status = model.statusText {
                Text(status)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(.ultraThinMaterial, in: Capsule())
            } else if model.selection.isEmpty {
                Text("拖动以选择区域")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(.ultraThinMaterial, in: Capsule())
            }
            HStack(spacing: 12) {
                Button("整张图片") { model.recognizeFullImage() }
                    .buttonStyle(.borderedProminent)
                    .disabled(model.phase == .recognizing || model.phase == .translating)
                if case .failed = model.phase {
                    Button("重试") { model.retry() }
                        .buttonStyle(.bordered)
                        .tint(.white)
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 12)
        .safeAreaPadding(.top)
        .safeAreaPadding(.bottom)
    }

    private func symbolButton(_ systemName: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.body.weight(.semibold))
                .foregroundStyle(.white)
                .frame(width: 44, height: 44)
                .background(.ultraThinMaterial, in: Circle())
        }
    }

    private func finishIfNeeded() {
        guard !didFinish, model.snapshot() != nil else { return }
        didFinish = true
        onFinish(model.snapshot())
    }
}

@MainActor
@Observable
final class OverlayModel {
    let image: UIImage
    let imageToken = UUID().uuidString
    private let provider = OnDeviceTranslationProvider()

    var selection: UnitRect = .empty
    var phase: CapturePhase = .idle
    var ocrText = ""
    var translatedText = ""
    var sourceLanguageCode = ""
    var targetLanguageCode = LanguageRouter.code(for: LanguageRouter.chinese)
    var uncertaintyNote = ""
    var translationConfiguration: TranslationSession.Configuration?
    private var translationRequested = false
    private var work: Task<Void, Never>?
    private var activeSession: TranslationSession?

    init(image: UIImage) {
        self.image = image
    }

    var statusText: String? {
        switch phase {
        case .recognizing: "正在识别文字"
        case .translating: "正在翻译"
        case .failed(let message): message
        case .idle, .ready: nil
        }
    }

    func selectionEnded(_ rect: UnitRect) {
        let clamped = rect.clamped()
        guard !clamped.isEmpty else { return }
        selection = clamped
        recognizeAndTranslate()
    }

    func recognizeFullImage() {
        selection = .full
        recognizeAndTranslate()
    }

    func resetSelection() {
        work?.cancel()
        activeSession?.cancel()
        selection = .empty
        ocrText = ""
        translatedText = ""
        uncertaintyNote = ""
        sourceLanguageCode = ""
        phase = .idle
        translationRequested = false
        translationConfiguration = nil
    }

    func retry() {
        if ocrText.isEmpty {
            recognizeAndTranslate()
        } else {
            requestTranslation()
        }
    }

    func snapshot() -> PendingRecognition? {
        let text = ocrText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return nil }
        return PendingRecognition(
            id: UUID(),
            createdAt: Date(),
            originX: selection.x,
            originY: selection.y,
            width: selection.width,
            height: selection.height,
            ocrText: text,
            sourceLanguageCode: sourceLanguageCode,
            targetLanguageCode: targetLanguageCode,
            translatedText: translatedText,
            isFavorite: false,
            uncertaintyNote: uncertaintyNote
        )
    }

    func translate(using session: TranslationSession) async {
        guard translationRequested else { return }
        translationRequested = false
        let text = ocrText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        activeSession?.cancel()
        activeSession = session
        phase = .translating
        let request = UnderstandingRequest(
            text: text,
            sourceLanguage: LanguageRouter.language(from: sourceLanguageCode),
            targetLanguage: LanguageRouter.language(from: targetLanguageCode) ?? LanguageRouter.chinese,
            task: .translate
        )
        do {
            let result = try await provider.understand(request, session: session)
            guard activeSession === session else { return }
            translatedText = result.translatedText
            if !result.sourceLanguage.isEmpty { sourceLanguageCode = result.sourceLanguage }
            targetLanguageCode = result.targetLanguage
            phase = .ready
        } catch let error as PeekError where error == .cancelled {
            return
        } catch {
            guard activeSession === session else { return }
            phase = .failed(error.localizedDescription)
        }
    }

    private func recognizeAndTranslate() {
        work?.cancel()
        activeSession?.cancel()
        translationRequested = false
        work = Task { await self.recognize() }
    }

    private func recognize() async {
        phase = .recognizing
        translatedText = ""
        uncertaintyNote = ""
        do {
            let cropped = try croppedImage()
            let text = try await OCREngine.recognize(cropped)
            guard !Task.isCancelled else { return }
            let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
            ocrText = trimmed
            guard !trimmed.isEmpty else {
                phase = .failed(PeekError.noText.localizedDescription)
                return
            }
            let detection = LanguageRouter.detect(trimmed)
            sourceLanguageCode = detection.language.map(LanguageRouter.code(for:)) ?? ""
            uncertaintyNote = detection.isUncertain ? "语言判断不确定。" : ""
            let target = LanguageRouter.target(for: detection.language)
            targetLanguageCode = LanguageRouter.code(for: target)
            if LanguageRouter.sameLanguage(detection.language, target) {
                translatedText = trimmed
                uncertaintyNote = "原文已经是目标语言。"
                phase = .ready
                return
            }
            requestTranslation()
        } catch {
            guard !Task.isCancelled else { return }
            phase = .failed(error.localizedDescription)
        }
    }

    private func requestTranslation() {
        var configuration = TranslationSession.Configuration(
            source: LanguageRouter.language(from: sourceLanguageCode),
            target: LanguageRouter.language(from: targetLanguageCode) ?? LanguageRouter.chinese,
            preferredStrategy: .highFidelity
        )
        configuration.invalidate()
        translationRequested = true
        phase = .translating
        translationConfiguration = configuration
    }

    private func croppedImage() throws -> CGImage {
        guard let base = image.cgImage else { throw PeekError.unreadableImage }
        guard !selection.isFull, !selection.isEmpty else { return base }
        guard let pixels = selection.pixelRect(pixelWidth: base.width, pixelHeight: base.height),
              let cropped = base.cropping(to: pixels) else {
            throw PeekError.unreadableImage
        }
        return cropped
    }
}
