// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation
import MyrioramaCore
import Testing
@testable import Myriorama

/// Cut, Copy and Paste, Data Fill and Sort Items through a window's session,
/// with a clipboard of its own.
@MainActor
struct ClipboardSessionTests {
	let document: MyrioramaDocument
	let undoManager = UndoManager()
	let session: WorksheetSession
	let pasteboard = MemoryPasteboard()
	let defaults = UserDefaults(suiteName: "MyrioramaTests.\(UUID().uuidString)")!

	init() {
		var sheet = Worksheet.makeNew(name: "Sales")
		let rows = sheet.categories[0].id
		let columns = sheet.categories[1].id
		sheet.apply(.renameCategory(rows, "Product"))
		sheet.apply(.renameCategory(columns, "Quarter"))
		sheet.apply(.renameItem(rows, sheet.categories[0].items[0].id, "Cola"))
		sheet.apply(.renameItem(columns, sheet.categories[1].items[0].id, "Q1"))
		for name in ["Rootbeer", "Ginger"] {
			sheet.apply(.insertItem(rows, Item(name: name), index: sheet.categories[0].items.count, cells: [:]))
		}
		for name in ["Q2", "Q3"] {
			sheet.apply(.insertItem(columns, Item(name: name), index: sheet.categories[1].items.count, cells: [:]))
		}
		document = MyrioramaDocument(model: Model(worksheets: [sheet]))
		undoManager.groupsByEvent = false
		document.undoManager = undoManager
		session = WorksheetSession(document: document)
		session.pasteboard = pasteboard
		session.settings = defaults
		session.locale = Locale(identifier: "en_US")
		session.today = { Date(timeIntervalSince1970: 1_780_000_000) }
	}

	private var worksheet: Worksheet {
		session.worksheet
	}

	private func item(_ name: String) -> ItemID {
		worksheet.categories.lazy.flatMap(\.items).first { $0.name == name }!.id
	}

	private func names(_ index: Int) -> [String] {
		worksheet.categories[index].items.map(\.name)
	}

	private func position(_ row: String, _ column: String) -> (Int, Int) {
		(session.layout.rows.firstIndex { $0.contains(item(row)) }!, session.layout.columns.firstIndex { $0.contains(item(column)) }!)
	}

	private func selectCell(_ row: String, _ column: String) {
		let (r, c) = position(row, column)
		session.select(.cell(session.layout.cellKey(row: r, column: c)))
	}

	private func selectCells(_ fromRow: String, _ fromColumn: String, _ toRow: String, _ toColumn: String) {
		let (r1, c1) = position(fromRow, fromColumn)
		let (r2, c2) = position(toRow, toColumn)
		session.select(.cells(active: session.layout.cellKey(row: r1, column: c1), corner: session.layout.cellKey(row: r2, column: c2)))
	}

	private func click(_ name: String, modifiers: ClickModifiers = []) {
		let category = worksheet.categories.first { $0.items.contains { $0.name == name } }!.id
		session.clickItem(item(name), of: category, occurrence: session.layout.firstOccurrence(of: item(name), in: category) ?? 0, modifiers: modifiers)
	}

	private func action(_ body: () -> Void) {
		undoManager.beginUndoGrouping()
		body()
		undoManager.endUndoGrouping()
	}

	private func type(_ text: String, at row: String, _ column: String) {
		selectCell(row, column)
		action {
			session.beginEditing(replacingWith: text)
			session.commitEditing()
		}
	}

	private func value(_ row: String, _ column: String) -> CellValue? {
		worksheet.cells[CellKey([item(row), item(column)])]
	}

	@Test func copiedCellsGoToOtherProgramsAsTabSeparatedText() {
		type("1.5", at: "Cola", "Q1")
		type("Diet", at: "Cola", "Q2")
		type("3", at: "Rootbeer", "Q1")
		selectCells("Cola", "Q1", "Rootbeer", "Q2")
		session.copy()
		#expect(pasteboard.text() == "1.5\tDiet\n3\t")
		guard case .cells(let block) = pasteboard.content() else {
			Issue.record("No cells on the clipboard")
			return
		}
		#expect(block.rowCount == 2 && block.columnCount == 2)
	}

	@Test func textFromAnotherProgramPastesFromTheActiveCell() {
		pasteboard.setText("10\t20\n30\t40\t50\n")
		selectCell("Rootbeer", "Q2")
		action {
			session.paste()
		}
		#expect(value("Rootbeer", "Q2") == .number(10))
		#expect(value("Rootbeer", "Q3") == .number(20))
		#expect(value("Ginger", "Q3") == .number(40))
		// The block was cut to the grid; the status bar says so.
		#expect(session.message?.text.key == Strings.pasteTruncated.key)
		#expect(undoManager.undoActionName == String(localized: Strings.actionPaste))
		undoManager.undo()
		#expect(value("Rootbeer", "Q2") == nil)
	}

	@Test func textFromAnotherProgramTakesTheFormatOfItsEntry() {
		pasteboard.setText("$6,000\t12")
		selectCell("Cola", "Q1")
		action {
			session.paste()
		}
		#expect(value("Cola", "Q1") == .number(6000))
		let resolver = StyleResolver(set: worksheet.styles, worksheet: worksheet)
		#expect(resolver.style(for: CellKey([item("Cola"), item("Q1")])).format != .general)
		#expect(resolver.style(for: CellKey([item("Cola"), item("Q2")])).format == .general)
	}

	@Test func copiedFormulaLinesPasteAsLinesWhereverTheSelectionIs() {
		action {
			session.performEdit(.setFormulas([Formula(text: "Q3 = Q1 + Q2"), Formula(text: "")]), Strings.actionEditFormula)
		}
		session.clickFormula(worksheet.formulas[0].id, modifiers: [])
		session.copy()
		selectCell("Cola", "Q1")
		action {
			session.paste()
		}
		#expect(worksheet.formulas.map(\.text) == ["Q3 = Q1 + Q2", "Q3 = Q1 + Q2", ""])
		#expect(value("Cola", "Q1") == nil)
	}

	@Test func pastingIntoEmptyCellsOnlyKeepsCalculatedCellsWithoutWarning() {
		action {
			session.performEdit(.setFormulas([Formula(text: "Q3 = Q1 + Q2"), Formula(text: "")]), Strings.actionEditFormula)
		}
		type("1", at: "Cola", "Q1")
		pasteboard.setText("5\t5\t5")
		selectCell("Cola", "Q1")
		action {
			session.pasteSpecial(PasteOptions(operation: .emptyCellsOnly))
		}
		#expect(value("Cola", "Q1") == .number(1))
		#expect(value("Cola", "Q2") == .number(5))
		#expect(value("Cola", "Q3") == nil)
		#expect(session.message == nil)
	}

	@Test func cutCellsAndPasteMovesTheirData() {
		type("7", at: "Cola", "Q1")
		selectCell("Cola", "Q1")
		action {
			session.cut()
		}
		#expect(value("Cola", "Q1") == nil)
		selectCell("Ginger", "Q3")
		action {
			session.paste()
		}
		#expect(value("Ginger", "Q3") == .number(7))
	}

	@Test func cutAndPasteItemsMovesThemWithTheirCells() {
		type("5", at: "Cola", "Q2")
		click("Cola")
		action {
			session.cut()
		}
		#expect(names(0) == ["Rootbeer", "Ginger"])
		#expect(undoManager.undoActionName == String(localized: Strings.actionCut))
		click("Ginger")
		action {
			session.paste()
		}
		#expect(names(0) == ["Rootbeer", "Ginger", "Cola"])
		#expect(value("Cola", "Q2") == .number(5))
		#expect(session.selectedItems?.items == [item("Cola")])
	}

	@Test func linesOfTextPastedOnItemsBecomeNewItems() {
		pasteboard.setText("Lemon\nLime\n")
		click("Cola")
		action {
			session.paste()
		}
		#expect(names(0) == ["Cola", "Lemon", "Lime", "Rootbeer", "Ginger"])
	}

	@Test func copiedNamesReplaceSelectedNames() {
		click("Q1")
		click("Q3", modifiers: .shift)
		session.restrictItemSelection(to: .namesOnly)
		pasteboard.setText("Jan\tFeb\tMar")
		action {
			session.paste()
		}
		#expect(names(1) == ["Jan", "Feb", "Mar"])
	}

	@Test func copiedFormulaLinesPasteAfterTheSelectedLine() {
		action {
			session.performEdit(.setFormulas([Formula(text: "Q3 = Q1 + Q2"), Formula(text: "")]), Strings.actionEditFormula)
		}
		session.clickFormula(worksheet.formulas[0].id, modifiers: [])
		session.copy()
		#expect(pasteboard.text() == "Q3 = Q1 + Q2")
		action {
			session.paste()
		}
		#expect(worksheet.formulas.map(\.text) == ["Q3 = Q1 + Q2", "Q3 = Q1 + Q2", ""])
		action {
			session.cut()
		}
		#expect(worksheet.formulas.map(\.text) == ["Q3 = Q1 + Q2", ""])
	}

	@Test func pasteSpecialAddsToCalculatedCellsAndWarns() {
		action {
			session.performEdit(.setFormulas([Formula(text: "Q3 = Q1 + Q2"), Formula(text: "")]), Strings.actionEditFormula)
		}
		type("1", at: "Cola", "Q1")
		type("2", at: "Cola", "Q2")
		pasteboard.setText("10")
		selectCell("Cola", "Q3")
		#expect(session.canPasteSpecial)
		action {
			session.pasteSpecial(PasteOptions(operation: .add))
		}
		#expect(value("Cola", "Q3") == .number(13))
		#expect(session.message?.text.key == Strings.pasteOverridesResults.key)
		#expect(undoManager.undoActionName == String(localized: Strings.actionPasteSpecial))
	}

	@Test func dataFillFillsCellsByColumnAndNamesWhenNamesAlone() {
		selectCells("Cola", "Q1", "Rootbeer", "Q2")
		action {
			#expect(session.dataFill(DataFillRequest(start: "1", order: .byColumn)))
		}
		#expect([value("Cola", "Q1"), value("Rootbeer", "Q1"), value("Cola", "Q2"), value("Rootbeer", "Q2")] == [.number(1), .number(2), .number(3), .number(4)])

		click("Q1")
		click("Q3", modifiers: .shift)
		session.restrictItemSelection(to: .namesOnly)
		action {
			session.dataFill(DataFillRequest(start: "1/1/2027", stepType: .months))
		}
		#expect(names(1) == ["1/1/2027", "2/1/2027", "3/1/2027"])
		// A refused field leaves everything and says why.
		#expect(!session.dataFill(DataFillRequest(step: "x")))
		#expect(session.message?.text.key == Strings.fillStepInvalid.key)
	}

	@Test func sortItemsFollowsTheSortNumbersSetting() {
		type("pear", at: "Cola", "Q1")
		type("2", at: "Rootbeer", "Q1")
		type("apple", at: "Ginger", "Q1")
		click("Cola")
		session.selectAll()
		let q1 = SortKey(items: [worksheet.categories[1].id: item("Q1")])
		action {
			session.sortItems(.cells([q1]), ignoreCase: true)
		}
		#expect(names(0) == ["Rootbeer", "Ginger", "Cola"])
		defaults.set(SortNumbers.last.rawValue, forKey: SettingsKey.sortNumbers)
		action {
			session.sortItems(.cells([q1]), ignoreCase: true)
		}
		#expect(names(0) == ["Ginger", "Cola", "Rootbeer"])
		#expect(session.sortKeyChoices.map(\.name) == ["Q1", "Q2", "Q3"])
	}

	/// `Choose in Grid`: the sheet goes away, a click on a cell chooses the
	/// key without changing the selection, and the sheet comes back.
	@Test func sortKeyIsChosenInTheGrid() {
		click("Cola")
		session.selectAll()
		let selection = session.selectedItems
		session.beginSortItems()
		#expect(session.sortItemsRequested)
		#expect(session.sortSheet.keys[0] == "Q1")
		session.pickSortKeyInGrid(1)
		#expect(!session.sortItemsRequested)
		let (row, column) = position("Ginger", "Q3")
		session.clickCell(row: row, column: column, modifiers: [])
		#expect(session.sortSheet.keys[1] == "Q3")
		#expect(session.sortItemsRequested)
		#expect(session.sortKeyPicking == nil)
		#expect(session.selectedItems == selection)

		// A name of the sorted category is no key; Esc brings the sheet back.
		session.pickSortKeyInGrid(2)
		click("Rootbeer")
		#expect(session.sortKeyPicking == 2)
		click("Q2")
		#expect(session.sortSheet.keys[2] == "Q2")
		session.pickSortKeyInGrid(0)
		session.cancelSortKeyPicking()
		#expect(session.sortSheet.keys[0] == "Q1")
		#expect(session.sortItemsRequested)
	}

	@Test func dataFillRefusalsAndTheWarningOverCalculatedCells() {
		selectCells("Cola", "Q1", "Cola", "Q2")
		let refusals: [(DataFillRequest, LocalizedStringResource)] = [
			(DataFillRequest(start: "x"), Strings.fillStartInvalid),
			(DataFillRequest(end: "y"), Strings.fillEndInvalid),
			(DataFillRequest(start: "1:00", step: "2"), Strings.fillTimeNeedsTimeStep),
			(DataFillRequest(start: "0", stepType: .geometric), Strings.fillNoProgress),
		]
		for (request, message) in refusals {
			#expect(!session.dataFill(request))
			#expect(session.message?.text.key == message.key, "\(request)")
		}
		#expect(value("Cola", "Q1") == nil)

		click("Q1")
		click("Q3", modifiers: .shift)
		session.restrictItemSelection(to: .namesOnly)
		#expect(!session.dataFill(DataFillRequest(step: "1:00")))
		#expect(session.message?.text.key == Strings.fillTimesInNames.key)
		#expect(names(1) == ["Q1", "Q2", "Q3"])

		action {
			session.performEdit(.setFormulas([Formula(text: "Q3 = Q1 + Q2"), Formula(text: "")]), Strings.actionEditFormula)
		}
		selectCell("Cola", "Q3")
		action {
			#expect(session.dataFill(DataFillRequest(start: "5")))
		}
		#expect(value("Cola", "Q3") == .number(5))
		#expect(session.message?.text.key == Strings.fillOverridesResults.key)
	}

	@Test func cutRefusesTheLastItemsAndIsOffForNamesAlone() {
		click("Cola")
		session.selectAll()
		#expect(session.canCut)
		action {
			session.cut()
		}
		#expect(names(0) == ["Cola", "Rootbeer", "Ginger"])
		#expect(session.message?.text.key == Strings.lastItem.key)
		click("Cola")
		session.restrictItemSelection(to: .namesOnly)
		#expect(!session.canCut)
	}

	/// Cut cells covering results take their data out; the results come
	/// back.
	@Test func cutCellsOverCalculatedValuesBringsResultsBack() {
		action {
			session.performEdit(.setFormulas([Formula(text: "Q3 = Q1 + Q2"), Formula(text: "")]), Strings.actionEditFormula)
		}
		type("1", at: "Cola", "Q1")
		type("2", at: "Cola", "Q2")
		type("9", at: "Cola", "Q3")
		selectCell("Cola", "Q3")
		action {
			session.cut()
		}
		let key = CellKey([item("Cola"), item("Q3")])
		#expect(worksheet.cells[key] == nil)
		#expect(session.calculation.value(at: key, in: worksheet) == .number(3))
		#expect(pasteboard.text() == "9")
	}

	/// Items pasted into a category whose other categories have another
	/// number of items keep only the cells that find a place, and say so.
	@Test func itemsPastedIntoACategoryOfAnotherShapeWarn() {
		type("5", at: "Cola", "Q1")
		click("Q3")
		action {
			session.deleteSelection()
		}
		click("Cola")
		session.copy()
		click("Q2")
		action {
			session.paste()
		}
		#expect(names(1) == ["Q1", "Q2", "Cola 2"])
		#expect(session.message?.text.key == Strings.pastePartial.key)
		#expect(session.message?.offersUndo == true)
	}

	@Test func optionDragMovesSelectedItems() {
		type("9", at: "Cola", "Q1")
		click("Cola")
		action {
			session.moveSelectedItems(to: item("Ginger"), before: false)
		}
		#expect(names(0) == ["Rootbeer", "Ginger", "Cola"])
		#expect(value("Cola", "Q1") == .number(9))
		#expect(undoManager.undoActionName == String(localized: Strings.actionMoveItems))
	}
}
