/**
 * [INPUT]: 依赖 CoreGraphics 的 CGRect 与 CGSize
 * [OUTPUT]: 对外提供 UnitRect、SelectionCorner 与 SelectionGeometry
 * [POS]: Engines/Selection 的几何核心。画布把手指位移交给它，历史记录保存它的归一化结果。
 * [PROTOCOL]: 变更时更新此头部，然后检查 CLAUDE.md
 */

import CoreGraphics

struct UnitRect: Equatable, Sendable {
    var x: Double
    var y: Double
    var width: Double
    var height: Double

    static let empty = UnitRect(x: 0, y: 0, width: 0, height: 0)
    static let full = UnitRect(x: 0, y: 0, width: 1, height: 1)

    var isEmpty: Bool { width <= 0 || height <= 0 }

    var isFull: Bool { width >= 0.999 && height >= 0.999 }

    func clamped() -> UnitRect {
        let originX = min(max(x, 0), 1)
        let originY = min(max(y, 0), 1)
        let spanX = min(max(width, 0), 1 - originX)
        let spanY = min(max(height, 0), 1 - originY)
        return UnitRect(x: originX, y: originY, width: spanX, height: spanY)
    }

    func pixelRect(pixelWidth: Int, pixelHeight: Int) -> CGRect? {
        guard pixelWidth > 0, pixelHeight > 0, !isEmpty else { return nil }
        let bounds = CGRect(x: 0, y: 0, width: pixelWidth, height: pixelHeight)
        let raw = CGRect(
            x: x * Double(pixelWidth),
            y: y * Double(pixelHeight),
            width: width * Double(pixelWidth),
            height: height * Double(pixelHeight)
        ).integral
        let cropped = raw.intersection(bounds)
        guard cropped.width >= 1, cropped.height >= 1 else { return nil }
        return cropped
    }
}

enum SelectionEdge: Equatable, Sendable {
    case left
    case right
    case top
    case bottom
}

enum SelectionCorner: Equatable, Sendable {
    case topLeft
    case topRight
    case bottomLeft
    case bottomRight
}

enum SelectionGeometry {
    static func unit(_ rect: CGRect, in imageSize: CGSize) -> UnitRect {
        guard imageSize.width > 0, imageSize.height > 0 else { return .empty }
        let standardized = rect.standardized
        return UnitRect(
            x: standardized.minX / imageSize.width,
            y: standardized.minY / imageSize.height,
            width: standardized.width / imageSize.width,
            height: standardized.height / imageSize.height
        ).clamped()
    }

    static func rect(_ unit: UnitRect, in imageSize: CGSize) -> CGRect {
        let clamped = unit.clamped()
        return CGRect(
            x: clamped.x * imageSize.width,
            y: clamped.y * imageSize.height,
            width: clamped.width * imageSize.width,
            height: clamped.height * imageSize.height
        )
    }

    static func meetsMinimum(_ rect: CGRect, minimum: CGFloat) -> Bool {
        let standardized = rect.standardized
        return standardized.width >= minimum && standardized.height >= minimum
    }

    static func moved(_ rect: CGRect, by delta: CGPoint, in bounds: CGRect) -> CGRect {
        var moved = rect.standardized.offsetBy(dx: delta.x, dy: delta.y)
        if moved.minX < bounds.minX { moved.origin.x = bounds.minX }
        if moved.minY < bounds.minY { moved.origin.y = bounds.minY }
        if moved.maxX > bounds.maxX { moved.origin.x = bounds.maxX - moved.width }
        if moved.maxY > bounds.maxY { moved.origin.y = bounds.maxY - moved.height }
        return moved
    }

    static func resized(
        _ rect: CGRect,
        edge: SelectionEdge,
        to point: CGPoint,
        in bounds: CGRect,
        minimum: CGFloat
    ) -> CGRect {
        var next = rect.standardized
        switch edge {
        case .left:
            next.origin.x = point.x
            next.size.width = rect.standardized.maxX - point.x
        case .right:
            next.size.width = point.x - rect.standardized.minX
        case .top:
            next.origin.y = point.y
            next.size.height = rect.standardized.maxY - point.y
        case .bottom:
            next.size.height = point.y - rect.standardized.minY
        }
        next = next.standardized.intersection(bounds)
        guard meetsMinimum(next, minimum: minimum) else { return rect.standardized }
        return next
    }

    static func resized(
        _ rect: CGRect,
        corner: SelectionCorner,
        to point: CGPoint,
        in bounds: CGRect,
        minimum: CGFloat
    ) -> CGRect {
        let base = rect.standardized
        var next = base
        switch corner {
        case .topLeft:
            next.origin.x = point.x
            next.size.width = base.maxX - point.x
            next.origin.y = point.y
            next.size.height = base.maxY - point.y
        case .topRight:
            next.size.width = point.x - base.minX
            next.origin.y = point.y
            next.size.height = base.maxY - point.y
        case .bottomLeft:
            next.origin.x = point.x
            next.size.width = base.maxX - point.x
            next.size.height = point.y - base.minY
        case .bottomRight:
            next.size.width = point.x - base.minX
            next.size.height = point.y - base.minY
        }
        next = next.standardized.intersection(bounds)
        guard meetsMinimum(next, minimum: minimum) else { return base }
        return next
    }
}
