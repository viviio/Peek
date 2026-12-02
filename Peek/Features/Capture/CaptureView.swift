/**
 * [INPUT]: 依赖 ImageCanvas、CaptureModel 与 ResultPanel
 * [OUTPUT]: 对外提供 CaptureView
 * [POS]: Features/Capture 的主界面。图片、选区和翻译结果留在同一页。
 * [PROTOCOL]: 变更时更新此头部，然后检查 CLAUDE.md
 */

import SwiftData
import SwiftUI
import Translation

struct CaptureView: View {
    @Bindable var model: CaptureModel
    @Environment(AppRouter.self) private var router

    var body: some View {
        VStack(spacing: 0) {
            canvas
            if model.showResult {
                ScrollView {
                    ResultPanel(model: model)
                }
                .frame(maxHeight: 360)
            } else {
                bottomBar
            }
        }
        .navigationBarBackButtonHidden(true)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("关闭") {
                    model.discardDraftIfNeeded()
                    router.close()
                }
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button("重选") {
                    model.resetSelection()
                }
                .disabled(!model.record.hasSelection)
            }
        }
        .translationTask(model.translationConfiguration) { session in
            await model.translate(using: session)
        }
    }

    @ViewBuilder
    private var canvas: some View {
        if let image = model.image {
            ImageCanvas(
                image: image,
                imageToken: model.record.imageFilename,
                selection: model.record.selection,
                onSelectionEnded: { rect in
                    model.selectionEnded(rect)
                }
            )
            .overlay(alignment: .bottom) {
                if !model.record.hasSelection, model.phase == .idle {
                    Text("拖动以选择区域")
                        .font(.subheadline)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(.thinMaterial, in: Capsule())
                        .padding(.bottom, 16)
                }
            }
            .accessibilityLabel("图片画布")
            .accessibilityHint(model.record.hasSelection ? "已选择区域" : "单指拖动以选择区域")
        } else {
            ContentUnavailableView("图片无法读取", systemImage: "photo", description: Text("这条记录里的图片已经不在本机。"))
        }
    }

    private var bottomBar: some View {
        Button {
            model.recognizeFullImage()
        } label: {
            Text("整张图片")
                .font(.body.weight(.medium))
                .frame(maxWidth: .infinity)
                .frame(minHeight: 44)
        }
        .buttonStyle(.borderedProminent)
        .padding(16)
        .disabled(model.image == nil || model.phase == .recognizing || model.phase == .translating)
    }
}

struct CaptureDestination: View {
    let identifier: PersistentIdentifier
    @Environment(\.modelContext) private var context

    var body: some View {
        if let record = context.model(for: identifier) as? PeekRecord {
            CaptureHost(record: record, context: context)
        } else {
            ContentUnavailableView("记录不存在", systemImage: "clock", description: Text("这条记录已经删除。"))
        }
    }
}

private struct CaptureHost: View {
    @State private var model: CaptureModel

    init(record: PeekRecord, context: ModelContext) {
        _model = State(initialValue: CaptureModel(record: record, context: context))
    }

    var body: some View {
        CaptureView(model: model)
    }
}
