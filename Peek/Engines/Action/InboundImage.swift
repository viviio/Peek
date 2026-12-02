/**
 * [INPUT]: 依赖 AppGroup 的容器，依赖 UIKit 的 UIImage
 * [OUTPUT]: 对外提供 InboundImage.write 与 InboundImage.consume
 * [POS]: Engines/Action 的侧键入口。快捷指令把截图写到这里，主 App 回到前台后打开框选。
 * [PROTOCOL]: 变更时更新此头部，然后检查 CLAUDE.md
 */

import Foundation
import UIKit

extension Notification.Name {
    static let peekInboundImage = Notification.Name("peek.inbound.image")
}

enum InboundImage {
    private static var fileURL: URL? {
        AppGroup.containerURL()?.appendingPathComponent("inbound.jpg")
    }

    static func write(_ data: Data) throws {
        guard let fileURL else { throw PeekError.importFailed }
        try data.write(to: fileURL, options: .atomic)
    }

    static func consume() -> UIImage? {
        guard let fileURL,
              let data = try? Data(contentsOf: fileURL),
              let image = UIImage(data: data) else { return nil }
        try? FileManager.default.removeItem(at: fileURL)
        return image
    }
}
