/**
 * [INPUT]: 依赖 SwiftData 的 ModelContext，依赖 ImageFileStore 的本地图片
 * [OUTPUT]: 对外提供 PeekRecord
 * [POS]: Engines/Library 的历史记录。一条记录保存一次视觉理解的原图、选区、原文和译文。
 * [PROTOCOL]: 变更时更新此头部，然后检查 CLAUDE.md
 */

import Foundation
import SwiftData
import UIKit

@Model
final class PeekRecord {
    var id: UUID
    var createdAt: Date
    var imageFilename: String
    var originX: Double
    var originY: Double
    var width: Double
    var height: Double
    var ocrText: String
    var sourceLanguageCode: String
    var targetLanguageCode: String
    var translatedText: String
    var isFavorite: Bool
    var uncertaintyNote: String

    init(imageFilename: String) {
        self.id = UUID()
        self.createdAt = Date()
        self.imageFilename = imageFilename
        self.originX = 0
        self.originY = 0
        self.width = 0
        self.height = 0
        self.ocrText = ""
        self.sourceLanguageCode = ""
        self.targetLanguageCode = LanguageRouter.code(for: LanguageRouter.chinese)
        self.translatedText = ""
        self.isFavorite = false
        self.uncertaintyNote = ""
    }

    var selection: UnitRect {
        get { UnitRect(x: originX, y: originY, width: width, height: height) }
        set {
            originX = newValue.x
            originY = newValue.y
            width = newValue.width
            height = newValue.height
        }
    }

    var hasSelection: Bool { width > 0 && height > 0 }

    var isDraft: Bool { ocrText.isEmpty && translatedText.isEmpty }
}

enum ImageIntake {
    @MainActor
    static func makeRecord(from image: UIImage, in context: ModelContext) throws -> PeekRecord {
        let filename = try ImageFileStore.save(image)
        let record = PeekRecord(imageFilename: filename)
        context.insert(record)
        try context.save()
        return record
    }
}
