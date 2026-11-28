// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import MyrioramaCore
import SwiftUI

/// Draws the cells of a view in a canvas: fills, marking and selection
/// tints, values with their formats and styles, and lines. Only the cells
/// in the drawn size are drawn, so the cost does not grow with the size of
/// the worksheet. The data pane, hotviews and Quick Look pictures share it.
public struct CellDrawing {
	public let worksheet: Worksheet
	/// Values calculated by formulas; an entered value covers one.
	public let results: [CellKey: CellValue]
	public let layout: ViewLayout
	public let metrics: GridMetrics
	public let selection: Selection
	public let coverage: SelectionCoverage
	/// Marking of a formula's cells; `nil` when nothing is marked.
	public let mark: ((CellKey) -> FormulaMark?)?
	/// The color the marking tints come from.
	public let markColor: Color
	public let locale: Locale
	public let textCache: DisplayTextCache
	/// The styles the view shows.
	public let styles: StyleSet
	/// Whether the selection is drawn as active.
	public let emphasized: Bool
	public let contrast: ColorSchemeContrast
	/// Whether the worksheet grid past the cells is drawn, when the view shows it.
	public let showWorksheetGrid: Bool
	/// Whether the active cell of a cell selection gets its frame.
	public let showsActiveCell: Bool

	public init(
		worksheet: Worksheet, results: [CellKey: CellValue], layout: ViewLayout, metrics: GridMetrics, selection: Selection, coverage: SelectionCoverage,
		mark: ((CellKey) -> FormulaMark?)?, locale: Locale, textCache: DisplayTextCache, styles: StyleSet,
		emphasized: Bool, contrast: ColorSchemeContrast, showWorksheetGrid: Bool, showsActiveCell: Bool = true, markColor: Color = GridStyle.markColor
	) {
		self.worksheet = worksheet
		self.results = results
		self.layout = layout
		self.metrics = metrics
		self.selection = selection
		self.coverage = coverage
		self.mark = mark
		self.markColor = markColor
		self.locale = locale
		self.textCache = textCache
		self.styles = styles
		self.emphasized = emphasized
		self.contrast = contrast
		self.showWorksheetGrid = showWorksheetGrid
		self.showsActiveCell = showsActiveCell
	}

	public func draw(in context: inout GraphicsContext, size: CGSize, offset: CGPoint) {
		let rows = metrics.visibleRows(offset: offset.y, length: size.height)
		let columns = metrics.visibleColumns(offset: offset.x, length: size.width)
		context.translateBy(x: -offset.x, y: -offset.y)

		let visibleLines = metrics.visibleLines(offset: offset.y, length: size.height)
		let right = metrics.columnLeft(columns.upperBound)
		let left = metrics.columnLeft(columns.lowerBound)
		// Lines of names in the outline layout have no cells.
		for heading in metrics.headingLines(in: visibleLines) {
			let rect = CGRect(x: left, y: metrics.lineTop(heading.line), width: right - left, height: metrics.lineHeight(heading.line))
			context.fill(Path(rect), with: .color(GridStyle.headerFill))
		}

		let gridStyles = GridStyles(set: styles, worksheet: worksheet, layout: layout)
		// Styles of the visible cells, row by row; text reaching into
		// neighbours needs the cells a few columns outside the view too.
		let reach = 8
		let textColumns = max(0, columns.lowerBound - reach)..<min(metrics.columnCount, columns.upperBound + reach)
		let hasRules = !styles.cellRules.isEmpty
		let rowCells = rows.map { row in
			var cells: [Int: (style: Style, value: CellValue?)] = [:]
			for column in textColumns {
				let key = layout.cellKey(row: row, column: column)
				let value = worksheet.cells[key] ?? results[key]
				// Only cells with a value are drawn; fills need the styles
				// of the others when there are rules.
				if value != nil || (hasRules && columns.contains(column)) {
					cells[column] = (gridStyles.style(row: row, column: column), value)
				}
			}
			return cells
		}
		// Without rules every cell has the defaults: no fill or pattern.
		if !styles.cellRules.isEmpty {
			for (row, cells) in zip(rows, rowCells) {
				for column in columns {
					if let cell = cells[column] {
						StyleDrawing.fill(metrics.cellRect(row: row, column: column), style: cell.style, in: &context)
					}
				}
			}
		}

		// Marking and the selection tint the fills, under the text.
		if let markOf = mark {
			for row in rows {
				for column in columns {
					guard let mark = markOf(layout.cellKey(row: row, column: column)) else {
						continue
					}
					context.fill(Path(metrics.cellRect(row: row, column: column)), with: .color(GridStyle.markFill(mark, color: markColor)))
				}
			}
		}
		// The active cell has no tint, only its frame: its text reads as it
		// is, and the frame alone marks where typing goes.
		var activePosition: (row: Int, column: Int)?
		if case .cells(let active, _) = selection {
			activePosition = layout.position(of: active)
		}
		for row in rows {
			for column in columns where coverage.coversCell(row: row, column: column) && !(activePosition?.row == row && activePosition?.column == column) {
				context.fill(Path(metrics.cellRect(row: row, column: column)), with: .color(GridStyle.selectionFill(emphasized: emphasized, contrast: contrast)))
			}
		}

		for (row, cells) in zip(rows, rowCells) {
			for column in textColumns {
				guard let cell = cells[column], let value = cell.value else {
					continue
				}
				drawValue(value, style: cell.style, row: row, column: column, isEmpty: { cells[$0]?.value.map(Self.showsNothing) ?? true }, visible: columns, context: &context)
			}
		}

		drawLines(rows: rows, columns: columns, styles: gridStyles, context: &context)
		// Hiding the grid keeps dragging there: the pointer still shows where it adds items.
		if showWorksheetGrid, metrics.showsWorksheetGrid {
			drawWorksheetGrid(in: &context, visible: CGRect(origin: offset, size: size))
		}

		if showsActiveCell, case .cells(let active, _) = selection, let (row, column) = layout.position(of: active) {
			let rect = metrics.cellRect(row: row, column: column).insetBy(dx: 1, dy: 1)
			context.stroke(Path(rect), with: .color(GridStyle.selectionBorder(emphasized: emphasized)), lineWidth: 2)
		}
	}

	private static func showsNothing(_ value: CellValue) -> Bool {
		value == .blank || value == .text("")
	}

	/// Grid lines at the right and bottom edges of the visible cells: the
	/// line of the cell, else of its item or level, else for all, else the
	/// default; then the view border at the outer edges.
	private func drawLines(rows: Range<Int>, columns: Range<Int>, styles gridStyles: GridStyles, context: inout GraphicsContext) {
		let fallback: LineSpec? = metrics.showsCellGridLines ? LineSpec(style: .thin) : nil
		let columnLines = EntryLines(styles: styles, layout: layout, axis: .columns, fallback: fallback)
		let rowLines = EntryLines(styles: styles, layout: layout, axis: .rows, fallback: fallback)
		let rightLines = Dictionary(uniqueKeysWithValues: columns.map { ($0, columnLines.line(after: $0)) })
		var edges = StyleDrawing.Edges()
		let left = metrics.columnLeft(columns.lowerBound)
		let right = metrics.columnLeft(columns.upperBound)
		let top = metrics.rowTop(rows.lowerBound)
		let bottom = metrics.rowTop(rows.upperBound)
		guard !rows.isEmpty, !columns.isEmpty else {
			return
		}
		let hasOwnLines = styles.cellRules.contains { $0.style.line != nil }
		// Each edge is drawn as runs of one line over neighbouring cells:
		// without lines of single cells one segment per column and per row,
		// as stroking cell by cell costs a frame on a slow machine.
		func own(_ row: Int, _ column: Int) -> LineSpec? {
			hasOwnLines ? gridStyles.style(row: row, column: column).line : nil
		}
		for column in columns {
			let x = metrics.columnLeft(column + 1)
			let base = rightLines[column] ?? nil
			guard hasOwnLines else {
				if let base {
					edges.vertical(x: x, from: top, to: bottom, line: base)
				}
				continue
			}
			var runStart = rows.lowerBound
			var runLine = own(runStart, column) ?? base
			for row in rows.dropFirst() {
				let line = own(row, column) ?? base
				if line != runLine {
					if let runLine {
						edges.vertical(x: x, from: metrics.rowTop(runStart), to: metrics.rowTop(row), line: runLine)
					}
					runStart = row
					runLine = line
				}
			}
			if let runLine {
				edges.vertical(x: x, from: metrics.rowTop(runStart), to: bottom, line: runLine)
			}
		}
		for row in rows {
			// The row's own bottom: in the outline layout a line of names may
			// follow it.
			let y = metrics.rowTop(row) + metrics.rowHeight(row)
			let base = rowLines.line(after: row)
			guard hasOwnLines else {
				if let base {
					edges.horizontal(y: y, from: left, to: right, line: base)
				}
				continue
			}
			var runStart = columns.lowerBound
			var runLine = own(row, runStart) ?? base
			for column in columns.dropFirst() {
				let line = own(row, column) ?? base
				if line != runLine {
					if let runLine {
						edges.horizontal(y: y, from: metrics.columnLeft(runStart), to: metrics.columnLeft(column), line: runLine)
					}
					runStart = column
					runLine = line
				}
			}
			if let runLine {
				edges.horizontal(y: y, from: metrics.columnLeft(runStart), to: right, line: runLine)
			}
		}
		// Lines of names in the outline layout end with a line too.
		if let line = fallback {
			for heading in metrics.headingLines(in: metrics.line(ofRow: rows.lowerBound)..<(metrics.line(ofRow: rows.upperBound - 1) + 1)) {
				edges.horizontal(y: metrics.lineTop(heading.line + 1), from: left, to: right, line: line)
			}
		}
		// The left edge of the first column.
		if columns.lowerBound == 0, let line = fallback, !rows.isEmpty {
			edges.vertical(x: left, from: top, to: bottom, line: line)
		}
		if rows.lowerBound == 0, let line = fallback, !columns.isEmpty {
			edges.horizontal(y: 0, from: left, to: metrics.columnLeft(columns.upperBound), line: line)
		}
		// In the window the view border shows its bottom and right edges.
		let cells = metrics.contentSize
		if let line = styles.lines.topBottom {
			edges.horizontal(y: cells.height, from: 0, to: cells.width, line: line)
		}
		if let line = styles.lines.leftRight {
			edges.vertical(x: cells.width, from: 0, to: cells.height, line: line)
		}
		edges.stroke(in: &context, gridColor: GridStyle.gridLine(contrast))
	}

	/// Light lines past the last row and column, where dragging adds items.
	private func drawWorksheetGrid(in context: inout GraphicsContext, visible: CGRect) {
		let cells = metrics.contentSize
		guard visible.maxX > cells.width || visible.maxY > cells.height else {
			return
		}
		// The lines continue the boundaries of the existing columns down and
		// of the existing rows to the right, framing the items; past the
		// cells only the part outside them is drawn.
		var lines = Path()
		var column = max(0, metrics.visibleColumns(offset: visible.minX, length: 1).lowerBound)
		var x = metrics.columnLeft(column)
		while x <= visible.maxX {
			lines.move(to: CGPoint(x: x, y: visible.minY))
			lines.addLine(to: CGPoint(x: x, y: visible.maxY))
			column += 1
			x = metrics.columnLeft(column)
		}
		var line = max(0, metrics.visibleLines(offset: visible.minY, length: 1).lowerBound)
		var y = metrics.lineTop(line)
		while y <= visible.maxY {
			lines.move(to: CGPoint(x: visible.minX, y: y))
			lines.addLine(to: CGPoint(x: visible.maxX, y: y))
			line += 1
			y = metrics.lineTop(line)
		}
		var clip = Path(visible)
		clip.addRect(CGRect(origin: .zero, size: cells))
		context.drawLayer { layer in
			layer.clip(to: clip, style: FillStyle(eoFill: true))
			layer.stroke(lines, with: .color(GridStyle.worksheetGridLine), lineWidth: 1)
		}
	}

	/// Draws a value in its cell. Numbers stay in the cell (with fewer
	/// digits or stars when too wide); text wraps when the row holds two
	/// lines, else reaches into empty neighbours in the direction of its
	/// alignment, and is clipped where they end.
	private func drawValue(_ value: CellValue, style: Style, row: Int, column: Int, isEmpty: (Int) -> Bool, visible: Range<Int>, context: inout GraphicsContext) {
		let rect = metrics.cellRect(row: row, column: column)
		let room = rect.width - 2 * GridMetrics.textMargin
		let fontSize = CGFloat(style.fontSize ?? styles.font.size)
		let isNumber: Bool
		if case .number = value {
			isNumber = true
		} else {
			isNumber = false
		}
		let alignment: CellAlignment = style.alignment == .smart || style.alignment == nil ? (isNumber ? .right : .left) : style.alignment!
		// Cells outside the view matter only for text reaching into it:
		// numbers never do, and text only toward its side and as far as a
		// generous estimate (no character wider than the font size) goes.
		if !visible.contains(column) {
			guard case .text(let string) = value else {
				return
			}
			let reach = CGFloat(string.count) * fontSize
			let towardRight = alignment != .right
			if column < visible.lowerBound ? (!towardRight || rect.minX + reach < metrics.columnLeft(visible.lowerBound)) : (towardRight || rect.maxX - reach > metrics.columnLeft(visible.upperBound)) {
				return
			}
		}
		let text: String
		if case .number(let number) = value {
			let digitWidth = textCache.digitWidth(fontSize: fontSize, bold: style.bold == true) {
				context.resolve(StyleDrawing.text("0", style: style, fallback: styles.font)).measure(in: CGSize(width: CGFloat.infinity, height: rect.height)).width
			}
			// Digits share one width; a separator or sign is no wider.
			text = textCache.text(for: number, format: style.format ?? .general, locale: locale, maxCharacters: Int((room / max(digitWidth, 1)).rounded(.down)))
		} else {
			text = textCache.text(for: value, locale: locale)
		}
		var resolved = context.resolve(StyleDrawing.text(text, style: style, fallback: styles.font))
		if isNumber, style.format != nil, style.format != .general, resolved.measure(in: CGSize(width: CGFloat.infinity, height: rect.height)).width > room {
			// A number in a fixed format that does not fit shows stars.
			resolved = context.resolve(StyleDrawing.text(ValueFormatter.stars, style: style, fallback: styles.font))
		}
		let lineHeight = fontSize * 1.25
		if !isNumber, rect.height >= 2 * lineHeight {
			// A tall row wraps the text inside the cell.
			guard visible.contains(column) else {
				return
			}
			context.drawLayer { layer in
				layer.clip(to: Path(rect))
				let inner = rect.insetBy(dx: GridMetrics.textMargin, dy: 1)
				// Drawn into the rectangle, the text wraps by words. Text
				// resolved in a canvas has no alignment of its lines, so
				// wrapped text stands at the left.
				layer.draw(resolved, in: inner)
			}
			return
		}
		var area = rect
		// Numbers are fitted already; text is measured only when a generous
		// estimate (no character wider than the font size) says it might
		// not fit, as measuring costs about as much as drawing.
		let fitsSurely = isNumber || CGFloat(text.count) * fontSize <= room
		let width = fitsSurely ? 0 : resolved.measure(in: CGSize(width: CGFloat.infinity, height: rect.height)).width
		if !isNumber, width > room {
			// Reach into empty shown neighbours on the side the text runs to.
			var needed = width - room
			var leftColumn = column
			var rightColumn = column
			let towardRight = alignment != .right
			let towardLeft = alignment != .left
			while needed > 0 {
				var grew = false
				if towardRight, rightColumn + 1 < metrics.columnCount, isEmpty(rightColumn + 1) {
					rightColumn += 1
					needed -= metrics.columnWidth(rightColumn) * (towardLeft ? 0.5 : 1)
					grew = true
				}
				if towardLeft, leftColumn > 0, isEmpty(leftColumn - 1) {
					leftColumn -= 1
					needed -= metrics.columnWidth(leftColumn) * (towardRight ? 0.5 : 1)
					grew = true
				}
				if !grew {
					break
				}
			}
			area = CGRect(x: metrics.columnLeft(leftColumn), y: rect.minY, width: metrics.columnLeft(rightColumn + 1) - metrics.columnLeft(leftColumn), height: rect.height)
		}
		guard area.maxX >= metrics.columnLeft(visible.lowerBound), area.minX <= metrics.columnLeft(visible.upperBound) else {
			return
		}
		let anchor: UnitPoint
		let point: CGPoint
		switch alignment {
		case .right:
			anchor = .trailing
			point = CGPoint(x: rect.maxX - GridMetrics.textMargin, y: rect.midY)
		case .center:
			anchor = .center
			point = CGPoint(x: rect.midX, y: rect.midY)
		default:
			anchor = .leading
			point = CGPoint(x: rect.minX + GridMetrics.textMargin, y: rect.midY)
		}
		if width <= room {
			context.draw(resolved, at: point, anchor: anchor)
		} else {
			context.drawLayer { layer in
				layer.clip(to: Path(area))
				layer.draw(resolved, at: point, anchor: anchor)
			}
		}
	}
}
