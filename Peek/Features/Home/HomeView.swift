/**
 * [INPUT]: 依赖 PhotosUI、SwiftData 与 ImageIntake
 * [OUTPUT]: 对外提供 HomeView 与 CameraPicker
 * [POS]: Features/Home 的入口。相册、相机和剪贴板在这里汇入同一条记录。
 * [PROTOCOL]: 变更时更新此头部，然后检查 CLAUDE.md
 */

import PhotosUI
import SwiftData
import SwiftUI
import UIKit

struct HomeView: View {
    @Environment(\.modelContext) private var context
    @Environment(AppRouter.self) private var router
    @Query(sort: \PeekRecord.createdAt, order: .reverse) private var records: [PeekRecord]

    @State private var pickerItem: PhotosPickerItem?
    @State private var showCamera = false
    @State private var showSideButtonHelp = false
    @State private var sideButtonMessage: String?
    @State private var message: String?

    private var recent: [PeekRecord] {
        records.filter { !$0.isDraft }.prefix(5).map { $0 }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 28) {
                brand
                importers
                if let message {
                    Text(message)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                recentSection
            }
            .padding(24)
        }
        .background(Color(uiColor: .systemBackground))
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showCamera) {
            CameraPicker { image in
                showCamera = false
                open(image)
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .peekSideButtonSheetDismissed)) { _ in
            sideButtonMessage = "请重新添加一次。到「设置 → 操作按钮」选中「PEEK 侧键」。按下后框选盖在当前画面上。译文在放大的灵动岛里。"
            showSideButtonHelp = true
        }
        .onChange(of: pickerItem) { _, item in
            guard let item else { return }
            Task {
                await loadPicker(item)
            }
        }
    }

    private var brand: some View {
        VStack(spacing: 8) {
            Text("PEEK")
                .font(.system(size: 44, weight: .semibold))
                .tracking(6)
                .accessibilityAddTraits(.isHeader)
            Text("See anything. Understand everything.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Button("添加侧键指令") { addSideButtonShortcut() }
                .font(.footnote)
        }
        .alert("侧键指令", isPresented: $showSideButtonHelp) {
            Button("知道了", role: .cancel) {}
        } message: {
            Text(sideButtonMessage ?? "")
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 48)
    }

    private var importers: some View {
        HStack(spacing: 20) {
            PhotosPicker(selection: $pickerItem, matching: .images) {
                EntryLabel(title: "相册", systemImage: "photo")
            }
            Button {
                openCamera()
            } label: {
                EntryLabel(title: "相机", systemImage: "camera")
            }
            .accessibilityLabel("相机")
            Button {
                paste()
            } label: {
                EntryLabel(title: "剪贴板", systemImage: "doc.on.clipboard")
            }
            .accessibilityLabel("剪贴板")
        }
        .buttonStyle(.plain)
    }

    private var recentSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("最近")
                    .font(.headline)
                Spacer()
                if records.contains(where: { !$0.isDraft }) {
                    Button("全部") {
                        router.openLibrary()
                    }
                    .font(.subheadline)
                }
            }
            if recent.isEmpty {
                Text("识别过的内容会留在这里。")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else {
                ForEach(recent) { record in
                    RecordRow(record: record) {
                        router.open(record)
                    }
                }
            }
        }
    }

    private func addSideButtonShortcut() {
        guard SideButtonShortcut.presentAddSheet() else {
            sideButtonMessage = "没有打开添加菜单。请确认快捷指令已安装。"
            showSideButtonHelp = true
            return
        }
    }

    private func openCamera() {
        guard UIImagePickerController.isSourceTypeAvailable(.camera) else {
            message = "这台设备没有相机。"
            return
        }
        showCamera = true
    }

    private func paste() {
        let board = UIPasteboard.general
        guard board.hasImages, let image = board.image else {
            message = "剪贴板里没有图片。"
            return
        }
        open(image)
    }

    private func loadPicker(_ item: PhotosPickerItem) async {
        do {
            guard let data = try await item.loadTransferable(type: Data.self),
                  let image = UIImage(data: data) else {
                message = PeekError.unreadableImage.localizedDescription
                return
            }
            open(image)
        } catch {
            message = PeekError.unreadableImage.localizedDescription
        }
        pickerItem = nil
    }

    private func open(_ image: UIImage) {
        do {
            let record = try ImageIntake.makeRecord(from: image, in: context)
            message = nil
            router.open(record)
        } catch {
            message = error.localizedDescription
        }
    }
}

private struct EntryLabel: View {
    let title: String
    let systemImage: String

    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: systemImage)
                .font(.title3)
                .frame(width: 64, height: 64)
                .background(Circle().stroke(Color.primary.opacity(0.15), lineWidth: 1))
            Text(title)
                .font(.caption)
        }
        .frame(minWidth: 72, minHeight: 88)
        .foregroundStyle(.primary)
    }
}

private struct RecordRow: View {
    let record: PeekRecord
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                thumb
                VStack(alignment: .leading, spacing: 4) {
                    Text(preview)
                        .font(.subheadline)
                        .lineLimit(2)
                        .foregroundStyle(.primary)
                    Text(record.createdAt.formatted(date: .abbreviated, time: .shortened))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                if record.isFavorite {
                    Image(systemName: "star.fill")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .frame(minHeight: 44)
    }

    private var preview: String {
        let text = record.translatedText.isEmpty ? record.ocrText : record.translatedText
        return text.isEmpty ? "尚未识别" : text
    }

    @ViewBuilder
    private var thumb: some View {
        if let image = ImageFileStore.loadThumb(record.imageFilename) {
            Image(uiImage: image)
                .resizable()
                .scaledToFill()
                .frame(width: 48, height: 48)
                .clipShape(RoundedRectangle(cornerRadius: 8))
        } else {
            RoundedRectangle(cornerRadius: 8)
                .fill(Color.secondary.opacity(0.15))
                .frame(width: 48, height: 48)
        }
    }
}

struct CameraPicker: UIViewControllerRepresentable {
    var onImage: (UIImage) -> Void
    @Environment(\.dismiss) private var dismiss

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = .camera
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}

    func makeCoordinator() -> Coordinator {
        Coordinator(onImage: onImage, dismiss: dismiss)
    }

    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let onImage: (UIImage) -> Void
        let dismiss: DismissAction

        init(onImage: @escaping (UIImage) -> Void, dismiss: DismissAction) {
            self.onImage = onImage
            self.dismiss = dismiss
        }

        func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            if let image = info[.originalImage] as? UIImage {
                onImage(image)
            }
            dismiss()
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            dismiss()
        }
    }
}
