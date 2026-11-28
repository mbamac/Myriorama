// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation
import Testing
@testable import MyrioramaCore

/// Helpers for reaching the parts of a worksheet created by the tests.
extension Worksheet {
	var rowCategory: ItemCategory {
		category(views[0].rows[0])!
	}

	var columnCategory: ItemCategory {
		category(views[0].columns[0])!
	}

	func key(row: ItemID, column: ItemID) -> CellKey {
		var items = [ItemID](repeating: row, count: categories.count)
		items[slot(of: rowCategory.id)!] = row
		items[slot(of: columnCategory.id)!] = column
		return CellKey(items)
	}

	func itemNames(_ category: ItemCategory) -> [String] {
		category.items.map(\.name)
	}
}

struct NewModelTests {
	@Test func newModelHasOneWorksheetViewAndTwoCategories() {
		let model = Model.makeNew()
		#expect(model.worksheets.count == 1)
		let worksheet = model.worksheets[0]
		#expect(worksheet.name == "Worksheet1")
		#expect(worksheet.views.map(\.name) == ["View1"])
		#expect(worksheet.rowCategory.name == "Category A")
		#expect(worksheet.itemNames(worksheet.rowCategory) == ["Item A1"])
		#expect(worksheet.columnCategory.name == "Category B")
		#expect(worksheet.itemNames(worksheet.columnCategory) == ["Item B1"])
		#expect(worksheet.views[0].pages.isEmpty)
		#expect(worksheet.formulas.map(\.text) == [""])
		#expect(worksheet.cells.count == 0)
	}

	@Test func newModelSelectsTheOnlyCell() throws {
		let worksheet = Model.makeNew().worksheets[0]
		let selection = try #require(worksheet.views[0].selection)
		guard case .cells(let key, _) = selection else {
			Issue.record("Expected a cell selection, got \(selection)")
			return
		}
		#expect(worksheet.cellName(key) == "Item B1:Item A1")
	}

	@Test func categoryLettersContinuePastZ() {
		#expect(Names.letter(at: 0) == "A")
		#expect(Names.letter(at: 25) == "Z")
		#expect(Names.letter(at: 26) == "AA")
		#expect(Names.letter(at: 27) == "AB")
		#expect(Names.letter(at: 701) == "ZZ")
		#expect(Names.letter(at: 702) == "AAA")
	}
}

struct ItemOperationTests {
	@Test func addingAfterItemInsertsNextDefaultName() {
		var worksheet = Model.makeNew().worksheets[0]
		let column = worksheet.columnCategory
		let added = worksheet.addItem(in: column.id, next: column.items[0].id, before: false)
		worksheet.apply(added.edit)
		#expect(worksheet.itemNames(worksheet.columnCategory) == ["Item B1", "Item B2"])
		#expect(worksheet.columnCategory.items[1].id == added.item)
	}

	@Test func addingBeforeItemInsertsInFront() {
		var worksheet = Model.makeNew().worksheets[0]
		let row = worksheet.rowCategory
		worksheet.apply(worksheet.addItem(in: row.id, next: row.items[0].id, before: true).edit)
		#expect(worksheet.itemNames(worksheet.rowCategory) == ["Item A2", "Item A1"])
	}

	@Test func addingBetweenItemsKeepsStructuralOrder() {
		var worksheet = Model.makeNew().worksheets[0]
		let rowID = worksheet.rowCategory.id
		let first = worksheet.rowCategory.items[0].id
		worksheet.apply(worksheet.addItem(in: rowID, next: first, before: false).edit)
		worksheet.apply(worksheet.addItem(in: rowID, next: first, before: false).edit)
		let last = worksheet.rowCategory.items[2].id
		worksheet.apply(worksheet.addItem(in: rowID, next: last, before: true).edit)
		#expect(worksheet.itemNames(worksheet.rowCategory) == ["Item A1", "Item A3", "Item A4", "Item A2"])
	}

	@Test func defaultNameCounterDoesNotGoBackAfterDelete() throws {
		var worksheet = Model.makeNew().worksheets[0]
		let rowID = worksheet.rowCategory.id
		let first = worksheet.rowCategory.items[0].id
		let added = worksheet.addItem(in: rowID, next: first, before: false)
		worksheet.apply(added.edit)
		worksheet.apply(try worksheet.deleteItems([added.item], in: rowID).edit)
		worksheet.apply(worksheet.addItem(in: rowID, next: first, before: false).edit)
		#expect(worksheet.itemNames(worksheet.rowCategory) == ["Item A1", "Item A3"])
	}

	@Test func defaultNameSkipsNamesAlreadyInUse() throws {
		var worksheet = Model.makeNew().worksheets[0]
		let rowID = worksheet.rowCategory.id
		let columnID = worksheet.columnCategory.id
		let item = worksheet.columnCategory.items[0].id
		worksheet.apply(try #require(try worksheet.renameItem(item, in: columnID, to: "Item A2")))
		worksheet.apply(worksheet.addItem(in: rowID, next: worksheet.rowCategory.items[0].id, before: false).edit)
		#expect(worksheet.itemNames(worksheet.rowCategory) == ["Item A1", "Item A3"])
	}

	@Test func newItemHasEmptyCellsAcrossOtherCategory() {
		var worksheet = Model.makeNew().worksheets[0]
		let rowItem = worksheet.rowCategory.items[0].id
		let columnItem = worksheet.columnCategory.items[0].id
		worksheet.apply(worksheet.setCells([worksheet.key(row: rowItem, column: columnItem): .number(5)])!)
		let added = worksheet.addItem(in: worksheet.rowCategory.id, next: rowItem, before: false)
		worksheet.apply(added.edit)
		let layout = ViewLayout(worksheet: worksheet, view: worksheet.views[0])
		#expect(layout.rows.count == 2)
		#expect(layout.columns.count == 1)
		#expect(worksheet.cells[layout.cellKey(row: 0, column: 0)] == .number(5))
		#expect(worksheet.cells[layout.cellKey(row: 1, column: 0)] == nil)
	}

	@Test func deletingItemRemovesItsCellsAndCountsData() throws {
		var worksheet = Model.makeNew().worksheets[0]
		let rowID = worksheet.rowCategory.id
		let first = worksheet.rowCategory.items[0].id
		let added = worksheet.addItem(in: rowID, next: first, before: false)
		worksheet.apply(added.edit)
		let column = worksheet.columnCategory.items[0].id
		worksheet.apply(worksheet.setCells([
			worksheet.key(row: first, column: column): .number(1),
			worksheet.key(row: added.item, column: column): .text("gone"),
		])!)
		let deleted = try worksheet.deleteItems([added.item], in: rowID)
		#expect(deleted.dataCellCount == 1)
		worksheet.apply(deleted.edit)
		#expect(worksheet.cells.count == 1)
		#expect(worksheet.cells[worksheet.key(row: first, column: column)] == .number(1))
	}

	@Test func deletingEveryItemOfCategoryIsRefused() throws {
		var worksheet = Model.makeNew().worksheets[0]
		let rowID = worksheet.rowCategory.id
		let first = worksheet.rowCategory.items[0].id
		#expect(throws: OperationError.lastItem) {
			try worksheet.deleteItems([first], in: rowID)
		}
		let added = worksheet.addItem(in: rowID, next: first, before: false)
		worksheet.apply(added.edit)
		#expect(throws: OperationError.lastItem) {
			try worksheet.deleteItems([first, added.item], in: rowID)
		}
		#expect(try worksheet.deleteItems([first], in: rowID).dataCellCount == 0)
	}

	@Test func settingSameValueProducesNoEdit() {
		var worksheet = Model.makeNew().worksheets[0]
		let key = worksheet.key(row: worksheet.rowCategory.items[0].id, column: worksheet.columnCategory.items[0].id)
		#expect(worksheet.setCells([key: nil]) == nil)
		worksheet.apply(worksheet.setCells([key: .number(1)])!)
		#expect(worksheet.setCells([key: .number(1)]) == nil)
		#expect(worksheet.setCells([key: .number(2)]) != nil)
	}
}

struct NameRuleTests {
	private func renamed(_ name: String) throws(NameError) -> Worksheet {
		var worksheet = Model.makeNew().worksheets[0]
		let row = worksheet.rowCategory
		if let edit = try worksheet.renameItem(row.items[0].id, in: row.id, to: name) {
			worksheet.apply(edit)
		}
		return worksheet
	}

	@Test func leadingAndTrailingSpacesAreTrimmed() throws {
		let worksheet = try renamed("  Planes ")
		#expect(worksheet.rowCategory.items[0].name == "Planes")
	}

	@Test(arguments: ["", "   "])
	func emptyNameIsRefused(_ name: String) {
		#expect(throws: NameError.empty) {
			try renamed(name)
		}
	}

	@Test(arguments: ["Two\nlines", "Two\rlines", "Two\u{2028}lines"])
	func nameWithLineBreakIsRefused(_ name: String) {
		#expect(throws: NameError.lineBreak) {
			try renamed(name)
		}
	}

	@Test(arguments: ["Item B1", "item b1", "ITEM B1"])
	func nameOfItemInOtherCategoryIsRefusedRegardlessOfCase(_ name: String) {
		#expect(throws: NameError.inUse(name)) {
			try renamed(name)
		}
	}

	@Test(arguments: ["Category A", "category b"])
	func categoryNameIsRefusedAsItemName(_ name: String) {
		#expect(throws: NameError.inUse(name)) {
			try renamed(name)
		}
	}

	@Test func duplicateNameInSameCategoryIsRefused() throws {
		var worksheet = try renamed("Planes")
		let row = worksheet.rowCategory
		let added = worksheet.addItem(in: row.id, next: row.items[0].id, before: false)
		worksheet.apply(added.edit)
		#expect(throws: NameError.inUse("PLANES")) {
			try worksheet.renameItem(added.item, in: row.id, to: "PLANES")
		}
	}

	@Test func namesDifferingInDiacriticsAreDistinct() throws {
		var worksheet = try renamed("Ole")
		let column = worksheet.columnCategory
		let edit = try worksheet.renameItem(column.items[0].id, in: column.id, to: "Olé")
		worksheet.apply(try #require(edit))
		#expect(worksheet.columnCategory.items[0].name == "Olé")
	}

	@Test func renamingToOwnNameIsAllowed() throws {
		let worksheet = Model.makeNew().worksheets[0]
		let row = worksheet.rowCategory
		#expect(try worksheet.renameItem(row.items[0].id, in: row.id, to: "Item A1") == nil)
		#expect(try worksheet.renameItem(row.items[0].id, in: row.id, to: "item a1") != nil)
	}
}

struct UndoTests {
	/// Applying an edit and then its inverse restores the worksheet exactly,
	/// and applying the inverse of the inverse redoes the edit.
	private func expectReversible(_ worksheet: Worksheet, _ edit: WorksheetEdit, sourceLocation: SourceLocation = #_sourceLocation) {
		var changed = worksheet
		let undo = changed.apply(edit)
		let after = changed
		#expect(changed != worksheet, "Edit changed nothing", sourceLocation: sourceLocation)
		let redo = changed.apply(undo)
		#expect(changed == worksheet, "Undo did not restore", sourceLocation: sourceLocation)
		changed.apply(redo)
		#expect(changed == after, "Redo did not reapply", sourceLocation: sourceLocation)
	}

	private func sample() -> Worksheet {
		var worksheet = Model.makeNew().worksheets[0]
		let row = worksheet.rowCategory
		let added = worksheet.addItem(in: row.id, next: row.items[0].id, before: false)
		worksheet.apply(added.edit)
		let column = worksheet.columnCategory.items[0].id
		worksheet.apply(worksheet.setCells([
			worksheet.key(row: row.items[0].id, column: column): .number(740),
			worksheet.key(row: added.item, column: column): .text("x"),
		])!)
		return worksheet
	}

	@Test func undoAddItemRestoresStructureAndCounter() {
		let worksheet = sample()
		let row = worksheet.rowCategory
		expectReversible(worksheet, worksheet.addItem(in: row.id, next: row.items[0].id, before: true).edit)
	}

	@Test func undoDeleteItemRestoresItemPositionAndCells() throws {
		let worksheet = sample()
		let row = worksheet.rowCategory
		expectReversible(worksheet, try worksheet.deleteItems([row.items[0].id], in: row.id).edit)
	}

	@Test func undoRenameRestoresOldName() throws {
		let worksheet = sample()
		let column = worksheet.columnCategory
		expectReversible(worksheet, try #require(try worksheet.renameItem(column.items[0].id, in: column.id, to: "This Year")))
	}

	@Test func undoEnterValueRestoresPreviousCells() {
		let worksheet = sample()
		let row = worksheet.rowCategory
		let column = worksheet.columnCategory.items[0].id
		let edit = worksheet.setCells([
			worksheet.key(row: row.items[0].id, column: column): .number(1),
			worksheet.key(row: row.items[1].id, column: column): nil,
		])
		expectReversible(worksheet, edit!)
	}

	@Test func undoModelEditTargetsItsWorksheet() {
		var model = Model.makeNew()
		let original = model
		let worksheet = model.worksheets[0]
		let row = worksheet.rowCategory
		let edit = ModelEdit(worksheet: worksheet.id, edit: worksheet.addItem(in: row.id, next: row.items[0].id, before: false).edit)
		#expect(edit.changesStructure)
		let undo = model.apply(edit)
		model.apply(undo)
		#expect(model == original)
	}
}
