/**
 * [INPUT]: 依赖 SwiftUI 的 NavigationPath，依赖 SwiftData 的 PersistentIdentifier
 * [OUTPUT]: 对外提供 AppRouter
 * [POS]: App 的导航。首页把一条记录推进画布，画布关闭时退回首页。
 * [PROTOCOL]: 变更时更新此头部，然后检查 CLAUDE.md
 */

import SwiftData
import SwiftUI

enum AppRoute: Hashable {
    case library
    case capture(PersistentIdentifier)
}

@MainActor
@Observable
final class AppRouter {
    var path = NavigationPath()

    func openLibrary() {
        path.append(AppRoute.library)
    }

    func open(_ record: PeekRecord) {
        path.append(AppRoute.capture(record.persistentModelID))
    }

    func close() {
        guard !path.isEmpty else { return }
        path.removeLast()
    }
}
