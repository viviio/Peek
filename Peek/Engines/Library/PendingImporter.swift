/**
 * [INPUT]: 依赖 PendingStore 的暂存结果，依赖 ImageIntake 的记录创建
 * [OUTPUT]: 对外提供 PendingImporter.importAll
 * [POS]: Engines/Library 的收件。主 App 打开时把盖层里完成的识别收进历史，不主动跳转。
 * [PROTOCOL]: 变更时更新此头部，然后检查 CLAUDE.md
 */

import SwiftData
import UIKit

enum PendingImporter {
    @MainActor
    static func importAll(into context: ModelContext) {
        for (recognition, imageData) in PendingStore.consumeAll() {
            guard let image = UIImage(data: imageData),
                  let record = try? ImageIntake.makeRecord(from: image, in: context) else { continue }
            record.createdAt = recognition.createdAt
            record.originX = recognition.originX
            record.originY = recognition.originY
            record.width = recognition.width
            record.height = recognition.height
            record.ocrText = recognition.ocrText
            record.sourceLanguageCode = recognition.sourceLanguageCode
            record.targetLanguageCode = recognition.targetLanguageCode
            record.translatedText = recognition.translatedText
            record.isFavorite = recognition.isFavorite
            record.uncertaintyNote = recognition.uncertaintyNote
            try? context.save()
        }
    }
}
