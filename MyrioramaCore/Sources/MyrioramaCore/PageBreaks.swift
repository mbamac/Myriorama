// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation

extension ViewLayout {
	/// Rows and columns of the grid after which a page break is set by
	/// hand; breaks not matching an entry of this layout are left out.
	public func breakIndices(_ breaks: [ManualBreak]) -> (rows: Set<Int>, columns: Set<Int>) {
		func indices(_ area: ManualBreak.Area, entries: [[ItemID]], categories: [CategoryID]) -> Set<Int> {
			let wanted = Set(breaks.filter { $0.area == area }.map { Set($0.items) })
			guard !wanted.isEmpty else {
				return []
			}
			var found: Set<Int> = []
			for (index, entry) in entries.enumerated() where wanted.contains(Set(zip(categories, entry).map { ItemRef(category: $0, item: $1) })) {
				found.insert(index)
			}
			return found
		}
		return (indices(.rows, entries: rows, categories: rowCategories), indices(.columns, entries: columns, categories: columnCategories))
	}

	/// The break after a row or column of the grid.
	public func manualBreak(_ area: ManualBreak.Area, entry: Int) -> ManualBreak {
		let (categories, items) = area == .rows ? (rowCategories, rows[entry]) : (columnCategories, columns[entry])
		return ManualBreak(area: area, items: zip(categories, items).map { ItemRef(category: $0, item: $1) })
	}

	/// Rows and columns the selection covers, as page break commands see
	/// it: cells cover their rows and columns, items of a row (column)
	/// category the rows (columns) holding them.
	func breakEntries(of selection: Selection?) -> (rows: [Int], columns: [Int]) {
		switch selection {
		case .cells(let active, let corner):
			guard let a = gridPosition(of: active), let b = gridPosition(of: corner) else {
				return ([], [])
			}
			return (Array(min(a.row, b.row)...max(a.row, b.row)), Array(min(a.column, b.column)...max(a.column, b.column)))
		case .items(let chosen):
			// Page categories have no level.
			guard let (axis, level) = level(of: chosen.category) else {
				return ([], [])
			}
			let items = Set(chosen.items)
			let list = entries(axis)
			let covered = list.indices.filter { items.contains(list[$0][level]) }
			return axis == .rows ? (covered, []) : ([], covered)
		case .category, nil:
			return ([], [])
		}
	}
}

extension Worksheet {
	/// `Add Page Break`: a break under the last row and after the last
	/// column the selection covers, except after the last row or column of
	/// the grid; `nil` when no new break comes.
	public func addingPageBreak(in view: SheetView, layout: ViewLayout) -> WorksheetEdit? {
		let covered = layout.breakEntries(of: view.selection)
		var breaks = view.manualBreaks
		if let row = covered.rows.max(), row < layout.rows.count - 1 {
			breaks.append(layout.manualBreak(.rows, entry: row))
		}
		if let column = covered.columns.max(), column < layout.columns.count - 1 {
			breaks.append(layout.manualBreak(.columns, entry: column))
		}
		var seen: Set<ManualBreak> = []
		breaks = breaks.filter { seen.insert($0).inserted }
		return breaks == view.manualBreaks ? nil : .setManualBreaks(view.id, breaks)
	}

	/// `Clear Page Break`: removes the breaks after the rows and columns
	/// the selection covers; `nil` when there are none.
	public func clearingPageBreak(in view: SheetView, layout: ViewLayout) -> WorksheetEdit? {
		let covered = layout.breakEntries(of: view.selection)
		let removed = Set(covered.rows.map { layout.manualBreak(.rows, entry: $0) } + covered.columns.map { layout.manualBreak(.columns, entry: $0) })
		let kept = view.manualBreaks.filter { !removed.contains($0) }
		return kept == view.manualBreaks ? nil : .setManualBreaks(view.id, kept)
	}
}
