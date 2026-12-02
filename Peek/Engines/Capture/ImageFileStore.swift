/**
 * [INPUT]: 依赖 UIKit 的 UIImage，依赖 Foundation 的文件目录
 * [OUTPUT]: 对外提供 ImageFileStore 的保存、读取、缩略图与删除
 * [POS]: Engines/Capture 的图片仓库。SwiftData 只保存文件名，像素留在 Application Support。
 * [PROTOCOL]: 变更时更新此头部，然后检查 CLAUDE.md
 */

import Foundation
import UIKit

enum ImageFileStore {
    static let maxEdge: CGFloat = 2048
    static let thumbEdge: CGFloat = 240

    static func prepare(_ image: UIImage) -> UIImage {
        redraw(image, maxEdge: maxEdge)
    }

    static func save(_ image: UIImage) throws -> String {
        let prepared = prepare(image)
        guard let data = prepared.jpegData(compressionQuality: 0.85) else {
            throw PeekError.unreadableImage
        }
        let id = UUID().uuidString
        let filename = "\(id).jpg"
        try data.write(to: url(for: filename), options: .atomic)
        var resource = URLResourceValues()
        resource.isExcludedFromBackup = true
        var fileURL = url(for: filename)
        try? fileURL.setResourceValues(resource)
        if let thumb = redraw(prepared, maxEdge: thumbEdge).jpegData(compressionQuality: 0.8) {
            try? thumb.write(to: thumbURL(for: filename), options: .atomic)
        }
        return filename
    }

    static func load(_ filename: String) -> UIImage? {
        UIImage(contentsOfFile: url(for: filename).path)
    }

    static func loadThumb(_ filename: String) -> UIImage? {
        let thumb = thumbURL(for: filename)
        if let image = UIImage(contentsOfFile: thumb.path) { return image }
        return load(filename)
    }

    static func delete(_ filename: String) {
        try? FileManager.default.removeItem(at: url(for: filename))
        try? FileManager.default.removeItem(at: thumbURL(for: filename))
    }

    static func url(for filename: String) -> URL {
        directory().appendingPathComponent(filename)
    }

    static func thumbURL(for filename: String) -> URL {
        let name = filename.replacingOccurrences(of: ".jpg", with: ".thumb.jpg")
        return directory().appendingPathComponent(name)
    }

    private static func directory() -> URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        let directory = base.appendingPathComponent("Images", isDirectory: true)
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        return directory
    }

    private static func redraw(_ image: UIImage, maxEdge: CGFloat) -> UIImage {
        let size = image.size
        let longest = max(size.width, size.height)
        guard longest > 0 else { return image }
        let scale = min(1, maxEdge / longest)
        let target = CGSize(width: size.width * scale, height: size.height * scale)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        let renderer = UIGraphicsImageRenderer(size: target, format: format)
        return renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: target))
        }
    }
}
