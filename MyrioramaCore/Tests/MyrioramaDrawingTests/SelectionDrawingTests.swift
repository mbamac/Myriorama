// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import CoreGraphics
import Foundation
import MyrioramaCore
@testable import MyrioramaDrawing
import SwiftUI
import Testing

/// How a cell selection looks in the grid and its names: the active cell
/// only framed, the other selected cells tinted, the names of their rows
/// and columns tinted.
@MainActor
struct SelectionDrawingTests {
	/// The first view of the sample model without values, so text does not
	/// fall on the pixels read.
	private func sample() throws -> (worksheet: Worksheet, source: HotviewSource) {
		let url = URL(fileURLWithPath: #filePath)
			.deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
			.appending(path: "Myriorama/Resources/Tutorial.myriorama")
		var worksheet = try FileFormat.decode(try Data(contentsOf: url)).worksheets[0]
		worksheet.cells = CellStore()
		return (worksheet, worksheet.source(of: worksheet.views[0]))
	}

	private func render(width: CGFloat, height: CGFloat, _ draw: @escaping (inout GraphicsContext, CGSize) -> Void) throws -> CGImage {
		let content = Canvas { context, size in
			draw(&context, size)
		}
		.frame(width: width, height: height)
		.background(Color.white)
		.environment(\.colorScheme, .light)
		return try #require(ImageRenderer(content: content).cgImage)
	}

	/// The colour of a pixel as red, green, blue and alpha bytes; `y` from
	/// the top.
	private func pixel(_ image: CGImage, _ point: CGPoint) -> [UInt8] {
		var bytes = [UInt8](repeating: 0, count: 4)
		let space = CGColorSpaceCreateDeviceRGB()
		bytes.withUnsafeMutableBytes { buffer in
			let context = CGContext(data: buffer.baseAddress, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4, space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
			context.draw(image, in: CGRect(x: -Int(point.x), y: -(image.height - 1 - Int(point.y)), width: image.width, height: image.height))
		}
		return bytes
	}

	private func isWhite(_ color: [UInt8]) -> Bool {
		color.prefix(3).allSatisfy { $0 >= 250 }
	}

	@Test func theActiveCellIsFramedButNotTinted() throws {
		let (worksheet, source) = try sample()
		let layout = source.layout
		let metrics = GridMetrics(layout: layout, settings: source.view.settings, styles: worksheet.styleSet(for: source.view))
		let selection = Selection.cells(active: layout.cellKey(row: 0, column: 0), corner: layout.cellKey(row: 1, column: 0))
		let drawing = CellDrawing(
			worksheet: worksheet, results: [:], layout: layout, metrics: metrics, selection: selection,
			coverage: SelectionCoverage(selection: selection, layout: layout, worksheet: worksheet),
			mark: nil, locale: Locale(identifier: "en_US"), textCache: DisplayTextCache(), styles: worksheet.styleSet(for: source.view),
			emphasized: true, contrast: .standard, showWorksheetGrid: false
		)
		let size = CGSize(width: metrics.columnLeft(2), height: metrics.rowTop(3))
		let image = try render(width: size.width, height: size.height) { context, size in
			drawing.draw(in: &context, size: size, offset: .zero)
		}
		let active = metrics.cellRect(row: 0, column: 0)
		let other = metrics.cellRect(row: 1, column: 0)
		let outside = metrics.cellRect(row: 0, column: 1)
		#expect(isWhite(pixel(image, CGPoint(x: active.midX, y: active.midY))), "The active cell is tinted")
		#expect(!isWhite(pixel(image, CGPoint(x: active.minX + 1.5, y: active.midY))), "The active cell has no frame")
		#expect(!isWhite(pixel(image, CGPoint(x: other.midX, y: other.midY))), "The other selected cell is not tinted")
		#expect(isWhite(pixel(image, CGPoint(x: outside.midX, y: outside.midY))), "A cell outside the selection is tinted")
	}

	@Test func namesOfTheSelectedColumnAreTinted() throws {
		let (worksheet, source) = try sample()
		let layout = source.layout
		let metrics = GridMetrics(layout: layout, settings: source.view.settings, styles: worksheet.styleSet(for: source.view))
		let key = layout.cellKey(row: 0, column: 0)
		let selection = Selection.cells(active: key, corner: key)
		let drawing = HeaderDrawing(
			axis: .columns, worksheet: worksheet, layout: layout, metrics: metrics, styles: worksheet.styleSet(for: source.view), selection: selection,
			coverage: SelectionCoverage(selection: selection, layout: layout, worksheet: worksheet),
			emphasized: true, contrast: .standard
		)
		let size = CGSize(width: metrics.columnLeft(2), height: metrics.columnHeaderHeight)
		let image = try render(width: size.width, height: size.height) { context, size in
			drawing.draw(in: &context, size: size, range: drawing.range(offset: 0, length: size.width), offset: 0)
		}
		let edge = metrics.columnHeaderHeight - 2
		let selected = pixel(image, CGPoint(x: metrics.columnLeft(0) + metrics.columnWidth(0) / 2, y: edge))
		let other = pixel(image, CGPoint(x: metrics.columnLeft(1) + metrics.columnWidth(1) / 2, y: edge))
		#expect(!isWhite(selected), "The name of the selected column is not tinted: \(selected)")
		#expect(isWhite(other), "The name of another column is tinted: \(other)")
	}
}
