// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation
import Testing
@testable import MyrioramaCore

/// Countries outer to Travel in the rows, with a second view.
private func sheetWithSecondView() throws -> (Worksheet, ViewID) {
	var worksheet = try makeCountryModel().worksheets[0]
	let added = try worksheet.addView(copying: worksheet.views[0])
	worksheet.apply(added.edit)
	return (worksheet, added.view)
}

private func hide(_ names: [String], of categoryName: String, in worksheet: inout Worksheet, view: ViewID, refinements: [ItemSelection.Refinement] = []) throws {
	let category = worksheet.named(categoryName)
	let items = names.map { worksheet.item($0) }
	let selection = Selection.items(ItemSelection(category: category.id, items: items, active: items[0], refinements: refinements))
	worksheet.apply(try worksheet.hiding(selection, in: worksheet.view(view)!))
}

private func layout(_ worksheet: Worksheet, _ view: ViewID) -> ViewLayout {
	ViewLayout(worksheet: worksheet, view: worksheet.view(view)!)
}

struct ViewTests {
	@Test func newViewIsANamedCopyOfTheCurrentView() throws {
		var worksheet = try makeCountryModel().worksheets[0]
		let first = worksheet.views[0].id
		try hide(["Japan"], of: "Country", in: &worksheet, view: first)
		let added = try worksheet.addView(copying: worksheet.views[0])
		worksheet.apply(added.edit)
		let copy = try #require(worksheet.view(added.view))
		#expect(copy.name == "View2")
		#expect(copy.arrangement == worksheet.views[0].arrangement)
		#expect(copy.hidden == worksheet.views[0].hidden)
		#expect(worksheet.views.map(\.id) == [first, added.view])
	}

	@Test func newViewTakesTheSmallestFreeNumber() throws {
		var (worksheet, second) = try sheetWithSecondView()
		worksheet.apply(try #require(try worksheet.renameView(worksheet.views[0].id, to: "Full Report")))
		let third = try worksheet.addView(copying: worksheet.views[0])
		worksheet.apply(third.edit)
		#expect(worksheet.view(third.view)?.name == "View1")
		#expect(worksheet.view(second)?.name == "View2")
	}

	@Test func aWorksheetHasAtMostSixteenViews() throws {
		var worksheet = try makeCountryModel().worksheets[0]
		for _ in 1..<16 {
			worksheet.apply(try worksheet.addView(copying: worksheet.views[0]).edit)
		}
		#expect(worksheet.views.count == 16)
		#expect(!worksheet.canAddView)
		#expect(throws: ViewOperationError.viewLimit) {
			try worksheet.addView(copying: worksheet.views[0])
		}
	}

	@Test func viewNamesAreUniqueInTheirWorksheet() throws {
		let (worksheet, second) = try sheetWithSecondView()
		#expect(throws: ViewOperationError.viewNameInUse("view1")) {
			try worksheet.renameView(second, to: "view1")
		}
		#expect(throws: ViewOperationError.name(.empty)) {
			try worksheet.renameView(second, to: " ")
		}
	}

	@Test func changingOneViewLeavesTheOtherAsItWas() throws {
		var (worksheet, second) = try sheetWithSecondView()
		let first = worksheet.views[0].id
		let before = layout(worksheet, first)
		let country = worksheet.named("Country").id
		worksheet.apply(try #require(try worksheet.moveCategory(country, in: second, to: .columns, at: 0)))
		try hide(["Canada"], of: "Country", in: &worksheet, view: second)
		#expect(layout(worksheet, first).rows == before.rows)
		#expect(layout(worksheet, first).columns == before.columns)
		#expect(layout(worksheet, second).columns.count == 6)
	}

	@Test func dataIsSharedByAllViews() throws {
		var (worksheet, second) = try sheetWithSecondView()
		let first = worksheet.views[0].id
		let key = layout(worksheet, second).cellKey(row: 0, column: 0)
		worksheet.apply(try #require(worksheet.setCells([key: .number(7)])))
		let position = try #require(layout(worksheet, first).position(of: key))
		#expect(worksheet.cells[layout(worksheet, first).cellKey(row: position.row, column: position.column)] == .number(7))
	}

	@Test func collapsingAGroupInOneViewLeavesTheOtherExpanded() throws {
		var (worksheet, second) = try sheetWithSecondView()
		let first = worksheet.views[0].id
		_ = try worksheet.group(["France", "Germany"], in: "Country", as: "Europe")
		_ = try worksheet.addSummary(.total, to: "Europe", in: "Country")
		let europe = worksheet.groupID("Europe", in: "Country")
		worksheet.apply(try #require(try worksheet.setCollapsed([europe], in: worksheet.named("Country").id, view: second, collapsed: true)))
		#expect(layout(worksheet, second).rows.count == 9)
		#expect(layout(worksheet, first).rows.count == 15)
	}

	@Test func creatingAndDeletingAViewIsUndone() throws {
		var model = try makeCountryModel()
		let sheet = model.worksheets[0].id
		let original = model
		let added = try model.worksheets[0].addView(copying: model.worksheets[0].views[0])
		let undoAdd = model.apply(.worksheet(sheet, added.edit))
		let deletion = try model.deleteView(added.view, of: sheet)
		let undoDelete = model.apply(deletion)
		#expect(model.worksheets[0].views.count == 1)
		model.apply(undoDelete)
		#expect(model.worksheets[0].views.count == 2)
		model.apply(undoAdd)
		#expect(model == original)
	}

	@Test func deletingTheOnlyViewDeletesItsWorksheetButNotTheLast() throws {
		var model = try makeCountryModel()
		let first = model.worksheets[0]
		#expect(throws: ViewOperationError.lastWorksheet) {
			try model.deleteView(first.views[0].id, of: first.id)
		}
		model.apply(model.addWorksheet().edit)
		let undo = model.apply(try model.deleteView(first.views[0].id, of: first.id))
		#expect(model.worksheets.count == 1)
		model.apply(undo)
		#expect(model.worksheets[0] == first)
	}

	@Test func renamingAViewKeepsTheWorksheetNameAndIsUndone() throws {
		var (worksheet, _) = try sheetWithSecondView()
		let first = worksheet.views[0].id
		let undo = worksheet.apply(try #require(try worksheet.renameView(first, to: "Full Report")))
		#expect(worksheet.view(first)?.name == "Full Report")
		#expect(worksheet.name == "Worksheet1")
		worksheet.apply(undo)
		#expect(worksheet.view(first)?.name == "View1")
	}

	@Test func renamingAWorksheetIsRefusedWhenAnotherHasTheName() throws {
		var model = try makeCountryModel()
		model.apply(model.addWorksheet().edit)
		#expect(throws: ViewOperationError.worksheetNameInUse("worksheet2")) {
			try model.renamingWorksheet(model.worksheets[0].id, to: "worksheet2")
		}
		let edit = try #require(try model.renamingWorksheet(model.worksheets[0].id, to: "Travel"))
		model.apply(edit)
		#expect(model.worksheets[0].name == "Travel")
	}

	@Test func notesBelongToViewsAndAreCut() throws {
		var worksheet = try makeCountryModel().worksheets[0]
		let view = worksheet.views[0].id
		worksheet.apply(try #require(worksheet.settingNote("Report for the board", of: view)))
		#expect(worksheet.view(view)?.note == "Report for the board")
		#expect(worksheet.settingNote("Report for the board", of: view) == nil)
		let long = String(repeating: "x", count: ViewLimits.noteLength + 5)
		worksheet.apply(try #require(worksheet.settingNote(long, of: view)))
		#expect(worksheet.view(view)?.note.count == ViewLimits.noteLength)
	}

	@Test func defaultViewSettings() {
		let settings = ViewSettings()
		#expect(settings.rowItemNames && settings.columnItemNames && settings.pageItemNames)
		#expect(settings.itemMarkers && settings.itemGridLines && settings.cellGridLines && settings.worksheetGrid && settings.categoryTiles)
		#expect(!settings.pageBreaks)
		#expect(settings.rowLayout == .block)
		#expect(settings.applyStylesToAllViews && settings.autoMarkCalculatingFormulas)
	}
}

struct HidingTests {
	@Test func hiddenItemsLeaveTheViewWithAMarker() throws {
		var (worksheet, second) = try sheetWithSecondView()
		let first = worksheet.views[0].id
		try hide(["Canada", "Japan"], of: "Country", in: &worksheet, view: second)
		let shown = layout(worksheet, second)
		#expect(shown.rows.count == 6)
		#expect(shown.rows[0][0] == worksheet.item("France"))
		#expect(shown.markers(.rows) == [ViewLayout.ItemMarker(level: 0, position: 0, items: [worksheet.item("Canada"), worksheet.item("Japan")], outer: [])])
		#expect(layout(worksheet, first).rows.count == 12)
		#expect(layout(worksheet, first).markers(.rows).isEmpty)
	}

	@Test func separateHiddenRangesHaveSeparateMarkers() throws {
		var worksheet = try makeCountryModel().worksheets[0]
		let view = worksheet.views[0].id
		try hide(["Japan"], of: "Country", in: &worksheet, view: view)
		try hide(["Germany"], of: "Country", in: &worksheet, view: view)
		let markers = layout(worksheet, view).markers(.rows)
		#expect(markers.map(\.position) == [3, 6])
		#expect(markers.map(\.items) == [[worksheet.item("Japan")], [worksheet.item("Germany")]])
	}

	@Test func anInnerItemHiddenEverywhereHasAMarkerUnderEachOuterItem() throws {
		var worksheet = try makeCountryModel().worksheets[0]
		let view = worksheet.views[0].id
		try hide(["Trains"], of: "Travel", in: &worksheet, view: view)
		let shown = layout(worksheet, view)
		#expect(shown.rows.count == 8)
		#expect(shown.markers(.rows).map(\.position) == [1, 3, 5, 7])
		#expect(shown.markers(.rows).allSatisfy { $0.level == 1 })
	}

	@Test func aRefinedSelectionHidesOnlyThoseOccurrences() throws {
		var worksheet = try makeCountryModel().worksheets[0]
		let view = worksheet.views[0].id
		let country = worksheet.named("Country").id
		try hide(["Planes"], of: "Travel", in: &worksheet, view: view, refinements: [.init(category: country, items: [worksheet.item("Japan")])])
		let shown = layout(worksheet, view)
		#expect(shown.rows.count == 11)
		#expect(shown.headerRange(.rows, level: 0, entry: 3) == 3..<5)
		#expect(shown.headerRange(.rows, level: 0, entry: 5) == 5..<8)
		#expect(shown.rows[3] == [worksheet.item("Japan"), worksheet.item("Trains")])
		#expect(shown.markers(.rows) == [ViewLayout.ItemMarker(level: 1, position: 3, items: [worksheet.item("Planes")], outer: [worksheet.item("Japan")])])
		let names = shown.headerNames(.rows, entries: 0..<11).filter { $0.level == 0 }
		#expect(names.map(\.count) == [3, 2, 3, 3])
	}

	@Test func aRefinementFromAnotherAreaDoesNotNarrow() throws {
		var worksheet = try makeCountryModel().worksheets[0]
		let view = worksheet.views[0].id
		let hours = worksheet.named("Hours").id
		try hide(["Planes"], of: "Travel", in: &worksheet, view: view, refinements: [.init(category: hours, items: [worksheet.item("This Year")])])
		#expect(layout(worksheet, view).rows.count == 8)
	}

	@Test func hidingCellsHidesTheirRows() throws {
		var worksheet = try makeCountryModel().worksheets[0]
		let view = worksheet.views[0].id
		let before = layout(worksheet, view)
		let selection = Selection.cells(active: before.cellKey(row: 4, column: 0), corner: before.cellKey(row: 5, column: 1))
		worksheet.apply(try worksheet.hiding(selection, in: worksheet.view(view)!))
		let shown = layout(worksheet, view)
		#expect(shown.rows.count == 10)
		#expect(shown.rows[3] == [worksheet.item("Japan"), worksheet.item("Planes")])
		#expect(shown.rows[4][0] == worksheet.item("France"))
	}

	/// Deleting the items another view shows, when it hides the rest,
	/// shows the rest there in the same step; undo hides them again.
	@Test func deletingWhatAnotherViewShowsShowsItsHiddenItems() throws {
		var worksheet = try makeCountryModel().worksheets[0]
		let second = try worksheet.addView(copying: worksheet.views[0])
		worksheet.apply(second.edit)
		try hide(["Canada", "Japan"], of: "Country", in: &worksheet, view: second.view)
		let hiddenCount = try #require(worksheet.view(second.view)).hidden.count
		let country = worksheet.named("Country").id
		let before = worksheet
		let deleted = try worksheet.deleteItems([worksheet.item("France"), worksheet.item("Germany")], in: country)
		let undo = worksheet.apply(deleted.edit)
		let view = try #require(worksheet.view(second.view))
		#expect(view.hidden.count == hiddenCount - 2)
		#expect(worksheet.showsSomething(view))
		#expect(!layout(worksheet, second.view).rows.isEmpty)
		worksheet.apply(undo)
		#expect(worksheet == before)
		// Views that still show an item keep their hidden items.
		let fewer = try worksheet.deleteItems([worksheet.item("France")], in: country)
		worksheet.apply(fewer.edit)
		#expect(worksheet.view(second.view)?.hidden.count == hiddenCount)
	}

	@Test func hidingEveryItemOfACategoryIsRefused() throws {
		var worksheet = try makeCountryModel().worksheets[0]
		let view = worksheet.views[0].id
		try hide(["Canada", "Japan"], of: "Country", in: &worksheet, view: view)
		let category = worksheet.named("Country")
		let rest = [worksheet.item("France"), worksheet.item("Germany")]
		let selection = Selection.items(ItemSelection(category: category.id, items: rest, active: rest[0]))
		#expect(throws: ViewOperationError.hidesEverything) {
			try worksheet.hiding(selection, in: worksheet.view(view)!)
		}
	}

	@Test func hiddenItemsStillCountInFormulas() throws {
		var model = try makeCountryModel()
		var worksheet = model.worksheets[0]
		let view = worksheet.views[0].id
		let total = worksheet.addItem(in: worksheet.named("Country").id, next: worksheet.item("Germany"), before: false)
		worksheet.apply(total.edit)
		worksheet.apply(try #require(try worksheet.renameItem(total.item, in: worksheet.named("Country").id, to: "All")))
		worksheet.apply(.setFormulas([Formula(text: "All = Japan + France + Germany"), Formula(text: "")]))
		try hide(["Japan"], of: "Country", in: &worksheet, view: view)
		model.worksheets[0] = worksheet
		let calculation = Calculation()
		calculation.recalculateAll(model)
		let key = worksheet.key(worksheet.item("Planes"), worksheet.item("This Year"), total.item)
		#expect(calculation.value(at: key, in: worksheet) == .number(430 + 320 + 425))
	}

	@Test func showItemsBringsBackTheMarkersInTheSelection() throws {
		var worksheet = try makeCountryModel().worksheets[0]
		let view = worksheet.views[0].id
		try hide(["Japan"], of: "Country", in: &worksheet, view: view)
		try hide(["Germany"], of: "Country", in: &worksheet, view: view)
		let country = worksheet.named("Country").id
		let selection = Selection.items(ItemSelection(category: country, item: worksheet.item("France")))
		let markers = worksheet.markers(in: selection, view: worksheet.view(view)!)
		#expect(markers.count == 2)
		let canada = Selection.items(ItemSelection(category: country, item: worksheet.item("Canada")))
		let near = worksheet.markers(in: canada, view: worksheet.view(view)!)
		#expect(near.map(\.marker.items) == [[worksheet.item("Japan")]])
		worksheet.apply(try #require(worksheet.showing(near, in: worksheet.view(view)!)))
		#expect(worksheet.view(view)?.hidden.map(\.item) == [worksheet.item("Germany")])
	}

	@Test func aMarkerShowsTheOccurrencesHiddenThere() throws {
		var worksheet = try makeCountryModel().worksheets[0]
		let view = worksheet.views[0].id
		let country = worksheet.named("Country").id
		try hide(["Planes"], of: "Travel", in: &worksheet, view: view, refinements: [.init(category: country, items: [worksheet.item("Japan"), worksheet.item("France")])])
		let markers = layout(worksheet, view).markers(.rows)
		#expect(markers.count == 2)
		worksheet.apply(try #require(worksheet.showing([(markers[0], .rows)], in: worksheet.view(view)!)))
		let shown = layout(worksheet, view)
		#expect(shown.rows.count == 11)
		#expect(shown.markers(.rows).first?.outer == [worksheet.item("France")])
	}

	@Test func showAllAndUndo() throws {
		var worksheet = try makeCountryModel().worksheets[0]
		let view = worksheet.views[0].id
		try hide(["Japan", "France"], of: "Country", in: &worksheet, view: view)
		let undo = worksheet.apply(try #require(worksheet.showingAll(in: worksheet.view(view)!)))
		#expect(layout(worksheet, view).rows.count == 12)
		worksheet.apply(undo)
		#expect(layout(worksheet, view).rows.count == 6)
	}

	@Test func hiddenItemsComeBackWhenTheirCategoryMovesBack() throws {
		var worksheet = try makeCountryModel().worksheets[0]
		let view = worksheet.views[0].id
		let travel = worksheet.named("Travel").id
		let country = worksheet.named("Country").id
		try hide(["Planes"], of: "Travel", in: &worksheet, view: view, refinements: [.init(category: country, items: [worksheet.item("Japan")])])
		worksheet.apply(try #require(try worksheet.moveCategory(travel, in: view, to: .columns, at: 0)))
		#expect(layout(worksheet, view).columns.count == 6)
		worksheet.apply(try #require(try worksheet.moveCategory(travel, in: view, to: .rows, at: 1)))
		#expect(layout(worksheet, view).rows.count == 11)
	}

	@Test func aCollapsedGroupAndHiddenItemsCombine() throws {
		var worksheet = try makeCountryModel().worksheets[0]
		let view = worksheet.views[0].id
		_ = try worksheet.group(["France", "Germany"], in: "Country", as: "Europe")
		_ = try worksheet.addSummary(.total, to: "Europe", in: "Country")
		let europe = worksheet.groupID("Europe", in: "Country")
		let country = worksheet.named("Country").id
		try hide(["Canada"], of: "Country", in: &worksheet, view: view)
		worksheet.apply(try #require(try worksheet.setCollapsed([europe], in: country, view: view, collapsed: true)))
		let shown = layout(worksheet, view)
		#expect(shown.rows.count == 6)
		#expect(shown.markers(.rows).map(\.items) == [[worksheet.item("Canada")]])
		#expect(shown.firstOccurrence(of: europe, in: country) == 3)
	}

	@Test func hiddenPagesAreNotOffered() throws {
		var worksheet = try makeCountryModel().worksheets[0]
		let view = worksheet.views[0].id
		let country = worksheet.named("Country").id
		worksheet.apply(try #require(try worksheet.moveCategory(country, in: view, to: .pages, at: 0)))
		try hide(["Canada"], of: "Country", in: &worksheet, view: view)
		let shown = layout(worksheet, view)
		#expect(shown.pageChoices == [[worksheet.item("Japan"), worksheet.item("France"), worksheet.item("Germany")]])
		#expect(shown.pages == [worksheet.item("Japan")])
	}

	@Test func theFileKeepsHiddenItemsSettingsAndNotesOfEveryView() throws {
		var model = try makeCountryModel()
		var (worksheet, second) = try sheetWithSecondView()
		let country = worksheet.named("Country").id
		try hide(["Planes"], of: "Travel", in: &worksheet, view: second, refinements: [.init(category: country, items: [worksheet.item("Japan")])])
		var settings = ViewSettings()
		settings.rowLayout = .outline
		settings.categoryTiles = false
		worksheet.apply(.setViewSettings(second, settings))
		worksheet.apply(try #require(worksheet.settingNote("Data entry", of: second)))
		model.worksheets[0] = worksheet
		let read = try FileFormat.decode(try FileFormat.encode(model))
		#expect(read == model)
	}

	@Test func savingLeavesOutHiddenEntriesOfDeletedItems() throws {
		var model = try makeCountryModel()
		var worksheet = model.worksheets[0]
		let view = worksheet.views[0].id
		try hide(["Japan"], of: "Country", in: &worksheet, view: view)
		let undo = worksheet.apply(try worksheet.deleteItems([worksheet.item("Japan")], in: worksheet.named("Country").id).edit)
		#expect(worksheet.view(view)?.hidden.count == 1)
		model.worksheets[0] = worksheet
		let read = try FileFormat.decode(try FileFormat.encode(model))
		#expect(read.worksheets[0].views[0].hidden.isEmpty)
		worksheet.apply(undo)
		#expect(layout(worksheet, view).rows.count == 9)
	}
}

struct OutlineTests {
	@Test func outerNamesStandOnLinesOfTheirOwn() throws {
		let worksheet = try makeCountryModel().worksheets[0]
		let shown = layout(worksheet, worksheet.views[0].id)
		let lines = shown.outlineLines()
		#expect(lines.count == 16)
		guard case .heading(let canada) = lines[0] else {
			Issue.record("The first line is not a heading")
			return
		}
		#expect(canada.member == .item(worksheet.item("Canada")))
		#expect(lines[1] == .row(0))
		#expect(lines[4] == .heading(shown.headerName(.rows, band: 0, entry: 3)!))
	}

	@Test func groupNamesAreHeadingsToo() throws {
		var worksheet = try makeCountryModel().worksheets[0]
		_ = try worksheet.group(["France", "Germany"], in: "Country", as: "Europe")
		let shown = layout(worksheet, worksheet.views[0].id)
		let headings = shown.outlineLines().compactMap { line -> Member? in
			if case .heading(let name) = line {
				return name.member
			}
			return nil
		}
		let europe = worksheet.groupID("Europe", in: "Country")
		#expect(headings == [.item(worksheet.item("Canada")), .item(worksheet.item("Japan")), .group(europe), .item(worksheet.item("France")), .item(worksheet.item("Germany"))])
	}
}

struct WorksheetCopyTests {
	@Test func duplicateSharesNothingWithTheOriginal() throws {
		var model = try makeCountryModel()
		model.worksheets[0].apply(try model.worksheets[0].addView(copying: model.worksheets[0].views[0]).edit)
		let original = model.worksheets[0]
		let duplicated = model.duplicateWorksheet(original.id)
		model.apply(duplicated.edit)
		let copy = try #require(model.worksheet(duplicated.worksheet))
		#expect(copy.name == "Worksheet1 Copy")
		#expect(model.worksheets.map(\.id) == [original.id, copy.id])
		#expect(copy.views.map(\.name) == ["View1", "View2"])
		#expect(Set(copy.categories.flatMap(\.items).map(\.id)).isDisjoint(with: original.categories.flatMap(\.items).map(\.id)))
		#expect(copy.cells.count == original.cells.count)
		let key = copy.key(copy.item("Planes"), copy.item("This Year"), copy.item("Japan"))
		#expect(copy.cells[key] == .number(430))
		#expect(model.duplicateWorksheet(original.id).edit != duplicated.edit)
		model.apply(model.duplicateWorksheet(original.id).edit)
		#expect(model.worksheets[1].name == "Worksheet1 Copy 2")
	}

	@Test func aCopiedViewPastesAsANewWorksheet() throws {
		var model = try makeCountryModel()
		let sheet = model.worksheets[0]
		model.worksheets[0].apply(.setFormulas([Formula(text: "Next Year = This Year * 2"), Formula(text: "B = Other::B"), Formula(text: "")]))
		let copied = try #require(model.copyOfView(sheet.views[0].id, of: sheet.id))
		let data = try WorksheetPasteboard.encode(copied)
		let pasted = try #require(WorksheetPasteboard.decode(data))
		var target = Model.makeNew()
		let result = target.pasteWorksheet(pasted)
		target.apply(result.edit)
		let worksheet = try #require(target.worksheet(result.worksheet))
		#expect(worksheet.name == "Worksheet2")
		#expect(worksheet.views.map(\.name) == ["View1"])
		#expect(worksheet.formulas.map(\.text) == ["Next Year = This Year * 2", "B = Other::B", ""])
		let calculation = Calculation()
		calculation.recalculateAll(target)
		let key = worksheet.key(worksheet.item("Planes"), worksheet.item("Next Year"), worksheet.item("Japan"))
		#expect(calculation.value(at: key, in: worksheet) == .number(860))
		#expect(calculation.checks[worksheet.formulas[1].id]?.problem != nil)
	}
}
