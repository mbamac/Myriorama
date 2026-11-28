// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation
import MyrioramaCore
import Testing
@testable import Myriorama

/// Categories, pages, selections and keyboard navigation of a window's
/// session, on the travel example built through the session.
@MainActor
struct StructureSessionTests {
	let document = MyrioramaDocument()
	let undoManager = UndoManager()
	let session: WorksheetSession

	init() {
		undoManager.groupsByEvent = false
		document.undoManager = undoManager
		session = WorksheetSession(document: document)
	}

	private func action(_ body: () -> Void) {
		undoManager.beginUndoGrouping()
		body()
		undoManager.endUndoGrouping()
	}

	private var worksheet: Worksheet {
		session.worksheet
	}

	private func category(_ name: String) -> CategoryID {
		worksheet.categories.first { $0.name == name }!.id
	}

	private func item(_ name: String) -> ItemID {
		worksheet.categories.lazy.flatMap(\.items).first { $0.name == name }!.id
	}

	private func categoryOf(_ name: String) -> CategoryID {
		worksheet.categories.first { $0.items.contains { $0.name == name } }!.id
	}

	private func click(_ name: String, modifiers: ClickModifiers = []) {
		let categoryID = categoryOf(name)
		session.clickItem(item(name), of: categoryID, occurrence: session.layout.firstOccurrence(of: item(name), in: categoryID) ?? 0, modifiers: modifiers)
	}

	private func type(_ text: String) {
		action {
			session.beginEditing(replacingWith: text)
			session.commitEditing()
		}
	}

	private func rename(_ name: String, to newName: String) {
		click(name)
		type(newName)
	}

	/// Value of the cell named by its items in any order of categories.
	private func value(_ names: String...) -> CellValue? {
		let wanted = Set(names.map(item))
		let key = CellKey(worksheet.categories.map { category in category.items.first { wanted.contains($0.id) }!.id })
		return worksheet.cells[key]
	}

	/// T2 and T4 without formulas: travel by year, then countries.
	private func buildCountries() {
		rename("Item A1", to: "Planes")
		rename("Item B1", to: "This Year")
		action {
			session.addItem(before: false)
			session.editor?.text = "Next Year"
			session.commitEditing()
		}
		action {
			session.commitGridAdd(rows: 2, columns: 0)
		}
		rename("Item A2", to: "Trains")
		rename("Item A3", to: "Automobiles")
		session.select(.cell(session.layout.cellKey(row: 0, column: 0)))
		for entry in ["740", "140", "640"] {
			action {
				session.beginEditing(replacingWith: entry)
				session.commitEditing(thenMove: .down)
			}
		}
		session.clickTile(worksheet.categories[0].id)
		type("Travel")
		session.clickTile(worksheet.categories[1].id)
		type("Hours")
		session.clickTile(category("Travel"))
		action {
			session.addCategory()
			session.editor?.text = "Country"
			session.commitEditing()
		}
		rename("Item C1", to: "Canada")
		for country in ["Japan", "France", "Germany"] {
			action {
				session.addItem(before: false)
				session.editor?.text = country
				session.commitEditing()
			}
		}
		let data: [(String, [Double])] = [("Japan", [430, 290, 150]), ("France", [320, 460, 210]), ("Germany", [425, 430, 325])]
		for (country, values) in data {
			for (travel, number) in zip(["Planes", "Trains", "Automobiles"], values) {
				let key = CellKey(worksheet.categories.map { category in
					category.items.first { [item(country), item(travel), item("This Year")].contains($0.id) }!.id
				})
				session.select(.cell(key))
				type(String(Int(number)))
			}
		}
	}

	@Test func draggingBackIntoTheCellsRemovesTrailingEmptyItemsInOneStep() {
		let before = session.selection
		action {
			session.commitGridAdd(rows: 4, columns: 2)
		}
		// Adding leaves the selection where it was.
		#expect(session.selection == before)
		#expect(worksheet.categories[0].items.map(\.name) == ["Item A1", "Item A2", "Item A3", "Item A4", "Item A5"])
		#expect(worksheet.categories[1].items.map(\.name) == ["Item B1", "Item B2", "Item B3"])
		session.select(.cell(CellKey([item("Item A3"), item("Item B1")])))
		type("7")

		// A filled item stops the removal; one item of a category stays.
		session.previewGridRemove(rows: 4, columns: 5)
		#expect(session.gridRemoval == GridRemovePreview(rows: 2, columns: 2))
		session.cancelGridAdd()
		#expect(session.gridRemoval == nil)
		#expect(worksheet.categories[0].items.count == 5)

		// A selection in removed items goes to the last ones that stay.
		session.select(.cell(CellKey([item("Item A5"), item("Item B3")])))
		let lastRow = item("Item A3")
		let lastColumn = item("Item B1")
		session.previewGridRemove(rows: 4, columns: 5)
		action {
			session.commitGridRemove(rows: 4, columns: 5)
		}
		#expect(session.gridRemoval == nil)
		#expect(worksheet.categories[0].items.map(\.name) == ["Item A1", "Item A2", "Item A3"])
		#expect(worksheet.categories[1].items.map(\.name) == ["Item B1"])
		#expect(session.selection == .cell(CellKey([lastRow, lastColumn])))
		#expect(undoManager.undoActionName == String(localized: Strings.actionDeleteItems))
		// The filled row stopped the drag: the status bar says why.
		#expect(session.message?.text.key == Strings.removeStoppedAtData.key)
		undoManager.undo()
		#expect(worksheet.categories[0].items.count == 5)
		#expect(worksheet.categories[1].items.count == 3)

		// Selected items that stay remain selected.
		let rows = worksheet.categories[0]
		let selected = ["Item A2", "Item A3", "Item A4", "Item A5"].map(item)
		session.select(.items(ItemSelection(category: rows.id, items: selected, active: item("Item A5"))))
		action {
			session.commitGridRemove(rows: 2, columns: 0)
		}
		guard case .items(let remaining) = session.selection else {
			Issue.record("The selection is not of items")
			return
		}
		#expect(remaining.items == [item("Item A2"), item("Item A3")])
		#expect(remaining.active == item("Item A3"))
		// Exactly as far as the drag went: no message.
		#expect(session.message == nil)
		undoManager.undo()

		// Fewer rows than the empty ones remove only those.
		action {
			session.commitGridRemove(rows: 1, columns: 0)
		}
		#expect(worksheet.categories[0].items.map(\.name) == ["Item A1", "Item A2", "Item A3", "Item A4"])
		#expect(undoManager.undoActionName == String(localized: Strings.actionDeleteItem))
	}

	@Test func draggingInWorksheetGridPreviewsAndAddsItemsInOneStep() {
		rename("Item A1", to: "Planes")
		session.previewGridAdd(rows: 2, columns: 1)
		#expect(session.gridPreview?.rowNames == ["Item A2", "Item A3"])
		#expect(session.gridPreview?.columnNames == ["Item B2"])
		session.cancelGridAdd()
		#expect(session.gridPreview == nil)
		#expect(worksheet.categories[0].items.count == 1)
		session.previewGridAdd(rows: 2, columns: 1)
		action {
			session.commitGridAdd(rows: 2, columns: 1)
		}
		#expect(session.gridPreview == nil)
		#expect(worksheet.categories[0].items.map(\.name) == ["Planes", "Item A2", "Item A3"])
		#expect(worksheet.categories[1].items.map(\.name) == ["Item B1", "Item B2"])
		undoManager.undo()
		#expect(worksheet.categories[0].items.map(\.name) == ["Planes"])
		#expect(worksheet.categories[1].items.map(\.name) == ["Item B1"])
	}

	@Test func countriesExampleKeepsDataAndNamesCells() {
		buildCountries()
		#expect(worksheet.categories.map(\.name) == ["Travel", "Hours", "Country"])
		#expect(session.view.rows == [category("Country"), category("Travel")])
		let expected: [(String, [Double])] = [
			("Canada", [740, 140, 640]), ("Japan", [430, 290, 150]), ("France", [320, 460, 210]), ("Germany", [425, 430, 325]),
		]
		for (country, numbers) in expected {
			for (travel, number) in zip(["Planes", "Trains", "Automobiles"], numbers) {
				#expect(value(country, travel, "This Year") == .number(number), "\(country):This Year:\(travel)")
			}
		}
		#expect(value("Japan", "Planes", "Next Year") == nil)
		session.select(.cell(session.layout.cellKey(row: 7, column: 0)))
		#expect(session.selectionName == "France:This Year:Trains")
	}

	@Test func pivotKeepsCellValuesAndShowsOnePage() {
		buildCountries()
		action {
			session.moveCategory(category("Travel"), to: .columns, at: 0)
		}
		#expect(session.view.columns == [category("Travel"), category("Hours")])
		#expect(session.layout.rows.map { $0[0] } == ["Canada", "Japan", "France", "Germany"].map(item))
		#expect(session.layout.columns.map { $0 } == ["Planes", "Trains", "Automobiles"].flatMap { travel in
			["This Year", "Next Year"].map { [item(travel), item($0)] }
		})
		#expect(value("France", "Trains", "This Year") == .number(460))
		action {
			session.moveCategory(category("Travel"), to: .pages)
		}
		#expect(session.layout.pages == [item("Planes")])
		session.stepPage(forward: true, of: category("Travel"))
		#expect(session.layout.pages == [item("Trains")])
		#expect(worksheet.cells[session.layout.cellKey(row: 2, column: 0)] == .number(460))
		#expect(undoManager.canUndo)
		undoManager.undo()
		#expect(session.view.pages.isEmpty)
	}

	@Test func refinedSelectionIsNamedByBothItems() {
		buildCountries()
		click("Planes")
		click("This Year", modifiers: .shift)
		#expect(session.selectionName == "Planes:This Year")
		let coverage = SelectionCoverage(selection: session.resolvedSelection, layout: session.layout, worksheet: worksheet)
		#expect(session.layout.rows.indices.filter { coverage.coversCell(row: $0, column: 0) } == [0, 3, 6, 9])
		#expect(!coverage.coversCell(row: 0, column: 1))
	}

	@Test func returnOnTileAddsCategoryAndDeleteExplainsWhenItHasItems() {
		buildCountries()
		session.clickTile(category("Country"))
		action {
			session.deleteSelection()
		}
		#expect(session.message?.kind == .refused)
		#expect(worksheet.categories.count == 3)
		session.clickTile(category("Hours"))
		action {
			session.addCategory()
			session.cancelEditing()
		}
		#expect(session.view.columns.first == category("Category D"))
		session.clickTile(category("Category D"))
		action {
			session.deleteSelection()
		}
		#expect(worksheet.categories.count == 3)
	}

	@Test func keyboardNavigationReachesEdgesAndExtends() {
		buildCountries()
		session.select(.cell(session.layout.cellKey(row: 5, column: 1)))
		session.jump(.first)
		#expect(session.resolvedSelection == .cell(session.layout.cellKey(row: 0, column: 0)))
		session.jump(.last)
		#expect(session.resolvedSelection == .cell(session.layout.cellKey(row: 11, column: 1)))
		session.jump(.edge(.up))
		#expect(session.resolvedSelection == .cell(session.layout.cellKey(row: 0, column: 1)))
		session.move(.down, extending: true)
		session.move(.down, extending: true)
		#expect(session.resolvedSelection == .cells(active: session.layout.cellKey(row: 0, column: 1), corner: session.layout.cellKey(row: 2, column: 1)))
		session.jump(.first, extending: true)
		#expect(session.resolvedSelection == .cells(active: session.layout.cellKey(row: 0, column: 1), corner: session.layout.cellKey(row: 0, column: 0)))
	}

	@Test func arrowsWalkThroughHeaderLevels() {
		buildCountries()
		session.select(.cell(session.layout.cellKey(row: 7, column: 0)))
		session.move(.left)
		#expect(session.selectedItems?.active == item("Trains"))
		#expect(session.selectedItems?.occurrence == 7)
		session.move(.left)
		#expect(session.selectedItems?.active == item("France"))
		session.move(.down)
		#expect(session.selectedItems?.active == item("Germany"))
		session.move(.right)
		#expect(session.selectedItems?.active == item("Planes"))
		#expect(session.selectedItems?.occurrence == 9)
		session.jump(.last)
		#expect(session.selectedItems?.active == item("Automobiles"))
		#expect(session.selectedItems?.occurrence == 11)
	}

	@Test func arrowsReachTilesAndComeBack() {
		buildCountries()
		click("France")
		session.move(.left)
		#expect(session.selectedCategory == category("Country"))
		session.move(.right)
		#expect(session.selectedCategory == category("Travel"))
		session.move(.left)
		session.move(.left)
		#expect(session.selectedCategory == category("Hours"))
		session.move(.down)
		#expect(session.selectedItems?.active == item("This Year"))
		session.select(.category(category("Country")))
		session.move(.up)
		#expect(session.selectedItems?.active == item("Canada"))
	}

	@Test func selectAllAndNamesOnly() {
		buildCountries()
		click("Japan")
		session.selectAll()
		#expect(session.selectedItems?.items.count == 4)
		session.restrictItemSelection(to: .namesOnly)
		#expect(session.selectedItems?.scope == .namesOnly)
		session.selectAllCells()
		let coverage = SelectionCoverage(selection: session.resolvedSelection, layout: session.layout, worksheet: worksheet)
		#expect(coverage.coversCell(row: 11, column: 1))
	}

	@Test func renameSelectsWholeNameAndEditKeepsIt() {
		click("Item A1")
		session.beginEditing(selectingAll: true)
		#expect(session.editor?.selectsAll == true)
		#expect(session.editor?.text == "Item A1")
		session.cancelEditing()
		session.beginEditing()
		#expect(session.editor?.selectsAll == false)
		session.cancelEditing()
		session.clickTile(worksheet.categories[0].id)
		session.beginEditing(selectingAll: true)
		#expect(session.editor?.selectsAll == true)
		#expect(session.editor?.target == .category(worksheet.categories[0].id))
	}

	@Test func createItemsAddsSeriesNextToSelection() {
		rename("Item B1", to: "Jan")
		action {
			#expect(session.createItems(count: 3, firstName: "", before: false))
		}
		#expect(worksheet.categories[1].items.map(\.name) == ["Jan", "Feb", "Mar", "Apr"])
		#expect(session.selectedItems?.items.count == 3)
		undoManager.undo()
		#expect(worksheet.categories[1].items.map(\.name) == ["Jan"])
	}

	@Test func shownPageIsSavedWithoutUndo() throws {
		buildCountries()
		action {
			session.moveCategory(category("Travel"), to: .pages)
		}
		let undoCount = undoManager.canUndo
		session.stepPage(forward: true)
		#expect(undoManager.canUndo == undoCount)
		let saved = try document.snapshot(contentType: .myrioramaDocument)
		#expect(saved.worksheets[0].views[0].pageItems[category("Travel")] == item("Trains"))
	}

	/// Undo while a new category is being named takes the category away;
	/// a click elsewhere then closes the field instead of renaming nothing.
	@Test func undoWhileNamingNewCategoryClosesTheField() {
		let names = worksheet.categories.map(\.name)
		action {
			session.addCategory()
		}
		#expect(worksheet.categories.count == names.count + 1)
		session.editor?.text = "Country"
		undoManager.undo()
		#expect(worksheet.categories.map(\.name) == names)
		session.clickCell(row: 0, column: 0, modifiers: [])
		#expect(session.editor == nil)
		#expect(worksheet.categories.map(\.name) == names)
	}

	// MARK: Groups

	private func shiftClick(_ name: String) {
		click(name, modifiers: .shift)
	}

	/// France and Germany grouped and named Europe, as in T6.
	private func groupEurope() {
		click("France")
		shiftClick("Germany")
		action {
			session.createItemGroup()
		}
		action {
			session.editor?.text = "Europe"
			session.commitEditing()
		}
	}

	private func group(_ name: String) -> GroupID {
		worksheet.categories.lazy.flatMap(\.groups).first { $0.name == name }!.id
	}

	@Test func groupingStartsNamingTheGroup() {
		buildCountries()
		click("France")
		shiftClick("Germany")
		action {
			session.createItemGroup()
		}
		guard case .group(_, let id, _) = session.editor?.target else {
			Issue.record("No group name field")
			return
		}
		#expect(session.editor?.text == "Group C5")
		#expect(session.editor?.selectsAll == true)
		action {
			session.editor?.text = "Europe"
			session.commitEditing()
		}
		#expect(worksheet.categories[2].group(id)?.name == "Europe")
		#expect(session.selectedItems?.activeGroup == id)
		#expect(session.selectionName == "Europe")
		#expect(String(localized: session.deleteCommandName) == String(localized: Strings.deleteGroup))
	}

	@Test func groupSummaryAddsTotalAndFormula() {
		buildCountries()
		groupEurope()
		#expect(session.canAddGroupSummary)
		session.requestGroupSummary()
		let request = try! #require(session.groupSummaryRequest)
		action {
			session.addGroupSummary(.total, to: request)
		}
		#expect(session.groupSummaryRequest == nil)
		#expect(worksheet.formulas.map(\.text) == ["Europe.Total = GROUPSUM(Europe)", ""])
		let total = worksheet.categories[2].group(group("Europe"))!.summary!
		let key = CellKey([item("Planes"), item("This Year"), total])
		#expect(session.calculation.value(at: key, in: worksheet) == .number(745))
		#expect(undoManager.undoActionName == String(localized: Strings.actionAddGroupSummary))
		#expect(!session.canAddGroupSummary)
		undoManager.undo()
		#expect(worksheet.categories[2].items.map(\.name) == ["Canada", "Japan", "France", "Germany"])
	}

	@Test func collapsingNeedsASummaryAndHidesTheMembers() {
		buildCountries()
		groupEurope()
		session.setGroupCollapsed(true)
		#expect(session.message.map { String(localized: $0.text) } == String(localized: Strings.collapseNeedsSummary))
		session.requestGroupSummary()
		action {
			session.addGroupSummary(.total, to: session.groupSummaryRequest!)
		}
		let rows = session.layout.rows.count
		#expect(session.canCollapseGroup)
		action {
			session.setGroupCollapsed(true)
		}
		#expect(session.layout.rows.count == rows - 6)
		#expect(session.canExpandGroup)
		undoManager.undo()
		#expect(session.layout.rows.count == rows)
	}

	@Test func ungroupingRewritesTheSummaryFormula() {
		buildCountries()
		groupEurope()
		session.requestGroupSummary()
		action {
			session.addGroupSummary(.total, to: session.groupSummaryRequest!)
		}
		let europe = group("Europe")
		session.clickMember(.group(europe), of: category("Country"), occurrence: session.layout.firstOccurrence(of: europe, in: category("Country"))!, modifiers: [])
		action {
			session.ungroupItems()
		}
		#expect(worksheet.categories[2].groups.isEmpty)
		#expect(worksheet.formulas.map(\.text) == ["Total = GROUPSUM(France .. Germany)", ""])
		#expect(session.selectedItems?.groups == [])
	}

	@Test func deletingAGroupDeletesItsItems() {
		buildCountries()
		groupEurope()
		action {
			session.deleteSelection()
		}
		#expect(worksheet.categories[2].items.map(\.name) == ["Canada", "Japan"])
		#expect(worksheet.categories[2].groups.isEmpty)
		#expect(undoManager.undoActionName == String(localized: Strings.actionDeleteGroup))
		undoManager.undo()
		#expect(worksheet.categories[2].groups.count == 1)
	}

	@Test func deletingSeveralItemsIsNamedInThePlural() {
		buildCountries()
		click("Automobiles")
		#expect(String(localized: session.deleteCommandName) == "Delete Item")
		click("Planes")
		click("Trains", modifiers: .shift)
		#expect(String(localized: session.deleteCommandName) == "Delete Items")
		action {
			session.deleteSelection()
		}
		#expect(worksheet.categories[0].items.map(\.name) == ["Automobiles"])
		#expect(undoManager.undoActionName == String(localized: Strings.actionDeleteItems))
	}

	@Test func arrowsReachTheGroupNameAndBack() {
		buildCountries()
		groupEurope()
		click("France")
		session.move(.left)
		#expect(session.selectedItems?.activeGroup == group("Europe"))
		session.move(.right)
		#expect(session.selectedItems?.active == item("France"))
		#expect(session.selectedItems?.activeGroup == nil)
	}

	@Test func automaticSummaryComesWithTheGroup() {
		let suite = "MyrioramaTests.\(UUID().uuidString)"
		let defaults = UserDefaults(suiteName: suite)!
		defer {
			defaults.removePersistentDomain(forName: suite)
		}
		defaults.set(AutomaticGroupSummary.total.rawValue, forKey: SettingsKey.automaticGroupSummary)
		session.settings = defaults
		buildCountries()
		groupEurope()
		#expect(worksheet.formulas.map(\.text) == ["Europe.Total = GROUPSUM(Europe)", ""])
		// The group and its summary go in one step, before the rename.
		undoManager.undo()
		undoManager.undo()
		#expect(worksheet.categories[2].groups.isEmpty)
		#expect(worksheet.categories[2].items.count == 4)
	}
}
