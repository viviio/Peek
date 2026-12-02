/**
 * [INPUT]: 依赖 Vision 的 RecognizeTextRequest
 * [OUTPUT]: 对外提供 OCREngine.recognize
 * [POS]: Engines/OCR 的文字识别器。CaptureModel 把选区裁图交给它，它只返回文字。
 * [PROTOCOL]: 变更时更新此头部，然后检查 CLAUDE.md
 */

import CoreGraphics
import Foundation
import Vision

enum OCREngine {
    static func recognize(_ image: CGImage) async throws -> String {
        var request = RecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.automaticallyDetectsLanguage = true
        request.usesLanguageCorrection = true
        let observations = try await request.perform(on: image)
        let lines = observations
            .sorted(by: readingOrder)
            .map(\.transcript)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        return lines.joined(separator: "\n")
    }

    private static func readingOrder(_ lhs: RecognizedTextObservation, _ rhs: RecognizedTextObservation) -> Bool {
        if abs(lhs.topLeft.y - rhs.topLeft.y) > 0.02 {
            return lhs.topLeft.y > rhs.topLeft.y
        }
        return lhs.topLeft.x < rhs.topLeft.x
    }
}
