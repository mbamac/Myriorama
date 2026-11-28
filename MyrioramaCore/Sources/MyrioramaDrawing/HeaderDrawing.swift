// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import MyrioramaCore
import SwiftUI

/// Draws the item names of the row or column area in a canvas of the
/// strip: one level per category, outermost first, an outer name covering
/// the names inside it, with fills, selection tints, markers and lines. The
/// data pane, hotviews and Quick Look pictures share it.
public struct HeaderDrawing {
	public let axis: ViewLayout.Axis
	public let worksheet: Worksheet
	public let layout: ViewLayout
	public let metrics: GridMetrics
	/// The styles the view shows.
	public let styles: StyleSet
	public let selection: Selection
	public let coverage: SelectionCoverage
	/// Names of items a drag in the worksheet grid would add.
	public let preview: [String]
	/// Whether the selection is drawn as active.
	public let emphasized: Bool
	public let contrast: ColorSchemeContrast
	/// Whether the active name of an item selection gets its frame.
	public let showsActiveName: Bool

	public init(
		axis: ViewLayout.Axis, worksheet: Worksheet, layout: ViewLayout, metrics: GridMetrics, styles: StyleSet, selection: Selection, coverage: SelectionCoverage,
		preview: [String] = [], emphasized: Bool, contrast: ColorSchemeContrast, showsActiveName: Bool = true
	) {
		self.axis = axis
		self.worksheet = worksheet
		self.layout = layout
		self.metrics = metrics
		self.styles = styles
		self.selection = selection
		self.coverage = coverage
		self.preview = preview
		self.emphasized = emphasized
		self.contrast = contrast
		self.showsActiveName = showsActiveName
	}

	/// Entries of the axis whose names show in `[offset, offset + length)`.
	public func range(offset: CGFloat, length: CGFloat) -> Range<Int> {
		switch axis {
		case .rows:
			// In the outline layout names stand on lines above their rows;
			// the row after the visible ones brings those of the last lines.
			let rows = metrics.visibleRows(offset: offset, length: length)
			return metrics.outline == nil ? rows : rows.lowerBound..<min(rows.upperBound + 1, metrics.rowCount)
		case .columns:
			return metrics.visibleColumns(offset: offset, length: length)
		}
	}

	/// Whether `name` is the active name of the selection: its member at the
	/// header entry where it was chosen.
	public static func isActive(_ name: ViewLayout.HeaderName, selection: Selection, layout: ViewLayout, axis: ViewLayout.Axis) -> Bool {
		guard case .items(let items) = selection, layout.categories(axis).indices.contains(name.level),
			layout.categories(axis)[name.level] == items.category
		else {
			return false
		}
		let active: Member = items.activeGroup.map { .group($0) } ?? .item(items.active)
		return name.member == active && (name.start..<(name.start + name.count)).contains(items.occurrence)
	}

	public func draw(in context: inout GraphicsContext, size: CGSize, range: Range<Int>, offset: CGFloat) {
		let categories = layout.categories(axis)
		let area: Arrangement.Area = axis == .rows ? .rows : .columns
		let resolver = StyleResolver(set: styles, worksheet: worksheet)
		var lines = Path()
		var markers = Path()
		var edges = StyleDrawing.Edges()
		var active: CGRect?
		// Names of the rows and columns of selected cells are tinted, so the
		// selection shows in the headers.
		var cellEntries: Range<Int>?
		if case .cells(let activeKey, let corner) = selection, let start = layout.position(of: activeKey), let end = layout.position(of: corner) {
			let (first, last) = axis == .rows ? (start.0, end.0) : (start.1, end.1)
			cellEntries = min(first, last)..<(max(first, last) + 1)
		}
		for name in layout.headerNames(axis, entries: range) {
			let category = worksheet.category(categories[name.level])
			let rect = metrics.headerRect(axis, name: name, offset: offset)
			let key: NameKey = switch name.member {
			case .item(let item): NameKey(item: item, area: area)
			case .group(let group): NameKey(group: group, area: area)
			}
			let style = resolver.nameStyle(key)
			StyleDrawing.fill(rect, style: style, in: &context)
			// The item's own line at the end edge of its name.
			if let line = style.line {
				switch axis {
				case .rows:
					edges.horizontal(y: rect.maxY, from: rect.minX, to: rect.maxX, line: line)
				case .columns:
					edges.vertical(x: rect.maxX, from: rect.minY, to: rect.maxY, line: line)
				}
			}
			switch coverage.mark(axis, name: name) {
			case .selected:
				context.fill(Path(rect), with: .color(GridStyle.selectionFill(emphasized: emphasized, contrast: contrast)))
			case .refining:
				context.fill(Path(rect), with: .color(GridStyle.refiningFill))
			case .none:
				if let cellEntries, cellEntries.overlaps(name.start..<(name.start + name.count)) {
					context.fill(Path(rect), with: .color(GridStyle.selectionFill(emphasized: emphasized, contrast: contrast)))
				}
			}
			if Self.isActive(name, selection: selection, layout: layout, axis: axis) {
				active = rect
			}
			lines.addRect(rect)
			// The summary of a collapsed group stands where its members are
			// hidden; a dotted line before it marks the place.
			if metrics.showsMarkers, case .item(let item) = name.member, let group = category?.item(item)?.group, layout.collapsed.contains(group), category?.group(group)?.summary == item {
				switch axis {
				case .rows:
					let y = rect.minY + Self.markerInset(atStart: rect.minY + offset == 0)
					markers.move(to: CGPoint(x: rect.minX, y: y))
					markers.addLine(to: CGPoint(x: rect.maxX, y: y))
				case .columns:
					let x = rect.minX + Self.markerInset(atStart: rect.minX + offset == 0)
					markers.move(to: CGPoint(x: x, y: rect.minY))
					markers.addLine(to: CGPoint(x: x, y: rect.maxY))
				}
			}
			drawName(category?.name(of: name.member) ?? "", in: rect, indent: metrics.outline != nil && axis == .rows ? metrics.outlineIndent(of: name) : 0, size: size, style: style, color: nil, context: &context)
		}
		if metrics.showsMarkers {
			for marker in layout.markers(axis, boundaries: range.lowerBound...range.upperBound) {
				let line = Self.markerLine(marker, axis: axis, layout: layout, metrics: metrics, offset: offset)
				markers.move(to: line.start)
				markers.addLine(to: line.end)
			}
		}
		if showsActiveName, let active {
			context.stroke(Path(active.insetBy(dx: 1, dy: 1)), with: .color(GridStyle.selectionBorder(emphasized: emphasized)), lineWidth: 2)
		}
		if let level = categories.indices.last {
			let bands = layout.bands(axis, level: level)
			let entries = layout.entries(axis).count
			for (index, name) in preview.enumerated() {
				let rect = metrics.headerRect(axis, bands: bands, start: entries + index, count: 1, offset: offset)
				lines.addRect(rect)
				drawName(name, in: rect, indent: 0, size: size, style: Style.defaults(font: styles.font), color: GridStyle.previewText, context: &context)
			}
		}
		if metrics.showsItemGridLines {
			context.stroke(lines, with: .color(GridStyle.gridLine(contrast)), lineWidth: 0.5)
		}
		// Divider lines: at the end of each band of a level, then for all.
		for (level, categoryID) in categories.enumerated() {
			let divider = styles.levelLines[LevelKey(category: categoryID, area: area)]?.divider ?? styles.lines.divider
			guard let divider else {
				continue
			}
			let end = metrics.bandEdge(axis, layout.bands(axis, level: level).upperBound + 1)
			switch axis {
			case .rows:
				edges.vertical(x: end, from: 0, to: size.height, line: divider)
			case .columns:
				edges.horizontal(y: end, from: 0, to: size.width, line: divider)
			}
		}
		edges.stroke(in: &context, gridColor: GridStyle.gridLine(contrast))
		// Round dots on the grid line: zero-length dashes with round caps.
		context.stroke(markers, with: .color(GridStyle.itemMarker), style: StrokeStyle(lineWidth: Self.markerDot, lineCap: .round, dash: [0, 5]))
	}

	/// Draws a name in the visible part of its header, so the name of an
	/// outer item stays in view while its inner rows scroll by. Smart
	/// alignment: left in rows, centred over columns.
	private func drawName(_ name: String, in rect: CGRect, indent: CGFloat, size: CGSize, style: Style, color: Color?, context: inout GraphicsContext) {
		let visible = rect.intersection(CGRect(origin: .zero, size: size))
		guard !visible.isNull else {
			return
		}
		let resolved = context.resolve(StyleDrawing.text(name, style: style, fallback: styles.font, color: color))
		let alignment = style.alignment ?? .smart
		context.drawLayer { layer in
			layer.clip(to: Path(rect))
			switch (axis, alignment) {
			case (.columns, .left):
				layer.draw(resolved, at: CGPoint(x: rect.minX + GridMetrics.textMargin + 2, y: rect.midY), anchor: .leading)
			case (_, .right):
				let lineHeight = min(rect.height, metrics.defaultRowHeight)
				let y = axis == .rows ? min(visible.minY, rect.maxY - lineHeight) + lineHeight / 2 : rect.midY
				layer.draw(resolved, at: CGPoint(x: rect.maxX - GridMetrics.textMargin - 2, y: y), anchor: .trailing)
			case (.rows, .center):
				let lineHeight = min(rect.height, metrics.defaultRowHeight)
				let y = min(visible.minY, rect.maxY - lineHeight) + lineHeight / 2
				layer.draw(resolved, at: CGPoint(x: rect.midX + indent / 2, y: y), anchor: .center)
			case (.rows, _):
				let lineHeight = min(rect.height, metrics.defaultRowHeight)
				let y = min(visible.minY, rect.maxY - lineHeight) + lineHeight / 2
				layer.draw(resolved, at: CGPoint(x: rect.minX + indent + GridMetrics.textMargin + 2, y: y), anchor: .leading)
			case (.columns, _):
				layer.draw(resolved, at: CGPoint(x: visible.midX, y: rect.midY), anchor: .center)
			}
		}
	}

	/// Diameter of the dots of a marker.
	static let markerDot: CGFloat = 3

	/// Markers stand on the grid line, but one at the start of the strip
	/// moves in by half a dot: the edge of the strip would cut its dots.
	public static func markerInset(atStart: Bool) -> CGFloat {
		atStart ? markerDot / 2 : 0
	}

	/// The line of an item marker, in strip coordinates: across the bands
	/// of its level and those inside it, at the boundary where the hidden
	/// items stand. In the outline layout it stands above the names of the
	/// shown item after it.

	public static func markerLine(_ marker: ViewLayout.ItemMarker, axis: ViewLayout.Axis, layout: ViewLayout, metrics: GridMetrics, offset: CGFloat) -> (start: CGPoint, end: CGPoint) {
		switch axis {
		case .rows:
			var top = metrics.rowTop(marker.position)
			var x = metrics.bandEdge(.rows, layout.bands(.rows, level: marker.level).lowerBound)
			if let outline = metrics.outline {
				x = CGFloat(layout.bands(.rows, level: marker.level).lowerBound) * GridMetrics.outlineIndent
				var line = metrics.line(ofRow: marker.position)
				while line > 0, case .heading(let name) = outline.lines[line - 1], name.level >= marker.level {
					line -= 1
				}
				top = metrics.lineTop(line)
			}
			let y = top - offset + markerInset(atStart: top == 0)
			return (CGPoint(x: x, y: y), CGPoint(x: metrics.rowHeaderWidth, y: y))
		case .columns:
			let left = metrics.columnLeft(marker.position)
			let x = left - offset + markerInset(atStart: left == 0)
			let y = metrics.bandEdge(.columns, layout.bands(.columns, level: marker.level).lowerBound)
			return (CGPoint(x: x, y: y), CGPoint(x: x, y: metrics.columnHeaderHeight))
		}
	}
}
