/**
 * [INPUT]: 依赖 WidgetKit 的 ActivityConfiguration，依赖 PeekActivityAttributes
 * [OUTPUT]: 对外提供 PeekIslandBundle
 * [POS]: PeekIsland 的灵动岛渲染。第一行是翻译和目标语言，译文单独占下一行。
 * [PROTOCOL]: 变更时更新此头部，然后检查 CLAUDE.md
 */

import ActivityKit
import PeekActivity
import SwiftUI
import WidgetKit

struct PeekLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: PeekActivityAttributes.self) { context in
            VStack(alignment: .leading, spacing: 12) {
                header(context.state, targetName: context.state.targetName)
                Text(translation(context.state))
                    .font(.title2.weight(.semibold))
                    .foregroundStyle(.blue)
                    .lineLimit(3)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(16)
            .frame(maxWidth: .infinity, minHeight: 96, alignment: .topLeading)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    header(context.state, targetName: "")
                }
                DynamicIslandExpandedRegion(.trailing) {
                    Text(context.state.targetName)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.secondary)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    Text(translation(context.state))
                        .font(.title2.weight(.semibold))
                        .foregroundStyle(.blue)
                        .lineLimit(3)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, minHeight: 72, alignment: .topLeading)
                        .padding(.top, 6)
                }
            } compactLeading: {
                Image(systemName: "character.bubble.fill")
                    .foregroundStyle(.blue)
            } compactTrailing: {
                Text("翻译")
                    .font(.caption.weight(.semibold))
            } minimal: {
                Image(systemName: "character.bubble.fill")
                    .foregroundStyle(.blue)
            }
        }
        .contentMarginsDisabled()
    }

    private func header(_ state: PeekActivityAttributes.ContentState, targetName: String) -> some View {
        HStack(spacing: 6) {
            Image(systemName: "character.bubble.fill")
                .foregroundStyle(.blue)
            Text(state.status.isEmpty ? "翻译" : state.status)
                .font(.subheadline.weight(.semibold))
            if !targetName.isEmpty {
                Spacer(minLength: 8)
                Text(targetName)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.secondary)
            }
        }
    }

    private func translation(_ state: PeekActivityAttributes.ContentState) -> String {
        let detail = state.detail.trimmingCharacters(in: .whitespacesAndNewlines)
        return detail.isEmpty ? state.status : detail
    }
}

@main
struct PeekIslandBundle: WidgetBundle {
    var body: some Widget {
        PeekLiveActivity()
    }
}
