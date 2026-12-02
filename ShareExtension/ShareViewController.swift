/**
 * [INPUT]: 依赖分享项里的图片。截图可能是文件、数据或 UIImage，三种都读。
 * [OUTPUT]: 对外提供 ShareViewController
 * [POS]: ShareExtension 的入口。截图直接进入框选，译文交给灵动岛。
 * [PROTOCOL]: 变更时更新此头部，然后检查 CLAUDE.md
 */

import SwiftUI
import UIKit
import UniformTypeIdentifiers

public final class ShareViewController: UIViewController {
    private var task: Task<Void, Never>?
    private var didBeginRequest = false

    public override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .clear
        view.isOpaque = false
        modalPresentationStyle = .fullScreen
        edgesForExtendedLayout = .all
        extendedLayoutIncludesOpaqueBars = true
        startIfReady()
    }

    public override func beginRequest(with context: NSExtensionContext) {
        super.beginRequest(with: context)
        didBeginRequest = true
        startIfReady()
    }

    public override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        coverScreen()
    }

    public override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        coverScreen()
    }

    private func coverScreen() {
        guard let sheet = sheetPresentationController
            ?? parent?.sheetPresentationController
            ?? navigationController?.sheetPresentationController else { return }
        let full = UISheetPresentationController.Detent.custom(identifier: .init("peek.full")) { context in
            context.maximumDetentValue
        }
        sheet.detents = [full]
        sheet.selectedDetentIdentifier = .init("peek.full")
        sheet.prefersGrabberVisible = false
        sheet.prefersEdgeAttachedInCompactHeight = true
        sheet.preferredCornerRadius = 0
    }

    private func startIfReady() {
        guard task == nil else { return }
        let hasItems = extensionContext?.inputItems.isEmpty == false
        guard hasItems || didBeginRequest else { return }
        task = Task { await presentOverlay() }
    }

    private func presentOverlay() async {
        do {
            let data = try await loadFirstImage()
            guard let image = UIImage(data: data) else { throw ShareImportError.empty }
            let prepared = Self.downscale(image)
            IslandHandoff.clear()
            let host = UIHostingController(rootView: OverlayView(image: prepared) { [weak self] recognition in
                Task { @MainActor in
                    if let recognition {
                        try? PendingStore.save(image: prepared, recognition: recognition)
                        let text = recognition.translatedText.isEmpty ? recognition.ocrText : recognition.translatedText
                        let targetName = LanguageLabel.shortName(for: recognition.targetLanguageCode)
                        let started = await IslandCenter.publish(
                            status: "翻译",
                            detail: text,
                            targetName: targetName,
                            prominent: true
                        )
                        if !started {
                            IslandHandoff.write(text: text, targetName: targetName)
                        }
                    }
                    self?.extensionContext?.completeRequest(returningItems: nil)
                }
            })
            host.safeAreaRegions = []
            host.view.backgroundColor = .clear
            host.view.isOpaque = false
            host.view.translatesAutoresizingMaskIntoConstraints = false
            addChild(host)
            view.addSubview(host.view)
            NSLayoutConstraint.activate([
                host.view.leadingAnchor.constraint(equalTo: view.leadingAnchor),
                host.view.trailingAnchor.constraint(equalTo: view.trailingAnchor),
                host.view.topAnchor.constraint(equalTo: view.topAnchor),
                host.view.bottomAnchor.constraint(equalTo: view.bottomAnchor)
            ])
            host.didMove(toParent: self)
        } catch {
            showFailure()
        }
    }

    private func loadFirstImage() async throws -> Data {
        let providers = (extensionContext?.inputItems as? [NSExtensionItem])?.flatMap { $0.attachments ?? [] } ?? []
        guard !providers.isEmpty else { throw ShareImportError.empty }
        var lastError: Error = ShareImportError.empty
        for provider in providers {
            do {
                return try await loadImageData(from: provider)
            } catch {
                lastError = error
            }
        }
        throw lastError
    }

    private func loadImageData(from provider: NSItemProvider) async throws -> Data {
        let preferred = [
            UTType.png.identifier,
            UTType.jpeg.identifier,
            UTType.heic.identifier,
            "public.heif",
            UTType.image.identifier
        ]
        let registered = provider.registeredTypeIdentifiers
        let matching = preferred.filter { provider.hasItemConformingToTypeIdentifier($0) }
        let types = matching + registered.filter { !matching.contains($0) }
        guard !types.isEmpty else { throw ShareImportError.empty }
        var lastError: Error = ShareImportError.empty
        for type in types {
            do {
                return try await loadItem(provider, type: type)
            } catch {
                lastError = error
            }
        }
        throw lastError
    }

    private func loadItem(_ provider: NSItemProvider, type: String) async throws -> Data {
        try await withCheckedThrowingContinuation { continuation in
            provider.loadItem(forTypeIdentifier: type, options: nil) { item, error in
                if let data = Self.imageData(from: item) {
                    continuation.resume(returning: data)
                    return
                }
                provider.loadFileRepresentation(forTypeIdentifier: type) { url, fileError in
                    if let data = Self.imageData(from: url) {
                        continuation.resume(returning: data)
                        return
                    }
                    provider.loadDataRepresentation(forTypeIdentifier: type) { data, dataError in
                        if let data, UIImage(data: data) != nil {
                            continuation.resume(returning: data)
                        } else {
                            continuation.resume(throwing: dataError ?? fileError ?? error ?? ShareImportError.empty)
                        }
                    }
                }
            }
        }
    }

    nonisolated private static func imageData(from item: NSSecureCoding?) -> Data? {
        if let image = item as? UIImage {
            return image.pngData() ?? image.jpegData(compressionQuality: 0.95)
        }
        if let url = item as? URL {
            return imageData(from: url)
        }
        if let data = item as? Data, UIImage(data: data) != nil {
            return data
        }
        return nil
    }

    nonisolated private static func imageData(from url: URL?) -> Data? {
        guard let url else { return nil }
        let accessing = url.startAccessingSecurityScopedResource()
        defer {
            if accessing { url.stopAccessingSecurityScopedResource() }
        }
        guard let data = try? Data(contentsOf: url), UIImage(data: data) != nil else { return nil }
        return data
    }

    private func showFailure() {
        let label = UILabel()
        label.text = "这张图片没有进入 PEEK。"
        label.font = .preferredFont(forTextStyle: .body)
        label.adjustsFontForContentSizeCategory = true
        label.textColor = .white
        label.textAlignment = .center
        label.numberOfLines = 0
        label.translatesAutoresizingMaskIntoConstraints = false
        let done = UIButton(type: .system)
        done.setTitle("完成", for: .normal)
        done.titleLabel?.font = .preferredFont(forTextStyle: .body)
        done.addAction(UIAction { [weak self] _ in
            self?.extensionContext?.cancelRequest(withError: ShareImportError.empty)
        }, for: .touchUpInside)
        done.translatesAutoresizingMaskIntoConstraints = false
        view.backgroundColor = .black
        view.addSubview(label)
        view.addSubview(done)
        NSLayoutConstraint.activate([
            label.leadingAnchor.constraint(equalTo: view.layoutMarginsGuide.leadingAnchor),
            label.trailingAnchor.constraint(equalTo: view.layoutMarginsGuide.trailingAnchor),
            label.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            done.topAnchor.constraint(equalTo: label.bottomAnchor, constant: 16),
            done.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            done.heightAnchor.constraint(equalToConstant: 44)
        ])
    }

    private static func downscale(_ image: UIImage) -> UIImage {
        let size = image.size
        let longest = max(size.width, size.height)
        guard longest > 2048 else { return redraw(image, size: size) }
        let scale = 2048 / longest
        return redraw(image, size: CGSize(width: size.width * scale, height: size.height * scale))
    }

    private static func redraw(_ image: UIImage, size: CGSize) -> UIImage {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        return UIGraphicsImageRenderer(size: size, format: format).image { _ in
            image.draw(in: CGRect(origin: .zero, size: size))
        }
    }
}

private enum ShareImportError: Error {
    case empty
}
