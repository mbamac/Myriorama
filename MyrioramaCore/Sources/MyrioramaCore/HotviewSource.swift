// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation

/// What a hotview draws: the view as it shows it and the rows and columns
/// of the grid in its region.
public struct HotviewSource: Sendable {
	public let view: SheetView
	public let layout: ViewLayout
	public let rows: Range<Int>
	public let columns: Range<Int>
}

extension Worksheet {
	/// The region of a hotview made from `selection` in a view: a tile, or
	/// cells covering the whole page, give the whole view.
	public func hotviewRegion(for selection: Selection, layout: ViewLayout) -> HotviewRegion {
		switch selection {
		case .cells(let active, let corner):
			guard let a = layout.gridPosition(of: active), let b = layout.gridPosition(of: corner) else {
				return .wholeView
			}
			let rows = min(a.row, b.row)...max(a.row, b.row)
			let columns = min(a.column, b.column)...max(a.column, b.column)
			if rows == 0...max(layout.rows.count - 1, 0), columns == 0...max(layout.columns.count - 1, 0) {
				return .wholeView
			}
			return .cells(active: active, corner: corner)
		case .items(let items):
			return .items(category: items.category, items: items.items, refinements: items.refinements)
		case .category:
			return .wholeView
		}
	}

	/// What a hotview of one of this worksheet's views draws, with the view
	/// showing `pageItems`; `nil` when the view is gone. Regions whose cells
	/// or items are gone show the whole view.
	public func hotviewSource(_ hotview: Hotview, pageItems: [CategoryID: ItemID]) -> HotviewSource? {
		guard var shown = view(hotview.view) else {
			return nil
		}
		shown.pageItems = pageItems
		// Items a hotview leaves out are hidden in its copy of the view;
		// markers would show them as hidden items of the view itself.
		shown.settings.itemMarkers = false
		switch hotview.region {
		case .wholeView:
			break
		case .cells(let active, let corner):
			// The cells' own page, whatever page the view shows.
			for category in shown.pages {
				if let slot = slot(of: category), slot < active.items.count, self.category(category)?.item(active.items[slot]) != nil {
					shown.pageItems[category] = active.items[slot]
				}
			}
			let layout = ViewLayout(worksheet: self, view: shown)
			if let a = layout.gridPosition(of: active), let b = layout.gridPosition(of: corner) {
				return HotviewSource(view: shown, layout: layout, rows: min(a.row, b.row)..<(max(a.row, b.row) + 1), columns: min(a.column, b.column)..<(max(a.column, b.column) + 1))
			}
			shown.pageItems = pageItems
		case .items(let categoryID, let items, let refinements):
			let narrowed = [(categoryID, items)] + refinements.map { ($0.category, $0.items) }
			for (category, kept) in narrowed {
				leaveOut(category, keeping: kept, in: &shown)
			}
		}
		let layout = ViewLayout(worksheet: self, view: shown)
		return HotviewSource(view: shown, layout: layout, rows: 0..<layout.rows.count, columns: 0..<layout.columns.count)
	}

	/// Hides the items of `categoryID` other than `kept` in `view`; on a
	/// page, shows the first kept item instead. Nothing changes when none
	/// of the kept items is left.
	private func leaveOut(_ categoryID: CategoryID, keeping kept: [ItemID], in view: inout SheetView) {
		guard let category = category(categoryID) else {
			return
		}
		let kept = Set(kept)
		let remaining = category.items.filter { kept.contains($0.id) }
		guard let first = remaining.first else {
			return
		}
		if view.pages.contains(categoryID) {
			view.pageItems[categoryID] = first.id
			return
		}
		view.hidden += category.items.filter { !kept.contains($0.id) }.map { HiddenItem(category: categoryID, item: $0.id) }
	}
}

extension Worksheet {
	/// What a view shows whole, as in its window: its page, hidden items
	/// and collapsed groups.
	public func source(of view: SheetView) -> HotviewSource {
		let layout = ViewLayout(worksheet: self, view: view)
		return HotviewSource(view: view, layout: layout, rows: 0..<layout.rows.count, columns: 0..<layout.columns.count)
	}
}
