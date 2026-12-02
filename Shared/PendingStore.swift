/**
 * [INPUT]: 依赖 AppGroup 的待导入目录，依赖 UIKit 的 UIImage
 * [OUTPUT]: 对外提供 PendingRecognition 与 PendingStore
 * [POS]: Shared 的结果暂存。分享层写下识别结果，主 App 下次打开时收进历史。
 * [PROTOCOL]: 变更时更新此头部，然后检查 CLAUDE.md
 */

import Foundation
import UIKit

struct PendingRecognition: Codable, Sendable {
    var id: UUID
    var createdAt: Date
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
}

enum PendingStore {
    static func save(image: UIImage, recognition: PendingRecognition) throws {
        guard let directory = AppGroup.pendingDirectory() else { throw PeekError.importFailed }
        guard let data = image.jpegData(compressionQuality: 0.85) else { throw PeekError.unreadableImage }
        let base = directory.appendingPathComponent(recognition.id.uuidString)
        try data.write(to: base.appendingPathExtension("jpg"), options: .atomic)
        let encoded = try JSONEncoder().encode(recognition)
        try encoded.write(to: base.appendingPathExtension("json"), options: .atomic)
    }

    static func consumeAll() -> [(PendingRecognition, Data)] {
        guard let directory = AppGroup.pendingDirectory(),
              let names = try? FileManager.default.contentsOfDirectory(atPath: directory.path) else {
            return []
        }
        var items: [(PendingRecognition, Data)] = []
        for name in names where name.hasSuffix(".json") {
            let jsonURL = directory.appendingPathComponent(name)
            let imageURL = jsonURL.deletingPathExtension().appendingPathExtension("jpg")
            guard let json = try? Data(contentsOf: jsonURL),
                  let recognition = try? JSONDecoder().decode(PendingRecognition.self, from: json),
                  let imageData = try? Data(contentsOf: imageURL) else { continue }
            items.append((recognition, imageData))
            try? FileManager.default.removeItem(at: jsonURL)
            try? FileManager.default.removeItem(at: imageURL)
        }
        return items
    }
}
