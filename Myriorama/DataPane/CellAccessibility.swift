// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import MyrioramaCore
import MyrioramaDrawing
import SwiftUI

/// Accessibility elements for the visible cells: the cell name as label and
/// the shown text as value. They are invisible views in the scrolled content
/// (synthetic `accessibilityChildren` got wrong frames), rebuilt only when
/// their key changes (see `DeferredAccessibility`).
struct CellAccessibility: View, Equatable {
	struct Key: Equatable {
		var rows: Range<Int>
		var columns: Range<Int>
		var selection: Selection
		/// Document revision; equal revisions mean equal cell contents.
		var revision: Int
		/// Shown page: changing it changes the cells without an edit.
		var pages: [ItemID]
		/// The formula whose cells are marked.
		var marked: FormulaID?
	}

	let worksheet: Worksheet
	let results: [CellKey: CellValue]
	let layout: ViewLayout
	let metrics: GridMetrics
	let coverage: SelectionCoverage
	let marking: CellMarking?
	let key: Key
	let locale: Locale
	/// The styles the view shows: values are read out in their formats.
	let styles: StyleSet
	/// Actions do not take part in the comparison: they act on the session,
	/// which does not change while the view exists.
	let onSelect: (CellKey) -> Void
	let onEdit: (CellKey) -> Void

	nonisolated static func == (lhs: CellAccessibility, rhs: CellAccessibility) -> Bool {
		MainActor.assumeIsolated {
			lhs.key == rhs.key
		}
	}

	var body: some View {
		let resolver = StyleResolver(set: styles, worksheet: worksheet)
		let formatter = ValueFormatter(locale: locale)
		ZStack(alignment: .topLeading) {
			ForEach(key.rows, id: \.self) { row in
				ForEach(key.columns, id: \.self) { column in
					let cell = layout.cellKey(row: row, column: column)
					let value = (worksheet.cells[cell] ?? results[cell]).map { value in
						if case .number(let number) = value {
							return formatter.text(for: number, format: resolver.style(for: cell).format ?? .general)
						}
						return CellEntry.displayText(for: value, locale: locale)
					} ?? ""
					Color.clear
						.frame(width: metrics.columnWidth(column), height: metrics.rowHeight(row))
						.accessibilityElement()
						.accessibilityLabel(Text(verbatim: worksheet.cellName(cell)))
						.accessibilityValue(Text(verbatim: value))
						.accessibilityCustomContent(Text(Strings.markedHeading), markText(cell), importance: .high)
						.accessibilityAddTraits(coverage.coversCell(row: row, column: column) ? [.isStaticText, .isSelected] : .isStaticText)
						.accessibilityIdentifier("cell:" + worksheet.cellName(cell))
						.accessibilityAction {
							onSelect(cell)
						}
						.accessibilityAction(named: Text(Strings.editAction)) {
							onSelect(cell)
							onEdit(cell)
						}
						.position(x: metrics.columnLeft(column) + metrics.columnWidth(column) / 2, y: metrics.rowTop(row) + metrics.rowHeight(row) / 2)
				}
			}
		}
		.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
	}

	private func markText(_ cell: CellKey) -> Text {
		switch marking?.mark(cell) {
		case .computes:
			Text(Strings.markComputes)
		case .covered:
			Text(Strings.markCovered)
		case nil:
			Text(verbatim: "")
		}
	}
}

/// Reads the scroll position for the cell accessibility elements, so that
/// only this small view, not the data pane, follows every scrolled frame.
struct CellAccessibilityLayer: View {
	let worksheet: Worksheet
	let results: [CellKey: CellValue]
	let layout: ViewLayout
	let metrics: GridMetrics
	let selection: Selection
	let coverage: SelectionCoverage
	let marking: CellMarking?
	let revision: Int
	let locale: Locale
	let styles: StyleSet
	let scroll: GridScrollState
	let onSelect: (CellKey) -> Void
	let onEdit: (CellKey) -> Void

	var body: some View {
		let wanted = CellAccessibility.Key(
			rows: metrics.visibleRows(offset: scroll.offset.y, length: scroll.viewport.height),
			columns: metrics.visibleColumns(offset: scroll.offset.x, length: scroll.viewport.width),
			selection: selection,
			revision: revision,
			pages: layout.pages,
			marked: marking?.formula
		)
		DeferredAccessibility(wanted: wanted, scroll: scroll) { key in
			CellAccessibility(worksheet: worksheet, results: results, layout: layout, metrics: metrics, coverage: coverage, marking: marking, key: key, locale: locale, styles: styles, onSelect: onSelect, onEdit: onEdit)
				.equatable()
		}
	}
}

/// The formula whose cells are marked in the grid: the cells it computes
/// in a dark tint, those of its region covered by another formula or an
/// entered value in a light one.
struct CellMarking {
	let formula: FormulaID
	let mark: (CellKey) -> FormulaMark?
}
