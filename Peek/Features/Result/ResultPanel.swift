/**
 * [INPUT]: 依赖 CaptureModel 的阶段与记录
 * [OUTPUT]: 对外提供 ResultPanel
 * [POS]: Features/Result 的翻译模板。原文、译文、复制、收藏和目标语言都在这一块里。
 * [PROTOCOL]: 变更时更新此头部，然后检查 CLAUDE.md
 */

import SwiftUI
import UIKit

struct ResultPanel: View {
    @Bindable var model: CaptureModel

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            header
            if let status = statusText {
                Text(status)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .accessibilityLabel(status)
            }
            if !model.record.ocrText.isEmpty {
                textBlock(title: "原文", text: model.record.ocrText)
            }
            if !model.record.translatedText.isEmpty {
                textBlock(title: "译文", text: model.record.translatedText)
            }
            if !model.record.uncertaintyNote.isEmpty {
                Text(model.record.uncertaintyNote)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            actions
            Text("文字识别和翻译在这台 iPhone 上完成。")
                .font(.footnote)
                .foregroundStyle(.tertiary)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.background)
    }

    private var header: some View {
        HStack {
            Text(LanguageLabel.name(for: model.record.sourceLanguageCode))
                .font(.subheadline.weight(.medium))
            Image(systemName: "arrow.right")
                .font(.caption)
                .foregroundStyle(.secondary)
            Menu {
                Button("简体中文") { model.setTarget(LanguageRouter.chinese) }
                Button("English") { model.setTarget(LanguageRouter.english) }
                Button("日本語") { model.setTarget(Locale.Language(identifier: "ja")) }
            } label: {
                Text(LanguageLabel.name(for: model.record.targetLanguageCode))
                    .font(.subheadline.weight(.medium))
            }
            .accessibilityLabel("目标语言")
            Spacer()
        }
    }

    private var statusText: String? {
        switch model.phase {
        case .recognizing:
            "正在识别文字"
        case .translating:
            "正在翻译"
        case .failed(let message):
            message
        case .idle, .ready:
            nil
        }
    }

    private var actions: some View {
        ViewThatFits(in: .horizontal) {
            actionRow
            VStack(alignment: .leading, spacing: 8) {
                actionRow
            }
        }
    }

    private var actionRow: some View {
        HStack(spacing: 8) {
            actionButton("复制译文", systemImage: "doc.on.doc") {
                UIPasteboard.general.string = model.record.translatedText
            }
            .disabled(model.record.translatedText.isEmpty)
            actionButton("复制原文", systemImage: "text.quote") {
                UIPasteboard.general.string = model.record.ocrText
            }
            .disabled(model.record.ocrText.isEmpty)
            if !shareText.isEmpty {
                ShareLink(item: shareText) {
                    Label("分享", systemImage: "square.and.arrow.up")
                        .font(.subheadline)
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
            }
            actionButton(model.record.isFavorite ? "已收藏" : "收藏", systemImage: model.record.isFavorite ? "star.fill" : "star") {
                model.toggleFavorite()
            }
            if case .failed = model.phase {
                actionButton("重试", systemImage: "arrow.clockwise") {
                    model.retry()
                }
            }
        }
    }

    private var shareText: String {
        if !model.record.translatedText.isEmpty { return model.record.translatedText }
        return model.record.ocrText
    }

    private func textBlock(title: String, text: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(text)
                .font(.body)
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func actionButton(_ title: String, systemImage: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: systemImage)
                .font(.subheadline)
        }
        .buttonStyle(.bordered)
        .controlSize(.small)
    }
}
