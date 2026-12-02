/**
 * [INPUT]: 依赖 App Intents 的 AppIntent 与 AppShortcutsProvider
 * [OUTPUT]: 对外提供 OpenPeekIntent 与 PeekShortcuts
 * [POS]: App 的快捷指令入口。展示译文在后台把灵动岛展开，不把 PEEK 带到前台。
 * [PROTOCOL]: 变更时更新此头部，然后检查 CLAUDE.md
 */

import AppIntents
import Foundation
import UniformTypeIdentifiers

struct UnderstandImageIntent: AppIntent {
    static let title: LocalizedStringResource = "理解这张图片"
    static let description = IntentDescription("截图之后直接打开 PEEK 的框选。")
    static let openAppWhenRun = true

    @Parameter(title: "图片", supportedContentTypes: [.image])
    var image: IntentFile

    func perform() async throws -> some IntentResult {
        let data = image.data.isEmpty && image.fileURL != nil
            ? try Data(contentsOf: image.fileURL!)
            : image.data
        guard !data.isEmpty else { throw PeekError.unreadableImage }
        try InboundImage.write(data)
        NotificationCenter.default.post(name: .peekInboundImage, object: nil)
        return .result()
    }
}

struct ShowPeekResultIntent: LiveActivityIntent {
    static let title: LocalizedStringResource = "展示译文"
    static let description = IntentDescription("把刚框选的译文展开在灵动岛上，不打开 PEEK。")
    static let openAppWhenRun = false

    @available(iOS 26.0, *)
    static var supportedModes: IntentModes { .background }

    func perform() async throws -> some IntentResult {
        for _ in 0..<8 {
            if let payload = IslandHandoff.consume() {
                await IslandCenter.publish(
                    status: "翻译",
                    detail: payload.text,
                    targetName: payload.targetName,
                    prominent: true
                )
                return .result()
            }
            try? await Task.sleep(for: .milliseconds(250))
        }
        return .result()
    }
}

struct OpenPeekIntent: AppIntent {
    static let title: LocalizedStringResource = "打开 PEEK"
    static let description = IntentDescription("打开 PEEK，理解屏幕上的内容。")
    static let openAppWhenRun = true

    func perform() async throws -> some IntentResult {
        .result()
    }
}

struct PeekShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: OpenPeekIntent(),
            phrases: [
                "用 \(.applicationName) 看一看",
                "打开 \(.applicationName)"
            ],
            shortTitle: "打开 PEEK",
            systemImageName: "viewfinder"
        )
    }
}
