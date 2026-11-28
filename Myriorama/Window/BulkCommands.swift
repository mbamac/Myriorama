// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation
import MyrioramaCore

/// The choices of the `Sort Items` sheet, kept while a key is chosen in
/// the grid with the sheet away.
struct SortSheetState: Equatable {
	var byNames = false
	/// Identifiers of the chosen key choices; `nil` for none.
	var keys: [String?] = [nil, nil, nil]
	var ascending = [true, true, true]
	var namesAscending = true
	var ignoreCase = true
}

/// One choice of a sort key: an item of every other category, named like a
/// cell name (`West Coast:Sales`).
struct SortKeyChoice: Identifiable, Hashable {
	var items: [CategoryID: ItemID]
	var name: String

	var id: String {
		name
	}
}

extension WorksheetSession {
	// MARK: Data Fill

	var canDataFill: Bool {
		editor == nil && formulaEditor == nil && selectedFormulas.isEmpty && selectedCategory == nil
	}

	/// Whether `Data Fill…` fills names: with item names alone selected.
	var dataFillsNames: Bool {
		selectedItems?.scope == .namesOnly
	}

	/// `Worksheet > Data Fill…` with the fields of its sheet. Returns `false`
	/// when the fields are refused; the status bar says why.
	@discardableResult
	func dataFill(_ request: DataFillRequest) -> Bool {
		guard canDataFill else {
			return false
		}
		clearMessage()
		let recognizer = EntryRecognizer(locale: locale)
		let calendar = Calendar(identifier: .gregorian)
		let parts = calendar.dateComponents([.year, .month, .day], from: today())
		let today = DateSerial.serial(year: parts.year!, month: parts.month!, day: parts.day!) ?? 1
		let worksheet = worksheet
		do {
			if let items = selectedItems, items.scope == .namesOnly {
				let series = try DataFill.series(request, count: items.items.count, recognizer: recognizer, today: today)
				let filled = try worksheet.fillingNames(items.items, in: items.category, with: series, locale: locale)
				if let edit = filled.edit {
					performEdit(edit, Strings.actionDataFill)
				}
				if let refused = filled.refused {
					refuse(refused)
				}
				return true
			}
			let keys = coveredKeys(byColumn: request.order == .byColumn)
			let series = try DataFill.series(request, count: keys.count, recognizer: recognizer, today: today)
			guard let edit = worksheet.filling(keys, with: series, in: view) else {
				return true
			}
			let calculation = calculation
			let covered = keys.prefix(series.values.count).contains { calculation.formula(computing: $0, in: worksheet) != nil }
			performEdit(edit, Strings.actionDataFill)
			if covered {
				warn(Strings.fillOverridesResults, offersUndo: true)
			}
			return true
		} catch {
			refuse(error)
			return false
		}
	}

	// MARK: Sort Items

	/// `Sort Items…` from a menu: the sheet with fresh choices, the first
	/// key on the first choice.
	func beginSortItems() {
		guard canSortItems else {
			return
		}
		let choices = sortKeyChoices
		var state = SortSheetState()
		state.keys[0] = choices.first?.id
		state.byNames = choices.isEmpty
		sortSheet = state
		sortKeyPicking = nil
		sortItemsRequested = true
	}

	/// `Choose in Grid` for key `index`: the sheet goes away until a cell or
	/// a name of another category is clicked (Esc brings it back as it was).
	func pickSortKeyInGrid(_ index: Int) {
		sortKeyPicking = index
		sortItemsRequested = false
		hint = Strings.sortPickHint
	}

	func cancelSortKeyPicking() {
		guard sortKeyPicking != nil else {
			return
		}
		sortKeyPicking = nil
		hint = nil
		sortItemsRequested = true
	}

	/// A click while choosing a key: the items of the other categories at a
	/// cell, or an item name of another category (with the first choice
	/// holding it). A name of the sorted category is no key; the choosing
	/// goes on.
	func pickSortKey(cell key: CellKey? = nil, item: (category: CategoryID, item: ItemID)? = nil) {
		guard let index = sortKeyPicking, let sorted = selectedItems?.category else {
			return
		}
		let choices = sortKeyChoices
		var choice: SortKeyChoice?
		if let key {
			var items: [CategoryID: ItemID] = [:]
			for (category, item) in zip(worksheet.categories, key.items) where category.id != sorted {
				items[category.id] = item
			}
			choice = choices.first { $0.items == items }
		} else if let item, item.category != sorted {
			choice = choices.first { $0.items[item.category] == item.item }
		}
		guard let choice else {
			return
		}
		sortSheet.keys[index] = choice.id
		sortKeyPicking = nil
		hint = nil
		sortItemsRequested = true
	}

	var canSortItems: Bool {
		editor == nil && formulaEditor == nil && selectedItems.map { $0.scope != .cellsOnly } == true
	}

	/// Most combinations of other items offered as sort keys.
	static let sortKeyChoiceLimit = 2000

	/// Sort keys for the selected category: every combination of one item of
	/// each other category, outer categories first as in cell names.
	var sortKeyChoices: [SortKeyChoice] {
		guard let category = selectedItems?.category else {
			return []
		}
		let others = worksheet.categories.filter { $0.id != category }.reversed()
		var choices: [SortKeyChoice] = [SortKeyChoice(items: [:], name: "")]
		for other in others {
			var next: [SortKeyChoice] = []
			for choice in choices {
				for item in other.items {
					var items = choice.items
					items[other.id] = item.id
					next.append(SortKeyChoice(items: items, name: choice.name.isEmpty ? item.name : choice.name + ":" + item.name))
					if next.count >= Self.sortKeyChoiceLimit {
						break
					}
				}
				if next.count >= Self.sortKeyChoiceLimit {
					break
				}
			}
			choices = next
		}
		return choices.first?.items.isEmpty == true ? [] : choices
	}

	/// `Worksheet > Sort Items…`: orders the selected items within their
	/// group, in every view.
	func sortItems(_ order: ItemSortOrder, ignoreCase: Bool) {
		guard canSortItems, let items = selectedItems else {
			return
		}
		clearMessage()
		let numbersFirst = (settings.string(forKey: SettingsKey.sortNumbers) ?? SortNumbers.first.rawValue) != SortNumbers.last.rawValue
		let options = SortOptions(ignoreCase: ignoreCase, numbersFirst: numbersFirst, locale: locale)
		let worksheet = worksheet
		let calculation = calculation
		if let edit = worksheet.sortingItems(items.items, in: items.category, by: order, options: options, value: { calculation.value(at: $0, in: worksheet) }) {
			performEdit(edit, Strings.actionSortItems)
		}
	}

	// MARK: Moving items

	/// Option-dragging selected names onto another name of their category
	/// moves the items there; they keep their cells and formulas.
	func moveSelectedItems(to target: ItemID, before: Bool) {
		guard editor == nil, formulaEditor == nil, let items = selectedItems, items.scope != .cellsOnly else {
			return
		}
		clearMessage()
		do {
			if let edit = try worksheet.movingItems(items.items, in: items.category, to: target, before: before) {
				performEdit(edit, Strings.actionMoveItems)
				select(.items(items))
			}
		} catch {
			refuse(error)
		}
	}
}
