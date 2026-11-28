// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation

/// How a header name takes part in the selection.
public enum HeaderMark: Equatable, Sendable {
	case none
	case selected
	/// An item narrowing the selection, shown in another tint.
	case refining
}

/// Which cells and names of a view a selection covers, prepared once for
/// drawing many cells.
public struct SelectionCoverage: Sendable {
	private enum Kind: Sendable {
		case none
		case cells(rows: ClosedRange<Int>, columns: ClosedRange<Int>, pages: [ClosedRange<Int>])
		case items(slot: Int, items: Set<ItemID>, refinements: [(slot: Int, items: Set<ItemID>)], names: Bool, cells: Bool)
	}

	private let kind: Kind
	private let layout: ViewLayout
	private let pageOrders: [[ItemID: Int]]
	/// Header levels of the selected category and the refining ones.
	private let selectedLevel: (axis: ViewLayout.Axis, level: Int)?
	private let refiningLevels: [(axis: ViewLayout.Axis, level: Int, items: Set<ItemID>)]
	private let selectedItems: Set<ItemID>
	private let selectedGroups: Set<GroupID>

	public init(selection: Selection, layout: ViewLayout, worksheet: Worksheet) {
		self.layout = layout
		let pageOrders = layout.pageCategories.map { id in
			Dictionary(uniqueKeysWithValues: worksheet.category(id)!.items.enumerated().map { ($1.id, $0) })
		}
		self.pageOrders = pageOrders
		switch selection {
		case .cells(let active, let corner):
			if let a = layout.gridPosition(of: active), let b = layout.gridPosition(of: corner) {
				let pages = zip(layout.pageItems(of: active), layout.pageItems(of: corner)).enumerated().map { level, pair in
					let (first, second) = (pageOrders[level][pair.0] ?? 0, pageOrders[level][pair.1] ?? 0)
					return min(first, second)...max(first, second)
				}
				kind = .cells(rows: min(a.row, b.row)...max(a.row, b.row), columns: min(a.column, b.column)...max(a.column, b.column), pages: pages)
			} else {
				kind = .none
			}
			selectedLevel = nil
			refiningLevels = []
			selectedItems = []
			selectedGroups = []
		case .items(let items):
			let refinements = items.refinements.compactMap { refinement in
				worksheet.slot(of: refinement.category).map { (slot: $0, items: Set(refinement.items)) }
			}
			kind = .items(
				slot: worksheet.slot(of: items.category)!, items: Set(items.items), refinements: refinements,
				names: items.scope != .cellsOnly, cells: items.scope != .namesOnly
			)
			selectedLevel = layout.level(of: items.category)
			refiningLevels = items.refinements.compactMap { refinement in
				layout.level(of: refinement.category).map { ($0.axis, $0.level, Set(refinement.items)) }
			}
			selectedItems = Set(items.items)
			selectedGroups = Set(items.groups)
		case .category:
			kind = .none
			selectedLevel = nil
			refiningLevels = []
			selectedItems = []
			selectedGroups = []
		}
	}

	/// Whether the cell at `row`, `column` of the shown page is covered.
	public func coversCell(row: Int, column: Int) -> Bool {
		switch kind {
		case .none:
			return false
		case .cells(let rows, let columns, let pages):
			guard rows.contains(row), columns.contains(column) else {
				return false
			}
			return zip(layout.pages.enumerated(), pages).allSatisfy { page, range in
				range.contains(pageOrders[page.offset][page.element] ?? -1)
			}
		case .items(_, _, _, _, false):
			return false
		case .items:
			return covers(layout.cellKey(row: row, column: column))
		}
	}

	/// Whether a cell is covered, whichever page is shown: a cell selection
	/// covers its range of pages, an item selection every page.
	public func covers(_ key: CellKey) -> Bool {
		switch kind {
		case .none:
			return false
		case .cells(let rows, let columns, let pages):
			guard let (row, column) = layout.gridPosition(of: key), rows.contains(row), columns.contains(column) else {
				return false
			}
			return zip(layout.pageItems(of: key).enumerated(), pages).allSatisfy { page, range in
				range.contains(pageOrders[page.offset][page.element] ?? -1)
			}
		case .items(let slot, let items, let refinements, _, let cells):
			return cells && items.contains(key.items[slot]) && refinements.allSatisfy { $0.items.contains(key.items[$0.slot]) }
		}
	}

	/// How a name of the headers takes part in the selection.
	public func mark(_ axis: ViewLayout.Axis, name: ViewLayout.HeaderName) -> HeaderMark {
		switch name.member {
		case .item:
			return mark(axis, level: name.level, entry: name.start)
		case .group(let group):
			guard case .items(_, _, _, true, _) = kind, selectedGroups.contains(group),
				let selected = selectedLevel, selected.axis == axis, selected.level == name.level
			else {
				return .none
			}
			let names = layout.entries(axis)[name.start]
			let outerRefined = refiningLevels.filter { $0.axis == axis }.allSatisfy { $0.level >= name.level || $0.items.contains(names[$0.level]) }
			return outerRefined ? .selected : .none
		}
	}

	/// How the header at `level` of `entry` takes part in the selection.
	public func mark(_ axis: ViewLayout.Axis, level: Int, entry: Int) -> HeaderMark {
		guard case .items(_, _, _, true, _) = kind else {
			return .none
		}
		let names = layout.entries(axis)[entry]
		let selected = selectedLevel.flatMap { $0.axis == axis ? $0.level : nil }
		let refinements = refiningLevels.filter { $0.axis == axis }
		// Refining names outside a header limit which of its occurrences
		// count; inside it, they count only under selected names.
		let outerRefined = refinements.allSatisfy { $0.level >= level || $0.items.contains(names[$0.level]) }
		if level == selected {
			return selectedItems.contains(names[level]) && outerRefined ? .selected : .none
		}
		guard let refining = refinements.first(where: { $0.level == level }), refining.items.contains(names[level]) else {
			return .none
		}
		if let selected, selected < level, !selectedItems.contains(names[selected]) {
			return .none
		}
		return .refining
	}
}

extension Worksheet {
	/// Name of a selection for the status bar: the cell name of the active
	/// cell, the active item followed by the first item of each refinement,
	/// or the category name.
	public func selectionName(_ selection: Selection) -> String {
		switch selection {
		case .cells(let active, _):
			return cellName(active)
		case .items(let items):
			let selected = category(items.category)
			let active = items.activeGroup.flatMap { selected?.group($0)?.name } ?? selected?.item(items.active)?.name
			let names = [active] + items.refinements.map { refinement in
				refinement.items.first.flatMap { category(refinement.category)?.item($0)?.name }
			}
			return names.compactMap { $0 }.joined(separator: ":")
		case .category(let id):
			return category(id)?.name ?? ""
		}
	}

	/// The selection after a Shift-click on a name of an item or group:
	/// within the selected category the range from the active name to it
	/// (extending or narrowing), with the groups lying wholly in it; a name
	/// of another category refines the selection by its items, adding to an
	/// earlier refinement of that category.
	public func shiftSelecting(_ member: Member, of categoryID: CategoryID, in selection: ItemSelection) -> ItemSelection {
		var selection = selection
		let category = category(categoryID)!
		let item: ItemID
		switch member {
		case .item(let id):
			item = id
		case .group(let group):
			let leaves = category.leaves(of: group)
			if categoryID != selection.category {
				return leaves.reduce(selection) { refined, leaf in shiftSelecting(.item(leaf), of: categoryID, in: refined) }
			}
			item = leaves[0]
		}
		if categoryID == selection.category {
			let order = category.items.map(\.id)
			let anchor = selection.activeGroup.map { category.leaves(of: $0) } ?? [selection.active]
			let target = category.leaves(of: member)
			let positions = (anchor + target).compactMap { order.firstIndex(of: $0) }
			let range = order[positions.min()!...positions.max()!]
			selection.items = Array(range)
			let inRange = Set(range)
			selection.groups = category.groups.filter { group in
				(selection.groups.contains(group.id) || member == .group(group.id)) && category.leaves(of: group.id).allSatisfy(inRange.contains)
			}.map(\.id)
			return selection
		}
		if let index = selection.refinements.firstIndex(where: { $0.category == categoryID }) {
			if !selection.refinements[index].items.contains(item) {
				selection.refinements[index].items.append(item)
			}
		} else {
			selection.refinements.append(.init(category: categoryID, items: [item]))
		}
		return selection
	}
}
