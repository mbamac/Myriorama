// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import CoreGraphics
import MyrioramaCore
import SwiftUI

/// Sizes of the data pane and the geometry of cells and headers. Content
/// coordinates start at the top left cell; headers share the axis of their
/// cells. Columns, rows and bands of names take their sizes from the style
/// set (4.8), the rest from the worksheet font.
public struct GridMetrics {
	public static let tileStripHeight: CGFloat = 26
	public static let tilePadding: CGFloat = 8
	/// Space between text and cell border; the General format fits digits in
	/// the cell width minus twice this margin.
	public static let textMargin: CGFloat = 2
	/// Rows and columns of worksheet grid shown past the last row and
	/// column, room for dragging out new items.
	public static let gridMarginRows = 8
	public static let gridMarginColumns = 4
	/// Font of the interface around the cells (tiles, editor, formulas).
	public static let fontSize: CGFloat = 12
	public static let font = Font.system(size: fontSize)

	/// Indent of each band of names in the outline layout.
	public static let outlineIndent: CGFloat = 12
	public static let outlineNameWidth: CGFloat = 140
	/// Distance from a boundary within which dragging resizes.
	public static let resizeReach: CGFloat = 3

	public let rowCount: Int
	public let columnCount: Int
	public let rowBands: Int
	public let columnBands: Int
	public let showsRowNames: Bool
	public let showsColumnNames: Bool
	public let showsTiles: Bool
	public let showsItemGridLines: Bool
	public let showsCellGridLines: Bool
	public let showsMarkers: Bool
	public let showsWorksheetGrid: Bool
	/// Row names in the outline layout: each name on a line of its own,
	/// outer names above the rows they cover; `nil` in the block layout.
	public let outline: Outline?
	/// Size of a column or row added past the last one, and of the lines of
	/// names in the outline layout.
	public let defaultColumnWidth: CGFloat
	public let defaultRowHeight: CGFloat
	/// Size of the rows and columns of the worksheet grid past the last
	/// ones: what items added there will get. The default size unless the
	/// new items take the size of the last ones.
	public var pastRowHeight: CGFloat
	public var pastColumnWidth: CGFloat
	/// Left edges of the columns, and the right edge of the last one.
	public let columnEdges: [CGFloat]
	/// Top edges of the lines of the row area, and the bottom of the last.
	public let lineEdges: [CGFloat]
	/// Left edges of the bands of row names and their right end.
	public let rowBandEdges: [CGFloat]
	/// Top edges of the bands of column names and their bottom end.
	public let columnBandEdges: [CGFloat]
	/// The font of the worksheet: of names and of cells without their own.
	public let font: FontSpec

	public struct Outline {
		public let lines: [ViewLayout.OutlineLine]
		/// Line of each row.
		public let rowLines: [Int]
		/// Line of each name standing above its rows.
		public let headingLines: [ViewLayout.HeaderName: Int]
	}

	public init(layout: ViewLayout, settings: ViewSettings = ViewSettings(), styles: StyleSet = StyleSet()) {
		rowCount = layout.rows.count
		columnCount = layout.columns.count
		rowBands = layout.bandCount(.rows)
		columnBands = layout.bandCount(.columns)
		showsRowNames = settings.rowItemNames && !layout.isRowAreaEmpty
		showsColumnNames = settings.columnItemNames && !layout.isColumnAreaEmpty
		showsTiles = settings.categoryTiles
		showsItemGridLines = settings.itemGridLines
		showsCellGridLines = settings.cellGridLines
		showsMarkers = settings.itemMarkers
		showsWorksheetGrid = settings.worksheetGrid
		font = styles.font
		defaultColumnWidth = styles.defaultColumnWidth
		defaultRowHeight = styles.defaultRowHeight
		pastRowHeight = styles.defaultRowHeight
		pastColumnWidth = styles.defaultColumnWidth
		columnEdges = Self.edges(layout.columns.map { CGFloat($0.last.map(styles.width(of:)) ?? styles.defaultColumnWidth) })
		let rowHeights = layout.rows.map { CGFloat($0.last.map(styles.height(of:)) ?? styles.defaultRowHeight) }
		if settings.rowLayout == .outline, !layout.isRowAreaEmpty {
			let lines = layout.outlineLines()
			var rowLines = [Int](repeating: 0, count: layout.rows.count)
			var headingLines: [ViewLayout.HeaderName: Int] = [:]
			var heights: [CGFloat] = []
			for (index, line) in lines.enumerated() {
				switch line {
				case .row(let row):
					rowLines[row] = index
					heights.append(rowHeights[row])
				case .heading(let name):
					headingLines[name] = index
					heights.append(CGFloat(styles.defaultRowHeight))
				}
			}
			outline = Outline(lines: lines, rowLines: rowLines, headingLines: headingLines)
			lineEdges = Self.edges(heights)
		} else {
			outline = nil
			lineEdges = Self.edges(rowHeights)
		}
		func bandSizes(_ axis: ViewLayout.Axis, area: Arrangement.Area) -> [CGFloat] {
			var sizes = [CGFloat](repeating: 0, count: layout.bandCount(axis))
			for (level, category) in layout.categories(axis).enumerated() {
				for band in layout.bands(axis, level: level) where sizes.indices.contains(band) {
					sizes[band] = CGFloat(styles.bandSize(of: category, in: area))
				}
			}
			return sizes
		}
		rowBandEdges = Self.edges(bandSizes(.rows, area: .rows))
		columnBandEdges = Self.edges(bandSizes(.columns, area: .columns))
	}

	private static func edges(_ sizes: [CGFloat]) -> [CGFloat] {
		var edges = [CGFloat](repeating: 0, count: sizes.count + 1)
		for (index, size) in sizes.enumerated() {
			edges[index + 1] = edges[index] + size
		}
		return edges
	}

	public var rowHeaderWidth: CGFloat {
		guard showsRowNames else {
			return 0
		}
		if outline != nil {
			return Self.outlineNameWidth + CGFloat(rowBands - 1) * Self.outlineIndent
		}
		return rowBandEdges.last ?? 0
	}

	public var columnHeaderHeight: CGFloat {
		showsColumnNames ? columnBandEdges.last ?? 0 : 0
	}

	/// Height of the tile strips above and below the grid.
	public var tileStripHeight: CGFloat {
		showsTiles ? Self.tileStripHeight : 0
	}

	/// Lines of the row area: the rows, and in the outline layout the
	/// names standing on lines of their own.
	public var lineCount: Int {
		outline?.lines.count ?? rowCount
	}

	public var contentSize: CGSize {
		CGSize(width: columnEdges.last ?? 0, height: lineEdges.last ?? 0)
	}

	/// Size of the scrolled content: the cells, the worksheet grid past
	/// them, and at least the viewport.
	public func scrollContentSize(viewport: CGSize) -> CGSize {
		let cells = contentSize
		return CGSize(
			width: max(cells.width + CGFloat(Self.gridMarginColumns) * defaultColumnWidth, viewport.width),
			height: max(cells.height + CGFloat(Self.gridMarginRows) * defaultRowHeight, viewport.height)
		)
	}

	/// Line of a row; rows past the last (names about to be added) follow
	/// the last line.
	public func line(ofRow row: Int) -> Int {
		guard let outline else {
			return row
		}
		return row < outline.rowLines.count ? outline.rowLines[row] : outline.lines.count + row - outline.rowLines.count
	}

	/// Top of a line; lines past the last have the height of the grid past
	/// the rows.
	public func lineTop(_ line: Int) -> CGFloat {
		if line < lineEdges.count {
			return lineEdges[line]
		}
		return (lineEdges.last ?? 0) + CGFloat(line - lineEdges.count + 1) * pastRowHeight
	}

	public func lineHeight(_ line: Int) -> CGFloat {
		lineTop(line + 1) - lineTop(line)
	}

	public func rowTop(_ row: Int) -> CGFloat {
		lineTop(line(ofRow: row))
	}

	public func rowHeight(_ row: Int) -> CGFloat {
		lineHeight(line(ofRow: row))
	}

	/// Left edge of a column; columns past the last have the width of the
	/// grid past the columns.
	public func columnLeft(_ column: Int) -> CGFloat {
		if column < columnEdges.count {
			return columnEdges[column]
		}
		return (columnEdges.last ?? 0) + CGFloat(column - columnEdges.count + 1) * pastColumnWidth
	}

	public func columnWidth(_ column: Int) -> CGFloat {
		columnLeft(column + 1) - columnLeft(column)
	}

	/// Rectangle of a name in the strip of its axis, with the scroll offset
	/// applied. In the outline layout a name takes its own line, or the
	/// line of its row for the innermost names, indented by its band.
	public func headerRect(_ axis: ViewLayout.Axis, name: ViewLayout.HeaderName, offset: CGFloat) -> CGRect {
		if axis == .rows, let outline {
			let line = outline.headingLines[name] ?? line(ofRow: name.start)
			return CGRect(x: 0, y: lineTop(line) - offset, width: rowHeaderWidth, height: lineHeight(line))
		}
		return headerRect(axis, bands: name.bands, start: name.start, count: name.count, offset: offset)
	}

	/// Rectangle of a name in `bands` covering `count` entries from `start`,
	/// in strip coordinates with the scroll offset applied.
	public func headerRect(_ axis: ViewLayout.Axis, bands: ClosedRange<Int>, start: Int, count: Int, offset: CGFloat) -> CGRect {
		switch axis {
		case .rows:
			if outline != nil {
				return CGRect(x: 0, y: rowTop(start) - offset, width: rowHeaderWidth, height: rowHeight(start))
			}
			let top = rowTop(start)
			return CGRect(x: bandEdge(.rows, bands.lowerBound), y: top - offset,
				width: bandEdge(.rows, bands.upperBound + 1) - bandEdge(.rows, bands.lowerBound), height: rowTop(start + count) - top)
		case .columns:
			let left = columnLeft(start)
			return CGRect(x: left - offset, y: bandEdge(.columns, bands.lowerBound),
				width: columnLeft(start + count) - left, height: bandEdge(.columns, bands.upperBound + 1) - bandEdge(.columns, bands.lowerBound))
		}
	}

	/// Start of a band across its strip.
	public func bandEdge(_ axis: ViewLayout.Axis, _ band: Int) -> CGFloat {
		let edges = axis == .rows ? rowBandEdges : columnBandEdges
		return edges[min(max(band, 0), edges.count - 1)]
	}

	/// Indent of a row name in the outline layout.
	public func outlineIndent(of name: ViewLayout.HeaderName) -> CGFloat {
		CGFloat(name.bands.lowerBound) * Self.outlineIndent
	}

	/// The band under a point across the strip.
	public func band(_ axis: ViewLayout.Axis, at location: CGPoint) -> Int {
		let edges = axis == .rows ? rowBandEdges : columnBandEdges
		let position = axis == .rows ? location.x : location.y
		return max(0, Self.lastIndex(in: edges) { $0 <= position })
	}

	public func cellRect(row: Int, column: Int) -> CGRect {
		CGRect(x: columnLeft(column), y: rowTop(row), width: columnWidth(column), height: rowHeight(row))
	}

	/// Lines touching the band `[offset, offset + length)` of content.
	public func visibleLines(offset: CGFloat, length: CGFloat) -> Range<Int> {
		Self.visible(edges: lineEdges, offset: offset, length: length)
	}

	/// Rows touching the band `[offset, offset + length)` of content.
	public func visibleRows(offset: CGFloat, length: CGFloat) -> Range<Int> {
		let lines = visibleLines(offset: offset, length: length)
		guard let outline else {
			return lines
		}
		// Rows whose lines fall in the visible lines.
		let first = Self.firstIndex(in: outline.rowLines) { $0 >= lines.lowerBound }
		let end = Self.firstIndex(in: outline.rowLines) { $0 >= lines.upperBound }
		return first..<max(first, end)
	}

	private static func firstIndex<T>(in sorted: [T], where predicate: (T) -> Bool) -> Int {
		var low = 0
		var high = sorted.count
		while low < high {
			let middle = (low + high) / 2
			if predicate(sorted[middle]) {
				high = middle
			} else {
				low = middle + 1
			}
		}
		return low
	}

	/// The last index whose element satisfies a predicate holding for a
	/// prefix of the sorted list; -1 when none does.
	private static func lastIndex(in sorted: [CGFloat], where predicate: (CGFloat) -> Bool) -> Int {
		firstIndex(in: sorted) { !predicate($0) } - 1
	}

	public func visibleColumns(offset: CGFloat, length: CGFloat) -> Range<Int> {
		Self.visible(edges: columnEdges, offset: offset, length: length)
	}

	/// Entries (between consecutive edges) touching `[offset, offset + length)`.
	private static func visible(edges: [CGFloat], offset: CGFloat, length: CGFloat) -> Range<Int> {
		let count = edges.count - 1
		let first = max(0, lastIndex(in: edges) { $0 <= offset })
		let end = min(count, firstIndex(in: edges) { $0 >= offset + length })
		return first < end ? first..<end : min(first, count)..<min(first, count)
	}

	/// The line under a point of the row area.
	public func line(at y: CGFloat) -> Int? {
		guard y >= 0, y < (lineEdges.last ?? 0) else {
			return nil
		}
		return Self.lastIndex(in: lineEdges) { $0 <= y }
	}

	/// The row under a point; `nil` past the rows and on the lines of
	/// names in the outline layout.
	public func row(at y: CGFloat) -> Int? {
		guard let line = line(at: y) else {
			return nil
		}
		guard let outline else {
			return line
		}
		if case .row(let row) = outline.lines[line] {
			return row
		}
		return nil
	}

	public func column(at x: CGFloat) -> Int? {
		guard x >= 0, x < (columnEdges.last ?? 0) else {
			return nil
		}
		return Self.lastIndex(in: columnEdges) { $0 <= x }
	}

	/// Lines of names standing on their own in the visible lines.
	public func headingLines(in lines: Range<Int>) -> [(line: Int, name: ViewLayout.HeaderName)] {
		guard let outline else {
			return []
		}
		return lines.compactMap { line in
			if case .heading(let name) = outline.lines[line] {
				return (line, name)
			}
			return nil
		}
	}

	/// The entry whose end edge (right of a column, bottom of a row) lies
	/// within reach of a position of the content; the boundary dragged to
	/// resize it.
	public func boundary(_ axis: ViewLayout.Axis, at position: CGFloat) -> Int? {
		let edges: [CGFloat]
		switch axis {
		case .columns:
			edges = columnEdges
		case .rows:
			guard outline == nil else {
				return nil
			}
			edges = lineEdges
		}
		guard edges.count > 1 else {
			return nil
		}
		let index = Self.firstIndex(in: edges) { $0 >= position - Self.resizeReach }
		guard index > 0, index < edges.count, abs(edges[index] - position) <= Self.resizeReach else {
			return nil
		}
		return index - 1
	}

	/// The band whose end edge across the strip lies within reach.
	public func bandBoundary(_ axis: ViewLayout.Axis, at position: CGFloat) -> Int? {
		let edges = axis == .rows ? rowBandEdges : columnBandEdges
		guard axis == .columns || outline == nil else {
			return nil
		}
		for index in edges.indices.dropFirst() where abs(edges[index] - position) <= Self.resizeReach {
			return index - 1
		}
		return nil
	}
}

/// Colors of the grid, from system styles so they follow light and dark
/// appearance and increased contrast.
public enum GridStyle {
	/// Lines of the cells and names: contrast with the background of at
	/// least 1.5:1, and 3:1 with increased contrast.
	public static let gridLine = Color.secondary.opacity(0.42)
	public static let gridLineIncreased = Color.secondary.opacity(0.85)

	public static func gridLine(_ contrast: ColorSchemeContrast) -> Color {
		contrast == .increased ? gridLineIncreased : gridLine
	}
	public static let headerFill = Color.secondary.opacity(0.08)
	/// Selection colors; without the keyboard focus a selection is gray, as
	/// in system lists, so only the focused pane looks active.
	public static func selectionFill(emphasized: Bool, contrast: ColorSchemeContrast = .standard) -> Color {
		let opacity = contrast == .increased ? 0.32 : 0.18
		return emphasized ? Color.accentColor.opacity(opacity) : Color.secondary.opacity(opacity)
	}

	public static func selectionBorder(emphasized: Bool) -> Color {
		emphasized ? Color.accentColor : Color.secondary
	}

	/// Drop line of a dragged tile and the frame of a text field.
	public static let accentLine = Color.accentColor
	/// Names narrowing a refined item selection.
	public static let refiningFill = Color.orange.opacity(0.22)
	/// Lines of the worksheet grid past the cells.
	public static let worksheetGridLine = Color.secondary.opacity(0.12)
	/// Names of items about to be added.
	public static let previewText = Color.secondary
	/// The dotted line where the members of a collapsed group are hidden.
	public static let itemMarker = Color.secondary
	public static let tileFill = Color.secondary.opacity(0.15)
	/// Line between the page area and the column area of the tile strip.
	public static let areaDivider = Color.secondary.opacity(0.5)

	/// The marking color until the settings choose another.
	public static let markColor = Color.green

	/// Marking: cells or formulas a formula computes in the dark tint, those
	/// it covers without computing in the light one; under the selection.
	public static func markFill(_ mark: FormulaMark, color: Color = markColor) -> Color {
		color.opacity(mark == .computes ? 0.35 : 0.15)
	}
}
