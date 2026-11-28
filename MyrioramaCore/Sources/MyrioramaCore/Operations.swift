// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation

/// Why an operation was refused.
public enum OperationError: Error, Equatable, Sendable {
	case name(NameError)
	/// A category must keep at least one item.
	case lastItem
	/// A worksheet has at most `Limits.categories` categories.
	case categoryLimit
	/// An area holds at most `Limits.categoriesPerArea` categories.
	case areaFull
	/// A worksheet must keep at least one category.
	case lastCategory
	/// Only a category with a single item can be deleted.
	case categoryHasItems
	/// Members to group must be next to each other in one group.
	case notNeighbours
	/// Groups nest at most `Limits.groupDepth` levels.
	case groupDepth
	/// A group summary stays the last member of its group.
	case summaryInGroup
	/// Only a group with a summary can be collapsed.
	case noSummary
	/// A group has at most one summary.
	case hasSummary
}

public enum Limits {
	public static let categories = 12
	public static let categoriesPerArea = 4
	/// Terms of a series skipped in a row because their names are taken,
	/// after which default names are used.
	static let seriesCollisions = 100
}

/// Result of adding an item: the edit to apply and the new item.
public struct AddedItem: Equatable, Sendable {
	public var edit: WorksheetEdit
	public var item: ItemID
}

/// Result of adding several items: the edit to apply and the new items in
/// structural order.
public struct AddedItems: Equatable, Sendable {
	public var edit: WorksheetEdit
	public var items: [ItemID]
	public var names: [String]
}

/// Result of deleting items: the edit to apply and how many cells holding
/// data it removes, so the user can be told what was lost.
public struct DeletedItems: Equatable, Sendable {
	public var edit: WorksheetEdit
	public var dataCellCount: Int
}

extension Worksheet {
	/// Adds an item next to `itemID`, named by the series of its name.
	public func addItem(in categoryID: CategoryID, next itemID: ItemID, group: GroupID? = nil, before: Bool) -> AddedItem {
		// Only a given first name can be refused, and none is given here.
		let added = try! addItems(in: categoryID, next: itemID, group: group, before: before, count: 1)
		return AddedItem(edit: added.edit, item: added.items[0])
	}

	/// Adds `count` items next to `itemID` in one edit. Without `firstName`
	/// the names continue the series of the item's name (backwards when
	/// adding before it); a given first name starts the series. The new
	/// items stand together, in series order, in the group of the item;
	/// after a group summary they follow the group, in its parent. Next to
	/// `group` (whose first leaf `itemID` is) they stand beside the whole
	/// group, in its parent, continuing the series of its name.
	public func addItems(in categoryID: CategoryID, next itemID: ItemID, group anchorGroup: GroupID? = nil, before: Bool, count: Int, firstName: String? = nil) throws(NameError) -> AddedItems {
		let category = category(categoryID)!
		var parent = category.item(itemID)!.group
		if let anchorGroup {
			parent = category.group(anchorGroup)?.parent
		} else if !before, category.isSummary(itemID), let group = parent {
			parent = category.group(group)?.parent
		}
		var taken: [String] = []
		var number = category.nextNumber
		func isFree(_ name: String) -> Bool {
			isMemberNameFree(name, in: categoryID, parent: parent) && !taken.contains { Names.same($0, name) }
		}
		func defaultName() -> String {
			var name: String
			repeat {
				name = Names.defaultItemName(letter: category.letter, number: number)
				number += 1
			} while !isFree(name)
			return name
		}
		var previous = anchorGroup.flatMap { category.group($0)?.name } ?? category.item(itemID)!.name
		var step = before ? -1 : 1
		if let firstName {
			let name = try Names.normalized(firstName)
			if !isFree(name) {
				throw .inUse(name)
			}
			taken.append(name)
			previous = name
			step = 1
		}
		// Default names follow the counter, which never goes back, not the
		// series of their trailing number.
		let followsSeries = !Names.isDefaultItemName(previous, letter: category.letter)
		while taken.count < count {
			let term = followsSeries ? nextTerm(after: &previous, step: step, isFree: isFree) : nil
			taken.append(term ?? defaultName())
		}
		if step < 0 {
			taken.reverse()
		}
		let items = taken.map { Item(name: $0, group: parent) }
		let index: Int
		if let anchorGroup, let bounds = category.leafBounds(of: anchorGroup) {
			index = before ? bounds.lowerBound : bounds.upperBound + 1
		} else {
			index = category.index(of: itemID)! + (before ? 0 : 1)
		}
		var edits: [WorksheetEdit] = items.enumerated().map { offset, item in
			.insertItem(categoryID, item, index: index + offset, cells: [:])
		}
		if number != category.nextNumber {
			edits.append(.setNextNumber(categoryID, number))
		}
		return AddedItems(edit: .sequence(edits), items: items.map(\.id), names: taken)
	}

	/// The next free term of the series after `previous`, which advances
	/// past the terms skipped because their names are taken.
	private func nextTerm(after previous: inout String, step: Int, isFree: (String) -> Bool) -> String? {
		var term = previous
		for _ in 0..<Limits.seriesCollisions {
			guard let next = Series.term(after: term, step: step) else {
				return nil
			}
			term = next
			if isFree(next) {
				previous = next
				return next
			}
		}
		return nil
	}

	/// Renames an item; returns `nil` when the name does not change.
	public func renameItem(_ itemID: ItemID, in categoryID: CategoryID, to raw: String) throws(NameError) -> WorksheetEdit? {
		let name = try Names.normalized(raw)
		let item = category(categoryID)!.item(itemID)!
		if name == item.name {
			return nil
		}
		if !isMemberNameFree(name, in: categoryID, parent: item.group, excluding: .item(itemID)) {
			throw .inUse(name)
		}
		return .renameItem(categoryID, itemID, name)
	}

	/// Deletes items with all their cells. Groups left without items go
	/// too; a group whose summary goes keeps its other members.
	public func deleteItems(_ itemIDs: Set<ItemID>, in categoryID: CategoryID) throws(OperationError) -> DeletedItems {
		let slot = slot(of: categoryID)!
		let category = categories[slot]
		if category.items.allSatisfy({ itemIDs.contains($0.id) }) {
			throw .lastItem
		}
		let doomed = category.items.filter { itemIDs.contains($0.id) }
		let count = doomed.reduce(0) { $0 + cells.count(item: $1.id, slot: slot) }
		var edits: [WorksheetEdit] = []
		let chains = category.groupChains()
		var kept: Set<GroupID> = []
		for item in category.items where !itemIDs.contains(item.id) {
			kept.formUnion(chains[item.id] ?? [])
		}
		let groups = category.groups.filter { kept.contains($0.id) }.map { group in
			var group = group
			if let summary = group.summary, itemIDs.contains(summary) {
				group.summary = nil
			}
			return group
		}
		if groups != category.groups {
			// The deleted items still name their groups until they go; undo
			// brings the items back before the groups.
			edits.append(.setTree(categoryID, items: category.items, groups: groups))
		}
		edits += doomed.map { .removeItem(categoryID, $0.id) }
		edits += showingRemainingItems(after: edits, in: categoryID)
		return DeletedItems(edit: .sequence(edits), dataCellCount: count)
	}

	/// A view must show an item of each category: a view that hid every
	/// item the deletion leaves shows its hidden items of the category again,
	/// in the same step (and all its hidden items if that is not enough).
	private func showingRemainingItems(after edits: [WorksheetEdit], in categoryID: CategoryID) -> [WorksheetEdit] {
		// Without hidden items there is nothing to check, and no copy of the
		// cells to make.
		guard views.contains(where: { !$0.hidden.isEmpty }) else {
			return []
		}
		var after = self
		after.apply(.sequence(edits))
		return after.views.compactMap { view in
			guard !view.hidden.isEmpty, !after.showsSomething(view) else {
				return nil
			}
			var shown = view
			shown.hidden.removeAll { $0.category == categoryID }
			return .setHidden(view.id, after.showsSomething(shown) ? shown.hidden : [])
		}
	}

	/// Whether `view` shows at least one item of each category and at least
	/// one row and one column.
	func showsSomething(_ view: SheetView) -> Bool {
		let hiddenEverywhere = Set(view.hidden.filter(\.within.isEmpty).map { ItemRef(category: $0.category, item: $0.item) })
		let emptiesCategory = categories.contains { category in
			category.items.allSatisfy { hiddenEverywhere.contains(ItemRef(category: category.id, item: $0.id)) }
		}
		let layout = ViewLayout(worksheet: self, view: view)
		return !emptiesCategory && !layout.rows.isEmpty && !layout.columns.isEmpty
	}

	/// The items at the end of `shown` (the items of a category in the
	/// order a view shows them) whose cells are all empty: no entered value
	/// and no calculated result. Last first; one of the shown items always
	/// stays, so the view never shows only hidden items of the category.
	public func trailingEmptyItems(_ shown: [ItemID], in categoryID: CategoryID, results: [CellKey: CellValue]) -> [ItemID] {
		guard let slot = slot(of: categoryID), category(categoryID) != nil else {
			return []
		}
		let count = shown.count
		var filled = Set<ItemID>()
		for key in cells.values.keys {
			filled.insert(key.items[slot])
		}
		for key in results.keys {
			filled.insert(key.items[slot])
		}
		var empty: [ItemID] = []
		for item in shown.reversed() {
			if filled.contains(item) {
				break
			}
			empty.append(item)
		}
		if empty.count >= count {
			empty.removeLast(empty.count - count + 1)
		}
		return empty
	}

	/// Sets or empties cells; returns `nil` when nothing changes.
	public func setCells(_ changes: [CellKey: CellValue?]) -> WorksheetEdit? {
		let effective = changes.filter { cells[$0.key] != $0.value }
		return effective.isEmpty ? nil : .setCells(effective)
	}
}
