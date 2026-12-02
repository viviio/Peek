/**
 * [INPUT]: 依赖 Foundation 的 FileManager 与 App Group 容器
 * [OUTPUT]: 对外提供 AppGroup 容器、收件路径与待导入目录
 * [POS]: Shared 的路径约定。主 App 与分享层用同一组标识读写图片和识别结果。
 * [PROTOCOL]: 变更时更新此头部，然后检查 CLAUDE.md
 */

import Foundation

enum AppGroup {
    static let identifier = "group.app.peek.ah5zy98m4g"
    static let scheme = "peek"

    static func containerURL() -> URL? {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: identifier)
    }

    static func inboxDirectory() -> URL? {
        guard let containerURL = containerURL() else { return nil }
        let directory = containerURL.appendingPathComponent("Inbox", isDirectory: true)
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        return directory
    }

    static func inboxFileURL(id: UUID) -> URL? {
        inboxDirectory()?.appendingPathComponent("\(id.uuidString).img")
    }

    static func pendingDirectory() -> URL? {
        guard let containerURL = containerURL() else { return nil }
        let directory = containerURL.appendingPathComponent("Pending", isDirectory: true)
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        return directory
    }
}
