// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation
import MyrioramaCore
import Testing
@testable import Myriorama

/// Typing, pointing and storing formulas through a window's session.
@MainActor
struct FormulaSessionTests {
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

	private func item(_ name: String) -> ItemID {
		worksheet.categories.lazy.flatMap(\.items).first { $0.name == name }!.id
	}

	private func categoryOf(_ name: String) -> CategoryID {
		worksheet.categories.first { $0.items.contains { $0.name == name } }!.id
	}

	private func click(_ name: String, modifiers: ClickModifiers = []) {
		let category = categoryOf(name)
		session.clickItem(item(name), of: category, occurrence: session.layout.firstOccurrence(of: item(name), in: category) ?? 0, modifiers: modifiers)
	}

	private func rename(_ name: String, to newName: String) {
		click(name)
		action {
			session.beginEditing(replacingWith: newName)
			session.commitEditing()
		}
	}

	/// Types into the formula field at the cursor, one character at a time,
	/// as the field reports it.
	private func typeFormula(_ text: String) {
		for character in text {
			let state = session.formulaEditor!
			var characters = Array(state.text)
			characters.insert(character, at: state.cursor.lowerBound)
			let cursor = state.cursor.lowerBound + 1
			session.formulaTextChanged(String(characters), cursor: cursor..<cursor)
		}
	}

	private func shown(_ names: String...) -> CellValue? {
		let wanted = Set(names.map(item))
		let key = CellKey(worksheet.categories.map { category in category.items.first { wanted.contains($0.id) }!.id })
		return session.calculation.value(at: key, in: worksheet)
	}

	/// Planes, Trains, Automobiles by This Year and Next Year, with data.
	private func buildTravel() {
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
	}

	@Test func formulaByPointingGetsSpacesAndCalculates() {
		buildTravel()
		session.beginFormula(line: 0)
		click("Next Year")
		typeFormula("=")
		click("This Year")
		typeFormula("*")
		typeFormula("1.2")
		#expect(session.formulaEditor?.text == "Next Year = This Year * 1.2")
		action {
			session.commitFormula()
		}
		#expect(session.formulaEditor == nil)
		#expect(worksheet.formulas.map(\.text) == ["Next Year = This Year * 1.2", ""])
		#expect(session.calculation.checks[worksheet.formulas[0].id]?.status == .checked)
		#expect(session.selectedFormulas == [worksheet.formulas[0].id])
		let shownTexts = ["Planes", "Trains", "Automobiles"].map { name in
			shown(name, "Next Year").map { CellEntry.displayText(for: $0, locale: Locale(identifier: "en_US")) }
		}
		#expect(shownTexts == ["888", "168", "768"])

		// Data changes flow into the result.
		session.select(.cell(CellKey(worksheet.categories.map { category in category.items.first { [item("Planes"), item("This Year")].contains($0.id) }!.id })))
		action {
			session.beginEditing(replacingWith: "100")
			session.commitEditing()
		}
		#expect(shown("Planes", "Next Year") == .number(120))

		undoManager.undo()
		undoManager.undo()
		#expect(worksheet.formulas.map(\.text) == [""])
		#expect(shown("Planes", "Next Year") == nil)
	}

	@Test func pointingDoesNotSelectAndShiftRefines() {
		buildTravel()
		let selectionBefore = session.resolvedSelection
		session.beginFormula(line: 0)
		click("Trains")
		click("Next Year", modifiers: .shift)
		#expect(session.formulaEditor?.text == "Next Year:Trains")
		#expect(session.resolvedSelection == selectionBefore)
		session.cancelFormula()
		#expect(worksheet.formulas.map(\.text) == [""])
	}

	@Test func formulaFromSelection() {
		buildTravel()
		click("Next Year")
		session.beginFormulaFromSelection()
		#expect(session.formulaEditor?.text == "Next Year = ")
		#expect(session.formulaEditor?.line == 0)
		session.cancelFormula()
		session.select(.cells(active: session.layout.cellKey(row: 0, column: 0), corner: session.layout.cellKey(row: 1, column: 1)))
		session.beginFormulaFromSelection()
		#expect(session.formulaEditor?.text == "This Year:Planes .. Next Year:Trains = ")
	}

	@Test func errorIsShownAndRenameRewritesFormula() {
		buildTravel()
		session.beginFormula(line: 0)
		typeFormula("Next Year = (This Year")
		action {
			session.commitFormula()
		}
		let first = worksheet.formulas[0].id
		#expect(session.calculation.checks[first]?.status == .error)
		#expect(session.calculation.checks[first]?.problem?.kind == .missingClosingParenthesis)
		#expect(session.calculation.hasWarnings(worksheet))

		session.beginFormula(line: 0)
		typeFormula(")")
		action {
			session.commitFormula()
		}
		#expect(session.calculation.checks[first]?.status == .checked)
		#expect(!session.calculation.hasWarnings(worksheet))

		rename("This Year", to: "Year 1")
		#expect(worksheet.formulas[0].text == "Next Year = (Year 1)")
		#expect(shown("Planes", "Next Year") == .number(740))
		undoManager.undo()
		#expect(worksheet.formulas[0].text == "Next Year = (This Year)")
	}

	@Test func onlyAChangedLineIsAnUndoStep() {
		buildTravel()
		undoManager.removeAllActions()
		// Outside an undo group: an empty group made by hand would stay.
		session.beginFormula(line: 0)
		// Opening a line is no step: it would mark the document as changed.
		#expect(!undoManager.canUndo)
		action {
			typeFormula("Next Year = 1")
		}
		#expect(undoManager.undoActionName == String(localized: Strings.actionEditFormula))
		// Esc outside an undo group, as a key press is.
		session.cancelFormula()
		// The step was undone, which takes back the document's mark of a change.
		#expect(!undoManager.canUndo)
		#expect(worksheet.formulas[0].text.isEmpty)

		// Undo under an unchanged line closes it and takes back the change
		// before it.
		session.beginFormula(line: 0)
		typeFormula("Next Year = This Year")
		action {
			session.commitFormula()
		}
		#expect(worksheet.formulas[0].text == "Next Year = This Year")
		session.beginFormula(line: 1)
		undoManager.undo()
		#expect(session.formulaEditor == nil)
		#expect(worksheet.formulas[0].text.isEmpty)
	}

	@Test func deletingFormulasLeavesCellsUncalculated() {
		buildTravel()
		session.beginFormula(line: 0)
		typeFormula("Next Year = This Year")
		action {
			session.commitFormula()
		}
		#expect(shown("Trains", "Next Year") == .number(140))
		#expect(session.canDelete)
		action {
			session.deleteSelection()
		}
		#expect(worksheet.formulas.map(\.text) == [""])
		#expect(shown("Trains", "Next Year") == nil)
		undoManager.undo()
		#expect(shown("Trains", "Next Year") == .number(140))
	}

	@Test func returnOnSelectedLineInsertsLineAfterIt() {
		buildTravel()
		session.beginFormula(line: 0)
		typeFormula("Next Year = 1")
		action {
			session.commitFormula()
		}
		action {
			session.insertFormulaLine()
		}
		#expect(session.formulaEditor?.line == 1)
		typeFormula("Planes = 2")
		action {
			session.commitFormula()
		}
		#expect(worksheet.formulas.map(\.text) == ["Next Year = 1", "Planes = 2", ""])
	}

	/// The field moves its cursor when the sheet takes the keyboard; the
	/// function still goes where the cursor was.
	@Test func functionGoesWhereTheCursorWasWhenTheSheetOpened() {
		buildTravel()
		session.beginFormula(line: 0)
		typeFormula("Next Year = ")
		session.showFunctions()
		session.formulaCursorChanged(0..<0)
		session.insertFunction("SUM", arguments: ["list"])
		#expect(session.formulaEditor?.text == "Next Year = SUM(list)")
		#expect(session.formulaEditor?.cursor == 16..<20)
	}

	/// Arrows move the selection of lines, Shift extends it, F2 types into
	/// the selected line.
	@Test func arrowsSelectLinesAndF2Edits() {
		buildTravel()
		session.beginFormula(line: 0)
		typeFormula("Next Year = 1")
		action {
			session.commitFormula()
		}
		let lines = worksheet.formulas.map(\.id)
		session.selectedFormulas = []
		session.moveFormulaSelection(by: 1, extending: false)
		#expect(session.selectedFormulas == [lines[0]])
		session.moveFormulaSelection(by: 1, extending: true)
		#expect(session.selectedFormulas == Set(lines))
		session.moveFormulaSelection(by: -1, extending: false)
		#expect(session.selectedFormulas == [lines[0]])
		session.moveFormulaSelection(by: -1, extending: false)
		#expect(session.selectedFormulas == [lines[0]])
		session.editSelectedFormula()
		#expect(session.formulaEditor?.line == 0)
		#expect(session.formulaEditor?.text == "Next Year = 1")
		session.cancelFormula()
	}

	/// While a formula is typed, a drag in the worksheet grid adds nothing.
	@Test func gridDragDoesNotAddItemsWhileTypingFormula() {
		buildTravel()
		let names = worksheet.categories.map { $0.items.map(\.name) }
		session.beginFormula(line: 0)
		session.previewGridAdd(rows: 2, columns: 1)
		#expect(session.gridPreview == nil)
		action {
			session.commitGridAdd(rows: 2, columns: 1)
		}
		#expect(worksheet.categories.map { $0.items.map(\.name) } == names)
		#expect(session.formulaEditor?.line == 0)
		session.cancelFormula()
	}

	@Test func formulaEndedFromKeyboardGivesGridTheKeyboard() {
		buildTravel()
		session.beginFormula(line: 0)
		session.formulaTextChanged("Next Year = This Year")
		var requests = session.gridFocusRequest
		action {
			session.commitFormula()
		}
		#expect(session.gridFocusRequest == requests + 1)
		requests = session.gridFocusRequest
		session.beginFormula(line: 0)
		session.cancelFormula()
		#expect(session.gridFocusRequest == requests + 1)
		// A click on another line keeps the keyboard in the formula pane.
		requests = session.gridFocusRequest
		session.beginFormula(line: 0)
		session.clickFormula(worksheet.formulas[0].id, modifiers: [])
		#expect(session.formulaEditor == nil)
		#expect(session.gridFocusRequest == requests)
	}

	/// `Functions…` and the Functions Reference describe every function of
	/// the library and name every category.
	@Test func everyFunctionHasADescription() {
		for info in FunctionInfo.all {
			let text = String(localized: Strings.functionDescription(info.name))
			#expect(text != info.name && !text.isEmpty, "\(info.name)")
		}
		for category in FunctionCategory.allCases {
			#expect(!String(localized: Strings.functionCategory(category)).hasPrefix("functions."), "\(category)")
		}
	}

	/// The wording of formula messages is part of the specification.
	@Test func formulaMessagesHaveTheSpecifiedWording() {
		let expected: [(FormulaProblem.Kind, String)] = [
			(.argumentCountRange(function: "ROUNDUP", minimum: 2, maximum: 3), "ROUNDUP needs 2 to 3 values."),
			(.tooFewArguments(function: "SUM", minimum: 1), "SUM needs at least 1 value."),
			(.tooFewArguments(function: "SELECT", minimum: 3), "SELECT needs at least 3 values."),
			(.takesNoArguments(function: "TRUE"), "TRUE takes no values."),
			(.needsReference(function: "RANK", position: 2), "RANK needs a reference to cells as value 2."),
			(.wrongArgumentCount(function: "ABS", count: 1), "ABS needs 1 value."),
			(.missingClosingParenthesis, "A closing parenthesis is missing."),
			(.extraClosingParenthesis, "There is an extra closing parenthesis."),
			(.missingClosingQuote, "A closing quotation mark is missing."),
			(.missingClosingApostrophe, "A closing apostrophe is missing."),
			(.missingClosingBracket, "A closing bracket is missing."),
			(.needsEquals, "This formula needs an equals sign."),
			(.leftSideNotReference, "The left side of a formula must name items or cells."),
			(.previousAndNext, "A formula can’t use both PREV and NEXT in the same category."),
			(.functionAfterWorksheet, "Put the worksheet name inside the function, like SUM(Retail::B)."),
			(.wrongArgumentCount(function: "ROUND", count: 2), "ROUND needs 2 values."),
			(.ambiguousName("Total", example: "Jan.Total"), "More than one item is named “Total”. Write it with its group, like Jan.Total."),
		]
		for (kind, text) in expected {
			#expect(String(localized: Strings.formulaProblem(kind)) == text, "\(kind)")
		}
	}
}
