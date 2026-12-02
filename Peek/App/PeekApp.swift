/**
 * [INPUT]: 依赖 SwiftData 的 PeekRecord，依赖 AppRouter 与 ImportInbox
 * [OUTPUT]: 对外提供 PeekApp 与 RootView
 * [POS]: App 的入口。它持有模型容器、导航，并把分享链接交给导入管道。
 * [PROTOCOL]: 变更时更新此头部，然后检查 CLAUDE.md
 */

import SwiftData
import SwiftUI

@main
struct PeekApp: App {
    @State private var router = AppRouter()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(router)
                .modelContainer(for: PeekRecord.self)
        }
    }
}

struct RootView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.scenePhase) private var scenePhase
    @Environment(AppRouter.self) private var router

    var body: some View {
        NavigationStack(path: path) {
            HomeView()
                .navigationDestination(for: AppRoute.self) { route in
                    switch route {
                    case .library:
                        LibraryView()
                    case .capture(let identifier):
                        CaptureDestination(identifier: identifier)
                    }
                }
        }
        .onOpenURL { url in
            openImport(url)
        }
        .task {
            PendingImporter.importAll(into: context)
            openInbound()
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { openInbound() }
        }
        .onReceive(NotificationCenter.default.publisher(for: .peekInboundImage)) { _ in
            openInbound()
        }
    }

    private func openInbound() {
        guard let image = InboundImage.consume(),
              let record = try? ImageIntake.makeRecord(from: image, in: context) else { return }
        router.open(record)
    }

    private var path: Binding<NavigationPath> {
        Binding(
            get: { router.path },
            set: { router.path = $0 }
        )
    }

    private func openImport(_ url: URL) {
        guard let id = ImportLink.id(from: url),
              let image = ImportInbox.consume(id: id),
              let record = try? ImageIntake.makeRecord(from: image, in: context) else { return }
        router.open(record)
    }
}
