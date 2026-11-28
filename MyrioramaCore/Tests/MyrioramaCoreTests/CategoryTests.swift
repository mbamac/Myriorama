// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation
import Testing
@testable import MyrioramaCore

extension Worksheet {
	func named(_ name: String) -> ItemCategory {
		categories.first { $0.name == name }!
	}

	func item(_ name: String) -> ItemID {
		categories.lazy.flatMap(\.items).first { $0.name == name }!.id
	}
}

/// The travel example with a third category, Country, outer to Travel in
/// the rows, and the countries' data for This Year.
func makeCountryModel() throws -> Model {
	var model = try makeTravelModel()
	var worksheet = model.worksheets[0]
	let viewID = worksheet.views[0].id
	worksheet.apply(try #require(try worksheet.renameCategory(worksheet.rowCategory.id, to: "Travel")))
	worksheet.apply(try #require(try worksheet.renameCategory(worksheet.columnCategory.id, to: "Hours")))
	let added = try worksheet.addCategory(in: viewID, nextTo: worksheet.named("Travel").id)
	worksheet.apply(added.edit)
	worksheet.apply(try #require(try worksheet.renameCategory(added.category, to: "Country")))
	worksheet.apply(try #require(try worksheet.renameItem(added.item, in: added.category, to: "Canada")))
	var previous = added.item
	for name in ["Japan", "France", "Germany"] {
		let item = worksheet.addItem(in: added.category, next: previous, before: false)
		worksheet.apply(item.edit)
		worksheet.apply(try #require(try worksheet.renameItem(item.item, in: added.category, to: name)))
		previous = item.item
	}
	let data: [(String, [Double])] = [("Japan", [430, 290, 150]), ("France", [320, 460, 210]), ("Germany", [425, 430, 325])]
	var changes: [CellKey: CellValue?] = [:]
	for (country, values) in data {
		for (travel, value) in zip(["Planes", "Trains", "Automobiles"], values) {
			changes[worksheet.key(worksheet.item(travel), worksheet.item("This Year"), worksheet.item(country))] = .number(value)
		}
	}
	worksheet.apply(worksheet.setCells(changes)!)
	model.worksheets[0] = worksheet
	return model
}

extension Worksheet {
	/// Key from items in creation order of the categories.
	func key(_ items: ItemID...) -> CellKey {
		CellKey(items)
	}
}

struct CategoryTests {
	@Test func newCategoryIsOuterNeighbourOfSelectedRowTile() throws {
		let worksheet = try makeCountryModel().worksheets[0]
		#expect(worksheet.categories.map(\.name) == ["Travel", "Hours", "Country"])
		#expect(worksheet.views[0].rows.map { worksheet.category($0)!.name } == ["Country", "Travel"])
		#expect(worksheet.itemNames(worksheet.named("Country")) == ["Canada", "Japan", "France", "Germany"])
		#expect(worksheet.named("Country").letter == "C")
	}

	@Test func existingDataBelongsToTheFirstItemOfTheNewCategory() throws {
		let worksheet = try makeCountryModel().worksheets[0]
		let canada = worksheet.item("Canada")
		#expect(worksheet.cells[worksheet.key(worksheet.item("Planes"), worksheet.item("This Year"), canada)] == .number(740))
		#expect(worksheet.cells[worksheet.key(worksheet.item("Automobiles"), worksheet.item("This Year"), canada)] == .number(640))
		#expect(worksheet.cells.count == 12)
	}

	@Test func cellNameListsLatestCategoryFirst() throws {
		let worksheet = try makeCountryModel().worksheets[0]
		let key = worksheet.key(worksheet.item("Trains"), worksheet.item("This Year"), worksheet.item("France"))
		#expect(worksheet.cellName(key) == "France:This Year:Trains")
	}

	@Test func newCategoryGoesAboveSelectedColumnTile() throws {
		var worksheet = Model.makeNew().worksheets[0]
		let view = worksheet.views[0]
		let added = try worksheet.addCategory(in: view.id, nextTo: view.columns[0])
		worksheet.apply(added.edit)
		#expect(worksheet.views[0].columns == [added.category, view.columns[0]])
		#expect(worksheet.category(added.category)!.name == "Category C")
		#expect(worksheet.itemNames(worksheet.category(added.category)!) == ["Item C1"])
	}

	@Test func withoutSelectedTileNewCategoryGoesToEndOfRows() throws {
		var worksheet = Model.makeNew().worksheets[0]
		let view = worksheet.views[0]
		let added = try worksheet.addCategory(in: view.id, nextTo: nil)
		worksheet.apply(added.edit)
		#expect(worksheet.views[0].rows == [view.rows[0], added.category])
	}

	@Test func fullAreaPassesNewCategoryOnCyclically() throws {
		var worksheet = Model.makeNew().worksheets[0]
		let viewID = worksheet.views[0].id
		for _ in 0..<3 {
			worksheet.apply(try worksheet.addCategory(in: viewID, nextTo: nil).edit)
		}
		#expect(worksheet.views[0].rows.count == 4)
		let toColumns = try worksheet.addCategory(in: viewID, nextTo: worksheet.views[0].rows[0])
		worksheet.apply(toColumns.edit)
		#expect(worksheet.views[0].columns.last == toColumns.category)
		for _ in 0..<2 {
			worksheet.apply(try worksheet.addCategory(in: viewID, nextTo: worksheet.views[0].columns[0]).edit)
		}
		#expect(worksheet.views[0].columns.count == 4)
		let toPages = try worksheet.addCategory(in: viewID, nextTo: worksheet.views[0].columns[0])
		worksheet.apply(toPages.edit)
		#expect(worksheet.views[0].pages == [toPages.category])
	}

	@Test func otherViewsGetNewCategoryAtEndOfRows() throws {
		var worksheet = Model.makeNew().worksheets[0]
		var second = worksheet.views[0]
		second = SheetView(name: "View2", rows: second.columns, columns: second.rows)
		worksheet.views.append(second)
		let added = try worksheet.addCategory(in: worksheet.views[0].id, nextTo: worksheet.views[0].columns[0])
		worksheet.apply(added.edit)
		#expect(worksheet.views[1].rows.last == added.category)
	}

	@Test func thirteenthCategoryIsRefused() throws {
		var worksheet = Model.makeNew().worksheets[0]
		let viewID = worksheet.views[0].id
		for _ in 0..<10 {
			worksheet.apply(try worksheet.addCategory(in: viewID, nextTo: nil).edit)
		}
		#expect(worksheet.categories.count == 12)
		#expect(throws: OperationError.categoryLimit) {
			try worksheet.addCategory(in: viewID, nextTo: nil)
		}
	}

	@Test func newCategoryTakesSmallestFreeLetterAfterRenames() throws {
		var worksheet = Model.makeNew().worksheets[0]
		worksheet.apply(try #require(try worksheet.renameCategory(worksheet.rowCategory.id, to: "Travel")))
		let added = try worksheet.addCategory(in: worksheet.views[0].id, nextTo: nil)
		worksheet.apply(added.edit)
		#expect(worksheet.category(added.category)!.name == "Category C")
	}

	@Test(arguments: ["Item A1", "category b", ""])
	func categoryNameRulesApply(_ name: String) {
		let worksheet = Model.makeNew().worksheets[0]
		#expect(throws: NameError.self) {
			try worksheet.renameCategory(worksheet.rowCategory.id, to: name)
		}
	}

	@Test func deletingCategoryNeedsSingleItem() throws {
		var worksheet = try makeCountryModel().worksheets[0]
		#expect(throws: OperationError.categoryHasItems) {
			try worksheet.deleteCategory(worksheet.named("Country").id)
		}
		let viewID = worksheet.views[0].id
		let before = worksheet.cells
		let added = try worksheet.addCategory(in: viewID, nextTo: nil)
		worksheet.apply(added.edit)
		worksheet.apply(try worksheet.deleteCategory(added.category))
		#expect(worksheet.categories.count == 3)
		#expect(worksheet.cells == before)
		#expect(!worksheet.views[0].arrangement.all.contains(added.category))
	}

	@Test func lastCategoryCannotBeDeleted() throws {
		var worksheet = Model.makeNew().worksheets[0]
		worksheet.apply(try worksheet.deleteCategory(worksheet.columnCategory.id))
		#expect(worksheet.categories.count == 1)
		#expect(throws: OperationError.lastCategory) {
			try worksheet.deleteCategory(worksheet.categories[0].id)
		}
	}

	@Test func addAndDeleteCategoryAreReversible() throws {
		let worksheet = try makeCountryModel().worksheets[0]
		var changed = worksheet
		let added = try changed.addCategory(in: worksheet.views[0].id, nextTo: worksheet.views[0].columns[0])
		let undo = changed.apply(added.edit)
		let afterAdd = changed
		changed.apply(undo)
		#expect(changed == worksheet)
		changed = afterAdd
		let undoDelete = changed.apply(try changed.deleteCategory(added.category))
		changed.apply(undoDelete)
		#expect(changed == afterAdd)
	}

	@Test func trailingEmptyItemsStopAtDataOrResultsAndKeepOne() throws {
		var worksheet = Model.makeNew().worksheets[0]
		let row = worksheet.rowCategory.id
		var previous = worksheet.rowCategory.items[0].id
		for _ in 0..<3 {
			let added = worksheet.addItem(in: row, next: previous, before: false)
			worksheet.apply(added.edit)
			previous = added.item
		}
		let items = worksheet.rowCategory.items.map(\.id)
		let column = worksheet.columnCategory.items[0].id
		#expect(worksheet.trailingEmptyItems(items, in: row, results: [:]) == [items[3], items[2], items[1]])
		worksheet.apply(try #require(worksheet.setCells([CellKey([items[1], column]): .number(5)])))
		#expect(worksheet.trailingEmptyItems(items, in: row, results: [:]) == [items[3], items[2]])
		#expect(worksheet.trailingEmptyItems(items, in: row, results: [CellKey([items[2], column]): .number(1)]) == [items[3]])
	}

	/// With the first items hidden, the last shown one stays: the view
	/// must show an item of the category.
	@Test func trailingEmptyItemsKeepOneShownItem() throws {
		var worksheet = Model.makeNew().worksheets[0]
		let row = worksheet.rowCategory.id
		var previous = worksheet.rowCategory.items[0].id
		for _ in 0..<3 {
			let added = worksheet.addItem(in: row, next: previous, before: false)
			worksheet.apply(added.edit)
			previous = added.item
		}
		let items = worksheet.rowCategory.items.map(\.id)
		#expect(worksheet.trailingEmptyItems([items[2], items[3]], in: row, results: [:]) == [items[3]])
		#expect(worksheet.trailingEmptyItems([items[3]], in: row, results: [:]).isEmpty)
	}
}

struct PivotTests {
	@Test func movingTileChangesOnlyTheArrangement() throws {
		var worksheet = try makeCountryModel().worksheets[0]
		let original = worksheet
		let viewID = worksheet.views[0].id
		let travel = worksheet.named("Travel").id
		worksheet.apply(try #require(try worksheet.moveCategory(travel, in: viewID, to: .columns, at: 0)))
		#expect(worksheet.views[0].rows == [worksheet.named("Country").id])
		#expect(worksheet.views[0].columns == [travel, worksheet.named("Hours").id])
		#expect(worksheet.categories == original.categories)
		#expect(worksheet.cells == original.cells)
	}

	@Test func cellKeepsItsValueInEveryArrangement() throws {
		var worksheet = try makeCountryModel().worksheets[0]
		let viewID = worksheet.views[0].id
		let key = worksheet.key(worksheet.item("Trains"), worksheet.item("This Year"), worksheet.item("France"))
		let travel = worksheet.named("Travel").id
		for (area, index) in [(Arrangement.Area.columns, 0), (.pages, 0), (.rows, 1)] {
			if let edit = try worksheet.moveCategory(travel, in: viewID, to: area, at: index) {
				worksheet.apply(edit)
			}
			var view = worksheet.views[0]
			view.pageItems[travel] = worksheet.item("Trains")
			let layout = ViewLayout(worksheet: worksheet, view: view)
			let (row, column) = try #require(layout.position(of: key))
			#expect(worksheet.cells[layout.cellKey(row: row, column: column)] == .number(460))
		}
	}

	@Test func movingWithinAreaReorders() throws {
		var worksheet = try makeCountryModel().worksheets[0]
		let viewID = worksheet.views[0].id
		let country = worksheet.named("Country").id
		let travel = worksheet.named("Travel").id
		worksheet.apply(try #require(try worksheet.moveCategory(country, in: viewID, to: .rows, at: 2)))
		#expect(worksheet.views[0].rows == [travel, country])
		#expect(try worksheet.moveCategory(country, in: viewID, to: .rows, at: 2) == nil)
	}

	@Test func movingToFullAreaIsRefused() throws {
		var worksheet = Model.makeNew().worksheets[0]
		let viewID = worksheet.views[0].id
		for _ in 0..<3 {
			worksheet.apply(try worksheet.addCategory(in: viewID, nextTo: nil).edit)
		}
		#expect(throws: OperationError.areaFull) {
			try worksheet.moveCategory(worksheet.views[0].columns[0], in: viewID, to: .rows, at: 0)
		}
	}

	@Test func pageCategoryShowsChosenItem() throws {
		var worksheet = try makeCountryModel().worksheets[0]
		let viewID = worksheet.views[0].id
		let travel = worksheet.named("Travel").id
		worksheet.apply(try #require(try worksheet.moveCategory(travel, in: viewID, to: .pages, at: 0)))
		var view = worksheet.views[0]
		var layout = ViewLayout(worksheet: worksheet, view: view)
		#expect(layout.rows.count == 4)
		#expect(layout.columns.count == 2)
		#expect(layout.pages == [worksheet.item("Planes")])
		#expect(worksheet.cells[layout.cellKey(row: 0, column: 0)] == .number(740))
		view.pageItems[travel] = worksheet.item("Trains")
		layout = ViewLayout(worksheet: worksheet, view: view)
		#expect(worksheet.cells[layout.cellKey(row: 0, column: 0)] == .number(140))
	}

	@Test func headerSpansCoverInnerItems() throws {
		let worksheet = try makeCountryModel().worksheets[0]
		let layout = ViewLayout(worksheet: worksheet, view: worksheet.views[0])
		#expect(layout.headerRange(.rows, level: 0, entry: 4) == 3..<6)
		#expect(layout.headerRange(.rows, level: 1, entry: 4) == 4..<5)
		#expect(layout.rows.count == 12)
		#expect(layout.headerStart(.rows, level: 0, entry: 7) == 6)
		#expect(layout.rows[6][0] == worksheet.item("France"))
	}
}
