// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import MyrioramaCore
import MyrioramaDrawing
import SwiftUI

/// Covers the last rows and columns that a drag back into the cells would
/// remove, with their names, so the table looks cut where it will end. The
/// strips of names keep their own background past the cut, and the tiles
/// above and below the grid stay. Like the editor it reads the scroll
/// position itself.
struct GridRemoveOverlay: View {
	let removal: GridRemovePreview
	let metrics: GridMetrics
	let scroll: GridScrollState

	var body: some View {
		GeometryReader { pane in
			let origin = CGPoint(x: metrics.rowHeaderWidth, y: metrics.tileStripHeight + metrics.columnHeaderHeight)
			let offset = scroll.offset
			// The strip of row tiles under the cells.
			let bottom = pane.size.height - metrics.tileStripHeight
			ZStack(alignment: .topLeading) {
				if removal.rows > 0 {
					let top = max(origin.y, origin.y + metrics.rowTop(metrics.rowCount - removal.rows) - offset.y)
					let height = max(0, bottom - top)
					cover(width: origin.x, height: height, names: true)
						.offset(y: top)
					cover(width: max(0, pane.size.width - origin.x), height: height, names: false)
						.offset(x: origin.x, y: top)
				}
				if removal.columns > 0 {
					let left = max(origin.x, origin.x + metrics.columnLeft(metrics.columnCount - removal.columns) - offset.x)
					let width = max(0, pane.size.width - left)
					cover(width: width, height: metrics.columnHeaderHeight, names: true)
						.offset(x: left, y: metrics.tileStripHeight)
					cover(width: width, height: max(0, bottom - origin.y), names: false)
						.offset(x: left, y: origin.y)
				}
			}
		}
		.allowsHitTesting(false)
		.accessibilityHidden(true)
	}

	/// The background of the pane, with that of the names over a strip.
	private func cover(width: CGFloat, height: CGFloat, names: Bool) -> some View {
		Rectangle()
			.fill(.background)
			.overlay(names ? GridStyle.headerFill : .clear)
			.frame(width: width, height: height)
	}
}

/// Outlines the cells a drag in the worksheet grid would add, so the table
/// looks grown even where the worksheet grid is hidden.
struct GridAddOverlay: View {
	let rows: Int
	let columns: Int
	let metrics: GridMetrics
	let scroll: GridScrollState
	@Environment(\.colorSchemeContrast) private var contrast

	var body: some View {
		let origin = CGPoint(x: metrics.rowHeaderWidth, y: metrics.tileStripHeight + metrics.columnHeaderHeight)
		let offset = scroll.offset
		let metrics = metrics
		let rows = rows
		let columns = columns
		let line = GridStyle.gridLine(contrast)
		Canvas { context, size in
			context.translateBy(x: -offset.x, y: -offset.y)
			var path = Path()
			// Only the visible part: the cells may be many.
			let visibleRows = metrics.visibleRows(offset: offset.y, length: size.height)
			let visibleColumns = metrics.visibleColumns(offset: offset.x, length: size.width)
			let rowRange = visibleRows.lowerBound..<min(metrics.rowCount + rows, visibleRows.upperBound + rows)
			let columnRange = visibleColumns.lowerBound..<min(metrics.columnCount + columns, visibleColumns.upperBound + columns)
			for row in rowRange {
				for column in columnRange where row >= metrics.rowCount || column >= metrics.columnCount {
					let top = metrics.rowTop(row)
					let left = metrics.columnLeft(column)
					path.addRect(CGRect(x: left, y: top, width: metrics.columnLeft(column + 1) - left, height: metrics.rowTop(row + 1) - top))
				}
			}
			context.stroke(path, with: .color(line), lineWidth: 0.5)
		}
		.frame(width: max(0, scroll.viewport.width), height: max(0, scroll.viewport.height))
		.offset(x: origin.x, y: origin.y)
		.allowsHitTesting(false)
		.accessibilityHidden(true)
	}
}

/// Places the editor over the cell or item name being typed into. It reads
/// the scroll position itself, so the data pane does not follow every
/// scrolled frame.
struct EditorOverlay: View {
	@Bindable var session: WorksheetSession
	let layout: ViewLayout
	let metrics: GridMetrics
	let scroll: GridScrollState

	var body: some View {
		if let editor = session.editor, let rect = frame(of: editor.target, offset: scroll.offset) {
			CellEditor(session: session)
				.frame(width: max(rect.width, metrics.defaultColumnWidth * 2), height: rect.height)
				.offset(x: rect.minX, y: rect.minY)
		}
	}

	/// Rectangle of the target in data pane coordinates.
	private func frame(of target: EditorState.Target, offset: CGPoint) -> CGRect? {
		let cellsOrigin = CGPoint(x: metrics.rowHeaderWidth, y: metrics.tileStripHeight + metrics.columnHeaderHeight)
		switch target {
		case .cell(let key):
			guard let (row, column) = layout.position(of: key) else {
				return nil
			}
			return metrics.cellRect(row: row, column: column).offsetBy(dx: cellsOrigin.x - offset.x, dy: cellsOrigin.y - offset.y)
		case .item(let category, let item, let occurrence):
			guard let (axis, level) = layout.level(of: category),
				let name = layout.headerName(axis, band: layout.bands(axis, level: level).upperBound, entry: occurrence), name.member == .item(item)
			else {
				return nil
			}
			return place(axis, name: name, offset: offset, cellsOrigin: cellsOrigin)
		case .group(let category, let group, let occurrence):
			guard let (axis, _) = layout.level(of: category), let name = layout.groupHeader(group, in: category, entry: occurrence) else {
				return nil
			}
			return place(axis, name: name, offset: offset, cellsOrigin: cellsOrigin)
		case .category:
			// Category names are edited in their tile.
			return nil
		}
	}

	/// The editor covers the first row or column of a name.
	private func place(_ axis: ViewLayout.Axis, name: ViewLayout.HeaderName, offset: CGPoint, cellsOrigin: CGPoint) -> CGRect {
		let along = axis == .rows ? offset.y : offset.x
		let header = axis == .rows && metrics.outline != nil
			? metrics.headerRect(axis, name: name, offset: along)
			: metrics.headerRect(axis, bands: name.bands, start: name.start, count: 1, offset: along)
		switch axis {
		case .rows:
			return header.offsetBy(dx: 0, dy: cellsOrigin.y)
		case .columns:
			return header.offsetBy(dx: cellsOrigin.x, dy: metrics.tileStripHeight)
		}
	}
}
