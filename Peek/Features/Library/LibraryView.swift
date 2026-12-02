/**
 * [INPUT]: 依赖 SwiftData 的 PeekRecord 与 ImageFileStore
 * [OUTPUT]: 对外提供 LibraryView
 * [POS]: Features/Library 的历史库。按原文和译文做字面搜索，支持收藏与删除。
 * [PROTOCOL]: 变更时更新此头部，然后检查 CLAUDE.md
 */

import SwiftData
import SwiftUI

struct LibraryView: View {
    @Environment(\.modelContext) private var context
    @Environment(AppRouter.self) private var router
    @Query(sort: \PeekRecord.createdAt, order: .reverse) private var records: [PeekRecord]
    @State private var query = ""

    private var visible: [PeekRecord] {
        records.filter { record in
            guard !record.isDraft else { return false }
            guard !query.isEmpty else { return true }
            return record.ocrText.localizedStandardContains(query)
                || record.translatedText.localizedStandardContains(query)
        }
    }

    var body: some View {
        Group {
            if visible.isEmpty {
                ContentUnavailableView(
                    query.isEmpty ? "还没有记录" : "没有匹配的记录",
                    systemImage: "clock",
                    description: Text(query.isEmpty ? "识别过的内容会留在这里。" : "换一个词再找。")
                )
            } else {
                List {
                    ForEach(visible) { record in
                        Button {
                            router.open(record)
                        } label: {
                            LibraryRow(record: record)
                        }
                        .swipeActions {
                            Button(role: .destructive) {
                                delete(record)
                            } label: {
                                Text("删除")
                            }
                            Button {
                                record.isFavorite.toggle()
                                try? context.save()
                            } label: {
                                Text(record.isFavorite ? "取消收藏" : "收藏")
                            }
                            .tint(.blue)
                        }
                    }
                }
                .listStyle(.plain)
            }
        }
        .navigationTitle("记录")
        .navigationBarTitleDisplayMode(.inline)
        .searchable(text: $query, prompt: "搜索原文或译文")
    }

    private func delete(_ record: PeekRecord) {
        ImageFileStore.delete(record.imageFilename)
        context.delete(record)
        try? context.save()
    }
}

private struct LibraryRow: View {
    let record: PeekRecord

    var body: some View {
        HStack(spacing: 12) {
            if let image = ImageFileStore.loadThumb(record.imageFilename) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 44, height: 44)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
            }
            VStack(alignment: .leading, spacing: 4) {
                Text(record.translatedText.isEmpty ? record.ocrText : record.translatedText)
                    .font(.body)
                    .lineLimit(2)
                    .foregroundStyle(.primary)
                Text(record.createdAt.formatted(date: .abbreviated, time: .shortened))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            if record.isFavorite {
                Image(systemName: "star.fill")
                    .foregroundStyle(.secondary)
            }
        }
        .frame(minHeight: 44)
    }
}
