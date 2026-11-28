// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import MyrioramaCore
import SwiftUI

/// A still picture of a region of a view: its names and cells as the data
/// pane draws them, without tiles, selection or worksheet grid. Hotviews and
/// Quick Look pictures show it.
public struct TablePicture: View {
	public let worksheet: Worksheet
	public let source: HotviewSource
	public let results: [CellKey: CellValue]
	/// Part of the picture drawn, from its top left corner; `nil` for all.
	public let size: CGSize?
	/// Cells drawn, in the coordinates of the view's cells; `nil` for the
	/// source's region.
	let region: CGRect?
	let showsRowNames: Bool
	let showsColumnNames: Bool
	@Environment(\.locale) private var locale
	@Environment(\.colorSchemeContrast) private var contrast
	@State private var textCache = DisplayTextCache()

	public init(worksheet: Worksheet, source: HotviewSource, results: [CellKey: CellValue], size: CGSize? = nil) {
		self.worksheet = worksheet
		self.source = source
		self.results = results
		self.size = size
		region = nil
		showsRowNames = true
		showsColumnNames = true
	}

	/// A printed part of a view: the cells of `region`, with or without
	/// the names of its rows and columns.
	init(worksheet: Worksheet, source: HotviewSource, results: [CellKey: CellValue], region: CGRect, showsRowNames: Bool, showsColumnNames: Bool) {
		self.worksheet = worksheet
		self.source = source
		self.results = results
		size = nil
		self.region = region
		self.showsRowNames = showsRowNames
		self.showsColumnNames = showsColumnNames
	}

	/// Size of the region with its names.
	public static func naturalSize(worksheet: Worksheet, source: HotviewSource) -> CGSize {
		let metrics = metrics(worksheet: worksheet, source: source)
		let cells = cellRect(source: source, metrics: metrics)
		return CGSize(width: metrics.rowHeaderWidth + cells.width, height: metrics.columnHeaderHeight + cells.height)
	}

	static func metrics(worksheet: Worksheet, source: HotviewSource) -> GridMetrics {
		var settings = source.view.settings
		settings.worksheetGrid = false
		return GridMetrics(layout: source.layout, settings: settings, styles: worksheet.styleSet(for: source.view))
	}

	private static func cellRect(source: HotviewSource, metrics: GridMetrics) -> CGRect {
		let left = metrics.columnLeft(source.columns.lowerBound)
		let top = metrics.rowTop(source.rows.lowerBound)
		return CGRect(x: left, y: top, width: metrics.columnLeft(source.columns.upperBound) - left, height: metrics.rowTop(source.rows.upperBound) - top)
	}

	public var body: some View {
		let metrics = Self.metrics(worksheet: worksheet, source: source)
		let cells = region ?? Self.cellRect(source: source, metrics: metrics)
		let corner = CGPoint(x: showsRowNames ? metrics.rowHeaderWidth : 0, y: showsColumnNames ? metrics.columnHeaderHeight : 0)
		let natural = CGSize(width: corner.x + cells.width, height: corner.y + cells.height)
		let shown = size.map { CGSize(width: min($0.width, natural.width), height: min($0.height, natural.height)) } ?? natural
		let styles = worksheet.styleSet(for: source.view)
		// Nothing is selected: a category selection marks no cells or names.
		let selection = Selection.category(worksheet.categories[0].id)
		let coverage = SelectionCoverage(selection: selection, layout: source.layout, worksheet: worksheet)
		let locale = locale
		let contrast = contrast
		let textCache = textCache
		let results = results
		Canvas(opaque: false, rendersAsynchronously: false) { context, size in
			let header = GridStyle.headerFill
			// Names: the corner, the column strip and the row strip.
			context.fill(Path(CGRect(x: 0, y: 0, width: size.width, height: corner.y)), with: .color(header))
			context.fill(Path(CGRect(x: 0, y: corner.y, width: corner.x, height: size.height - corner.y)), with: .color(header))
			let strip = CGSize(width: max(0, size.width - corner.x), height: max(0, size.height - corner.y))
			for axis in [ViewLayout.Axis.columns, .rows] {
				let drawing = HeaderDrawing(
					axis: axis, worksheet: worksheet, layout: source.layout, metrics: metrics, styles: styles, selection: selection, coverage: coverage,
					emphasized: false, contrast: contrast, showsActiveName: false
				)
				context.drawLayer { layer in
					let frame = axis == .columns
						? CGRect(x: corner.x, y: 0, width: strip.width, height: corner.y)
						: CGRect(x: 0, y: corner.y, width: corner.x, height: strip.height)
					layer.clip(to: Path(frame))
					layer.translateBy(x: frame.minX, y: frame.minY)
					let offset = axis == .columns ? cells.minX : cells.minY
					let length = axis == .columns ? frame.width : frame.height
					drawing.draw(in: &layer, size: frame.size, range: drawing.range(offset: offset, length: length), offset: offset)
				}
			}
			let drawing = CellDrawing(
				worksheet: worksheet, results: results, layout: source.layout, metrics: metrics, selection: selection, coverage: coverage,
				mark: nil, locale: locale, textCache: textCache, styles: styles,
				emphasized: false, contrast: contrast, showWorksheetGrid: false, showsActiveCell: false
			)
			context.drawLayer { layer in
				layer.clip(to: Path(CGRect(origin: corner, size: strip)))
				layer.translateBy(x: corner.x, y: corner.y)
				drawing.draw(in: &layer, size: strip, offset: cells.origin)
			}
		}
		.frame(width: shown.width, height: shown.height)
		.allowsHitTesting(false)
		.accessibilityHidden(true)
	}
}
