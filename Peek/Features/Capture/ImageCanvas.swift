/**
 * [INPUT]: 依赖 UIKit 的滚动视图，依赖 SelectionGeometry 的选区几何
 * [OUTPUT]: 对外提供 ImageCanvas
 * [POS]: Features/Capture 的图片画布。单指框选，四角拖动。截图可铺满屏幕，控件不占图片位置。
 * [PROTOCOL]: 变更时更新此头部，然后检查 CLAUDE.md
 */

import SwiftUI
import UIKit

struct ImageCanvas: UIViewRepresentable {
    var image: UIImage
    var imageToken: String
    var selection: UnitRect
    var fillsBounds: Bool = false
    var onSelectionEnded: (UnitRect) -> Void

    func makeUIView(context: Context) -> SelectionCanvasUIView {
        let view = SelectionCanvasUIView()
        view.onEnded = onSelectionEnded
        return view
    }

    func updateUIView(_ uiView: SelectionCanvasUIView, context: Context) {
        uiView.onEnded = onSelectionEnded
        uiView.apply(image: image, token: imageToken, selection: selection, fillsBounds: fillsBounds)
    }
}

final class SelectionCanvasUIView: UIView, UIScrollViewDelegate {
    var onEnded: ((UnitRect) -> Void)?

    private let scrollView = UIScrollView()
    private let container = UIView()
    private let imageView = UIImageView()
    private let overlay = SelectionOverlayView()
    private let pan = UIPanGestureRecognizer()

    private var imageToken = ""
    private var fillsBounds = false
    private var didFit = false
    private var isDragging = false
    private var dragMode: DragMode = .create
    private var startRect: CGRect = .zero
    private var startPoint: CGPoint = .zero

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .secondarySystemBackground
        scrollView.delegate = self
        scrollView.bouncesZoom = true
        scrollView.showsHorizontalScrollIndicator = false
        scrollView.showsVerticalScrollIndicator = false
        scrollView.contentInsetAdjustmentBehavior = .never
        scrollView.delaysContentTouches = false
        scrollView.panGestureRecognizer.minimumNumberOfTouches = 2
        scrollView.backgroundColor = .clear
        addSubview(scrollView)
        container.addSubview(imageView)
        container.addSubview(overlay)
        scrollView.addSubview(container)
        imageView.contentMode = .scaleToFill
        overlay.isUserInteractionEnabled = false
        overlay.backgroundColor = .clear
        overlay.isOpaque = false
        pan.addTarget(self, action: #selector(handlePan(_:)))
        pan.maximumNumberOfTouches = 1
        container.addGestureRecognizer(pan)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        scrollView.frame = bounds
        if !didFit, imageView.image != nil, bounds.width > 0, bounds.height > 0 {
            fitImage()
        }
    }

    func apply(image: UIImage, token: String, selection: UnitRect, fillsBounds: Bool) {
        if fillsBounds != self.fillsBounds {
            self.fillsBounds = fillsBounds
            didFit = false
        }
        backgroundColor = fillsBounds ? .black : .secondarySystemBackground
        if token != imageToken {
            imageToken = token
            imageView.image = image
            didFit = false
            setNeedsLayout()
        }
        guard !isDragging else { return }
        overlay.selection = SelectionGeometry.rect(selection, in: imageView.bounds.size)
        overlay.lineWidth = screenLineWidth
    }

    func viewForZooming(in scrollView: UIScrollView) -> UIView? {
        container
    }

    func scrollViewDidZoom(_ scrollView: UIScrollView) {
        centerContent()
        overlay.lineWidth = screenLineWidth
        overlay.setNeedsDisplay()
    }

    private var screenLineWidth: CGFloat {
        2 / max(scrollView.zoomScale, 0.01)
    }

    private var hitSlop: CGFloat {
        28 / max(scrollView.zoomScale, 0.01)
    }

    private func fitImage() {
        guard let image = imageView.image, bounds.width > 0, bounds.height > 0 else { return }
        let size = image.size
        container.frame = CGRect(origin: .zero, size: size)
        imageView.frame = container.bounds
        overlay.frame = container.bounds
        scrollView.contentSize = size
        let fit = min(bounds.width / size.width, bounds.height / size.height)
        let fill = max(bounds.width / size.width, bounds.height / size.height)
        let scale = fillsBounds ? fill : fit
        scrollView.minimumZoomScale = scale
        scrollView.maximumZoomScale = fillsBounds ? scale : max(scale * 4, scale)
        scrollView.zoomScale = scale
        scrollView.isScrollEnabled = !fillsBounds
        scrollView.bouncesZoom = !fillsBounds
        didFit = true
        centerContent()
        overlay.lineWidth = screenLineWidth
    }

    private func centerContent() {
        if fillsBounds {
            scrollView.contentInset = .zero
            let x = max((scrollView.contentSize.width - scrollView.bounds.width) * 0.5, 0)
            let y = max((scrollView.contentSize.height - scrollView.bounds.height) * 0.5, 0)
            scrollView.contentOffset = CGPoint(x: x, y: y)
            return
        }
        let offsetX = max((scrollView.bounds.width - scrollView.contentSize.width) * 0.5, 0)
        let offsetY = max((scrollView.bounds.height - scrollView.contentSize.height) * 0.5, 0)
        scrollView.contentInset = UIEdgeInsets(top: offsetY, left: offsetX, bottom: 0, right: 0)
    }

    @objc private func handlePan(_ gesture: UIPanGestureRecognizer) {
        let point = gesture.location(in: imageView)
        let bounds = imageView.bounds
        guard bounds.width > 1, bounds.height > 1 else { return }
        switch gesture.state {
        case .began:
            isDragging = true
            startPoint = point
            startRect = overlay.selection ?? .zero
            dragMode = hitMode(at: point, rect: startRect)
            if dragMode == .create {
                startRect = CGRect(origin: point, size: .zero)
            }
        case .changed:
            let next = updatedRect(for: point, in: bounds)
            overlay.selection = next
            overlay.lineWidth = screenLineWidth
        case .ended, .cancelled, .failed:
            isDragging = false
            let next = updatedRect(for: point, in: bounds)
            let minimum = 32 / max(scrollView.zoomScale, 0.01)
            guard SelectionGeometry.meetsMinimum(next, minimum: minimum) else {
                overlay.selection = startRect == .zero ? nil : startRect
                return
            }
            overlay.selection = next
            onEnded?(SelectionGeometry.unit(next, in: bounds.size))
        default:
            break
        }
    }

    private func updatedRect(for point: CGPoint, in bounds: CGRect) -> CGRect {
        let minimum = 32 / max(scrollView.zoomScale, 0.01)
        switch dragMode {
        case .create:
            return CGRect(
                x: min(startPoint.x, point.x),
                y: min(startPoint.y, point.y),
                width: abs(point.x - startPoint.x),
                height: abs(point.y - startPoint.y)
            ).intersection(bounds)
        case .move:
            let delta = CGPoint(x: point.x - startPoint.x, y: point.y - startPoint.y)
            return SelectionGeometry.moved(startRect, by: delta, in: bounds)
        case .resize(let edge):
            return SelectionGeometry.resized(startRect, edge: edge, to: point, in: bounds, minimum: minimum)
        case .resizeCorner(let corner):
            return SelectionGeometry.resized(startRect, corner: corner, to: point, in: bounds, minimum: minimum)
        }
    }

    private func hitMode(at point: CGPoint, rect: CGRect) -> DragMode {
        guard rect.width > 1, rect.height > 1 else { return .create }
        let slop = hitSlop
        let corners: [(SelectionCorner, CGPoint)] = [
            (.topLeft, CGPoint(x: rect.minX, y: rect.minY)),
            (.topRight, CGPoint(x: rect.maxX, y: rect.minY)),
            (.bottomLeft, CGPoint(x: rect.minX, y: rect.maxY)),
            (.bottomRight, CGPoint(x: rect.maxX, y: rect.maxY))
        ]
        if let nearest = corners.min(by: { distance($0.1, point) < distance($1.1, point) }),
           distance(nearest.1, point) <= slop * 1.5 {
            return .resizeCorner(nearest.0)
        }
        let outer = rect.insetBy(dx: -slop, dy: -slop)
        guard outer.contains(point) else { return .create }
        let inner = rect.insetBy(dx: slop, dy: slop)
        if inner.width > 0, inner.height > 0, inner.contains(point) { return .move }
        let distances: [(DragMode, CGFloat)] = [
            (.resize(.left), abs(point.x - rect.minX)),
            (.resize(.right), abs(point.x - rect.maxX)),
            (.resize(.top), abs(point.y - rect.minY)),
            (.resize(.bottom), abs(point.y - rect.maxY))
        ]
        return distances.min(by: { $0.1 < $1.1 })?.0 ?? .move
    }

    private func distance(_ lhs: CGPoint, _ rhs: CGPoint) -> CGFloat {
        hypot(lhs.x - rhs.x, lhs.y - rhs.y)
    }
}

private enum DragMode: Equatable {
    case create
    case move
    case resize(SelectionEdge)
    case resizeCorner(SelectionCorner)
}

private final class SelectionOverlayView: UIView {
    var selection: CGRect? {
        didSet { setNeedsDisplay() }
    }
    var lineWidth: CGFloat = 2 {
        didSet { setNeedsDisplay() }
    }

    override func draw(_ rect: CGRect) {
        guard let selection, selection.width > 1, selection.height > 1, let context = UIGraphicsGetCurrentContext() else { return }
        context.setFillColor(UIColor.black.withAlphaComponent(0.4).cgColor)
        context.fill(bounds)
        context.setBlendMode(.clear)
        context.fill(selection)
        context.setBlendMode(.normal)
        context.setStrokeColor(UIColor.systemBlue.cgColor)
        context.setLineWidth(lineWidth)
        let stroked = selection.insetBy(dx: lineWidth / 2, dy: lineWidth / 2)
        context.stroke(stroked)
        let handle = max(lineWidth * 7, 10)
        for center in corners(of: selection) {
            let handleRect = CGRect(x: center.x - handle / 2, y: center.y - handle / 2, width: handle, height: handle)
            context.setFillColor(UIColor.white.cgColor)
            context.fillEllipse(in: handleRect)
            context.strokeEllipse(in: handleRect)
        }
    }

    private func corners(of rect: CGRect) -> [CGPoint] {
        [
            CGPoint(x: rect.minX, y: rect.minY),
            CGPoint(x: rect.maxX, y: rect.minY),
            CGPoint(x: rect.minX, y: rect.maxY),
            CGPoint(x: rect.maxX, y: rect.maxY)
        ]
    }
}
