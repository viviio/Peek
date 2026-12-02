/**
 * [INPUT]: 依赖应用包内已签名的 PEEKSideButton.shortcut
 * [OUTPUT]: 对外提供 SideButtonShortcut.presentAddSheet
 * [POS]: Engines/Action 的侧键指令安装。按钮把「截屏 → 理解这张图片」交给快捷指令添加。
 * [PROTOCOL]: 变更时更新此头部，然后检查 CLAUDE.md
 */

import UIKit

extension Notification.Name {
    static let peekSideButtonSheetDismissed = Notification.Name("peek.sidebutton.sheet")
}

private final class SideButtonShortcutDelegate: NSObject, UIDocumentInteractionControllerDelegate {
    func documentInteractionControllerDidDismissOpenInMenu(_ controller: UIDocumentInteractionController) {
        NotificationCenter.default.post(name: .peekSideButtonSheetDismissed, object: nil)
    }
}

@MainActor
enum SideButtonShortcut {
    private static var interaction: UIDocumentInteractionController?
    private static let delegate = SideButtonShortcutDelegate()

    static func presentAddSheet() -> Bool {
        guard let bundled = Bundle.main.url(forResource: "PEEKSideButton", withExtension: "shortcut") else {
            return false
        }
        let destination = FileManager.default.temporaryDirectory.appendingPathComponent("PEEKSideButton.shortcut")
        try? FileManager.default.removeItem(at: destination)
        do {
            try FileManager.default.copyItem(at: bundled, to: destination)
        } catch {
            return false
        }
        let controller = UIDocumentInteractionController(url: destination)
        controller.uti = "com.apple.shortcut"
        controller.name = "PEEK 侧键"
        controller.delegate = delegate
        interaction = controller
        guard let view = keyView else { return false }
        return controller.presentOpenInMenu(from: view.bounds, in: view, animated: true)
    }

    private static var keyView: UIView? {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        let windows = scenes.flatMap { $0.windows }
        let window = windows.first { $0.isKeyWindow } ?? windows.first
        return window?.rootViewController?.view
    }
}
