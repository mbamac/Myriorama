// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation

/// Result of adding a category: the edit to apply, the new category and
/// its only item.
public struct AddedCategory: Equatable, Sendable {
	public var edit: WorksheetEdit
	public var category: CategoryID
	public var item: ItemID
}

extension Worksheet {
	/// Areas tried in turn when the wanted one is full.
	private static let areaCycle: [Arrangement.Area] = [.rows, .columns, .pages]

	/// Adds a category with one item. In `viewID` it becomes the outer
	/// neighbour of `tile` (above a column tile, left of a row or page tile);
	/// without a tile it goes to the end of the row area. A full area passes
	/// it on to the next one (rows, columns, pages, rows), at the end. Other
	/// views get it at the end of the first area with room.
	public func addCategory(in viewID: ViewID, nextTo tile: CategoryID?) throws(OperationError) -> AddedCategory {
		if categories.count >= Limits.categories {
			throw .categoryLimit
		}
		let used = Set(categories.map(\.letter))
		var letterIndex = 0
		while used.contains(Names.letter(at: letterIndex)) {
			letterIndex += 1
		}
		let letter = Names.letter(at: letterIndex)
		var categoryName = Names.defaultCategoryName(letter: letter)
		var suffix = 2
		while !isCategoryNameFree(categoryName) {
			categoryName = Names.defaultCategoryName(letter: letter) + " \(suffix)"
			suffix += 1
		}
		var number = 1
		var itemName: String
		repeat {
			itemName = Names.defaultItemName(letter: letter, number: number)
			number += 1
		} while !isItemNameFree(itemName) || Names.same(itemName, categoryName)
		let item = Item(name: itemName)
		let category = ItemCategory(name: categoryName, letter: letter, nextNumber: number, items: [item])

		var arrangements: [ViewID: Arrangement] = [:]
		for view in views {
			var arrangement = view.arrangement
			if view.id == viewID, let tile, let (area, index) = arrangement.area(of: tile), arrangement[area].count < Limits.categoriesPerArea {
				arrangement[area].insert(category.id, at: index)
			} else {
				let start = view.id == viewID ? (tile.flatMap { arrangement.area(of: $0)?.area } ?? .rows) : .rows
				let first = Self.areaCycle.firstIndex(of: start)!
				let area = (0..<3).map { Self.areaCycle[(first + $0) % 3] }.first { arrangement[$0].count < Limits.categoriesPerArea }!
				arrangement[area].append(category.id)
			}
			arrangements[view.id] = arrangement
		}
		let edit = WorksheetEdit.insertCategory(category, slot: categories.count, arrangements: arrangements, pageItems: [:])
		return AddedCategory(edit: edit, category: category.id, item: item.id)
	}

	/// Renames a category; returns `nil` when the name does not change.
	public func renameCategory(_ categoryID: CategoryID, to raw: String) throws(NameError) -> WorksheetEdit? {
		let name = try Names.normalized(raw)
		if name == category(categoryID)!.name {
			return nil
		}
		if !isCategoryNameFree(name, excluding: categoryID) {
			throw .inUse(name)
		}
		return .renameCategory(categoryID, name)
	}

	/// Deletes a category that has a single item.
	public func deleteCategory(_ categoryID: CategoryID) throws(OperationError) -> WorksheetEdit {
		if categories.count == 1 {
			throw .lastCategory
		}
		if category(categoryID)!.items.count > 1 {
			throw .categoryHasItems
		}
		return .removeCategory(categoryID)
	}

	/// Moves a category tile of a view to `index` of `area`, where `index`
	/// counts the tiles of the area as they are before the move. Returns
	/// `nil` when nothing changes.
	public func moveCategory(_ categoryID: CategoryID, in viewID: ViewID, to area: Arrangement.Area, at index: Int) throws(OperationError) -> WorksheetEdit? {
		let current = view(viewID)!.arrangement
		let (from, fromIndex) = current.area(of: categoryID)!
		var arrangement = current
		var target = index
		if from == area {
			if target > fromIndex {
				target -= 1
			}
		} else if arrangement[area].count >= Limits.categoriesPerArea {
			throw .areaFull
		}
		arrangement[from].remove(at: fromIndex)
		arrangement[area].insert(categoryID, at: min(max(target, 0), arrangement[area].count))
		return arrangement == current ? nil : .setArrangement(viewID, arrangement)
	}
}
