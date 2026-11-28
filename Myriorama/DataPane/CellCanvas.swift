// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import MyrioramaCore
import MyrioramaDrawing
import os
import SwiftUI

/// Draws the visible cells only, so the cost does not grow with the size of
/// the worksheet. The canvas has the size of the viewport and is shifted by
/// the scroll offset; the scroll view in front of it only takes input.
struct CellCanvas: View {
	let worksheet: Worksheet
	/// Values calculated by formulas; an entered value covers one.
	let results: [CellKey: CellValue]
	let layout: ViewLayout
	let metrics: GridMetrics
	let selection: Selection
	let coverage: SelectionCoverage
	let marking: CellMarking?
	let scroll: GridScrollState
	let locale: Locale
	let textCache: DisplayTextCache
	/// The styles the view shows.
	let styles: StyleSet
	@AppStorage(SettingsKey.showWorksheetGrid) private var showWorksheetGrid = false
	@AppStorage(SettingsKey.markColor) private var markColor = ""
	@Environment(\.selectionEmphasized) private var emphasized
	@Environment(\.colorSchemeContrast) private var contrast

	var body: some View {
		let offset = scroll.offset
		let drawing = CellDrawing(
			worksheet: worksheet, results: results, layout: layout, metrics: metrics, selection: selection, coverage: coverage,
			mark: marking?.mark, locale: locale, textCache: textCache, styles: styles,
			emphasized: emphasized, contrast: contrast, showWorksheetGrid: showWorksheetGrid, markColor: AppSettings.markColor(markColor)
		)
		Canvas(opaque: false, rendersAsynchronously: false) { context, size in
			let interval = Signposts.signposter.beginInterval("DrawCells")
			defer {
				Signposts.signposter.endInterval("DrawCells", interval)
			}
			drawing.draw(in: &context, size: size, offset: offset)
		}
	}
}

extension EnvironmentValues {
	/// Whether selections below are drawn as active: their pane has the
	/// keyboard focus.
	@Entry var selectionEmphasized = true
}

/// Where printed pages end, over the cells: dotted lines for breaks of the
/// pagination, dashed ones for breaks set by hand.
struct PageBreakLines: View {
	let breaks: (columns: [Int: Bool], lines: [Int: Bool])
	let metrics: GridMetrics
	let scroll: GridScrollState
	@Environment(\.colorSchemeContrast) private var contrast

	var body: some View {
		let offset = scroll.offset
		let color = contrast == .increased ? Color.primary : Color.secondary
		Canvas(opaque: false, rendersAsynchronously: false) { context, size in
			let bottom = min(metrics.contentSize.height - offset.y, size.height)
			let right = min(metrics.contentSize.width - offset.x, size.width)
			for (column, manual) in breaks.columns {
				let x = metrics.columnLeft(column + 1) - offset.x
				guard x >= 0, x <= size.width else {
					continue
				}
				var path = Path()
				path.move(to: CGPoint(x: x, y: max(-offset.y, 0)))
				path.addLine(to: CGPoint(x: x, y: bottom))
				context.stroke(path, with: .color(color), style: Self.style(manual: manual))
			}
			for (line, manual) in breaks.lines {
				let y = metrics.lineTop(line + 1) - offset.y
				guard y >= 0, y <= size.height else {
					continue
				}
				var path = Path()
				path.move(to: CGPoint(x: max(-offset.x, 0), y: y))
				path.addLine(to: CGPoint(x: right, y: y))
				context.stroke(path, with: .color(color), style: Self.style(manual: manual))
			}
		}
		.allowsHitTesting(false)
		.accessibilityHidden(true)
	}

	private static func style(manual: Bool) -> StrokeStyle {
		manual ? StrokeStyle(lineWidth: 1, dash: [6, 3]) : StrokeStyle(lineWidth: 1, dash: [1, 2])
	}
}
