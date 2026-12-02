/**
 * [INPUT]: 依赖 UIKit 的 UIImage
 * [OUTPUT]: 对外提供 ImportInbox.consume
 * [POS]: Engines/Capture 的分享收件。主 App 按链接编号取走 App Group 里的图片并删除原件。
 * [PROTOCOL]: 变更时更新此头部，然后检查 CLAUDE.md
 */

import Foundation
import UIKit

enum ImportInbox {
    static func consume(id: UUID) -> UIImage? {
        guard let url = AppGroup.inboxFileURL(id: id) else { return nil }
        guard let data = try? Data(contentsOf: url) else { return nil }
        defer { try? FileManager.default.removeItem(at: url) }
        return UIImage(data: data)
    }
}
