/**
 * [INPUT]: 依赖 SelectionGeometry 的纯几何函数
 * [OUTPUT]: 选区夹紧、平移和归一化的测试
 * [POS]: PeekTests 对选区几何的验收。画布手势依赖这些不变量。
 * [PROTOCOL]: 变更时更新此头部，然后检查 CLAUDE.md
 */

import CoreGraphics
import XCTest
@testable import Peek

final class SelectionGeometryTests: XCTestCase {
    func testUnitRoundTrip() {
        let image = CGSize(width: 200, height: 100)
        let rect = CGRect(x: 20, y: 10, width: 50, height: 40)
        let unit = SelectionGeometry.unit(rect, in: image)
        let back = SelectionGeometry.rect(unit, in: image)
        XCTAssertEqual(back.minX, 20, accuracy: 0.01)
        XCTAssertEqual(back.minY, 10, accuracy: 0.01)
        XCTAssertEqual(back.width, 50, accuracy: 0.01)
        XCTAssertEqual(back.height, 40, accuracy: 0.01)
    }

    func testClampKeepsRectInsideImage() {
        let raw = UnitRect(x: -0.2, y: 0.8, width: 0.5, height: 0.5)
        let clamped = raw.clamped()
        XCTAssertGreaterThanOrEqual(clamped.x, 0)
        XCTAssertGreaterThanOrEqual(clamped.y, 0)
        XCTAssertLessThanOrEqual(clamped.x + clamped.width, 1)
        XCTAssertLessThanOrEqual(clamped.y + clamped.height, 1)
    }

    func testMoveStopsAtBounds() {
        let bounds = CGRect(x: 0, y: 0, width: 100, height: 100)
        let rect = CGRect(x: 10, y: 10, width: 30, height: 20)
        let moved = SelectionGeometry.moved(rect, by: CGPoint(x: -40, y: 200), in: bounds)
        XCTAssertEqual(moved.minX, 0)
        XCTAssertEqual(moved.maxY, 100)
        XCTAssertEqual(moved.width, 30)
    }

    func testResizeCornerMovesBothEdges() {
        let bounds = CGRect(x: 0, y: 0, width: 200, height: 200)
        let rect = CGRect(x: 40, y: 40, width: 80, height: 80)
        let resized = SelectionGeometry.resized(rect, corner: .topLeft, to: CGPoint(x: 20, y: 30), in: bounds, minimum: 32)
        XCTAssertEqual(resized.minX, 20, accuracy: 0.1)
        XCTAssertEqual(resized.minY, 30, accuracy: 0.1)
        XCTAssertEqual(resized.maxX, 120, accuracy: 0.1)
        XCTAssertEqual(resized.maxY, 120, accuracy: 0.1)
    }

    func testResizeRejectsTinyEdge() {
        let bounds = CGRect(x: 0, y: 0, width: 200, height: 200)
        let rect = CGRect(x: 40, y: 40, width: 80, height: 80)
        let resized = SelectionGeometry.resized(rect, edge: .right, to: CGPoint(x: 45, y: 40), in: bounds, minimum: 32)
        XCTAssertEqual(resized, rect.standardized)
    }

    func testPixelRectIntersectsImage() {
        let unit = UnitRect(x: 0.5, y: 0.25, width: 0.8, height: 0.5)
        let pixels = unit.pixelRect(pixelWidth: 100, pixelHeight: 80)
        XCTAssertEqual(pixels?.maxX ?? 0, 100, accuracy: 0.1)
        XCTAssertEqual(pixels?.minY ?? 0, 20, accuracy: 0.1)
    }

    func testImportLinkRoundTrip() {
        let id = UUID()
        let url = ImportLink.make(id: id)
        XCTAssertEqual(ImportLink.id(from: url), id)
        XCTAssertNil(ImportLink.id(from: URL(string: "https://peek.app")!))
    }
}
