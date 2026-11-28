// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation
import MyrioramaCore
import Testing
@testable import Myriorama

/// Priorities, entered values over results, clearing, checking, marking,
/// recalculating by hand and worksheets, through a window's session.
@MainActor
struct CalculationSessionTests {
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

	private func key(_ names: String...) -> CellKey {
		let wanted = Set(names.map(item))
		return CellKey(worksheet.categories.map { category in category.items.first { wanted.contains($0.id) }!.id })
	}

	private func shown(_ names: String...) -> CellValue? {
		let wanted = Set(names.map(item))
		let key = CellKey(worksheet.categories.map { category in category.items.first { wanted.contains($0.id) }!.id })
		return session.calculation.value(at: key, in: worksheet)
	}

	private func enter(_ text: String, at key: CellKey) {
		session.select(.cell(key))
		action {
			session.beginEditing(replacingWith: text)
			session.commitEditing()
		}
	}

	private func storeFormula(_ text: String) {
		session.beginFormula(line: worksheet.formulas.count - 1)
		session.formulaTextChanged(text, cursor: text.count..<text.count)
		action {
			session.commitFormula()
		}
	}

	/// Rows A, B, C; one column; A is 3, `B = A * 2`, `C = B + 1`.
	private func buildChain() {
		let rows = worksheet.categories[0].id
		action {
			document.perform(ModelEdit(worksheet: worksheet.id, edit: try! worksheet.renameItem(item("Item A1"), in: rows, to: "A")!), actionName: Strings.actionRenameItem)
		}
		for name in ["B", "C"] {
			let added = worksheet.addItem(in: rows, next: worksheet.categories[0].items.last!.id, before: false)
			action {
				document.perform(ModelEdit(worksheet: worksheet.id, edit: added.edit), actionName: Strings.actionAddItem)
				// The series after A already names the new item B.
				if let rename = try! worksheet.renameItem(added.item, in: rows, to: name) {
					document.perform(ModelEdit(worksheet: worksheet.id, edit: rename), actionName: Strings.actionRenameItem)
				}
			}
		}
		enter("3", at: key("A", "Item B1"))
		storeFormula("B = A * 2")
		storeFormula("C = B + 1")
	}

	@Test func valueTypedOverAResultWarnsAndUndoBringsTheResultBack() {
		buildChain()
		#expect(shown("C", "Item B1") == .number(7))
		enter("100", at: key("B", "Item B1"))
		#expect(session.message?.text.key == Strings.valueOverridesResult.key)
		#expect(session.message?.offersUndo == true)
		#expect(shown("C", "Item B1") == .number(101))
		session.undoFromMessage()
		#expect(shown("B", "Item B1") == .number(6))
		#expect(shown("C", "Item B1") == .number(7))
		// An ordinary entry gives no warning.
		enter("4", at: key("A", "Item B1"))
		#expect(session.message == nil)
	}

	@Test func clearPutsEmptyOverlaysAndDataOnlyTakesThemAway() {
		buildChain()
		session.select(.cells(active: key("A", "Item B1"), corner: key("C", "Item B1")))
		#expect(session.canClear)
		action {
			session.clear(.dataAndCalculatedValues)
		}
		#expect(shown("B", "Item B1") == .blank)
		#expect(shown("A", "Item B1") == nil)
		#expect(undoManager.undoActionName == String(localized: Strings.actionClear))
		action {
			session.clear(.dataOnly)
		}
		#expect(shown("B", "Item B1") == .number(0))
		#expect(shown("C", "Item B1") == .number(1))
	}

	@Test func formulasStayUncheckedUntilChecked() {
		buildChain()
		var settings = session.modelSettings
		settings.autoCheckFormulas = false
		action {
			session.setModelSettings(settings)
		}
		storeFormula("C = A * 10")
		let line = worksheet.formulas[2]
		#expect(line.isUnchecked)
		#expect(session.calculation.checks[line.id]?.status == .unchecked)
		#expect(shown("C", "Item B1") == .number(7))
		#expect(session.canCheckFormulas)
		// Only checked formulas selected: nothing to check.
		session.selectedFormulas = [worksheet.formulas[0].id]
		#expect(!session.canCheckFormulas)
		session.selectedFormulas = []
		action {
			session.checkFormulas()
		}
		#expect(session.calculation.checks[worksheet.formulas[2].id]?.status == .checked)
		#expect(shown("C", "Item B1") == .number(30))
		#expect(!session.canCheckFormulas)
	}

	@Test func movingAFormulaChangesItsPriorityAndUndoMovesItBack() {
		buildChain()
		storeFormula("C = 50")
		let ids = worksheet.formulas.map(\.id)
		#expect(shown("C", "Item B1") == .number(50))
		session.selectedFormulas = [ids[2]]
		#expect(session.overlappingFormula == ids[2])
		#expect(session.lineNumbers(session.calculation.overlaps[ids[2]]!.overlaps) == [2])
		action {
			session.moveFormula(ids[2], to: 1)
		}
		#expect(worksheet.formulas.map(\.text) == ["B = A * 2", "C = 50", "C = B + 1", ""])
		#expect(shown("C", "Item B1") == .number(7))
		#expect(undoManager.undoActionName == String(localized: Strings.actionMoveFormula))
		undoManager.undo()
		#expect(shown("C", "Item B1") == .number(50))
	}

	@Test func markingShowsTheCellsOfTheSelectedFormulaAndTheFormulasOfTheSelectedCells() {
		buildChain()
		session.selectedFormulas = [worksheet.formulas[0].id]
		#expect(session.formulaMarkingCells == worksheet.formulas[0].id)
		session.select(.cell(key("C", "Item B1")))
		#expect(session.formulaMarks == [worksheet.formulas[1].id: .computes])
		enter("9", at: key("C", "Item B1"))
		session.select(.cell(key("C", "Item B1")))
		#expect(session.formulaMarks == [worksheet.formulas[1].id: .covered])
	}

	@Test func byHandResultsWaitForRecalculate() {
		buildChain()
		var settings = session.modelSettings
		settings.recalculation = .manual
		action {
			session.setModelSettings(settings)
		}
		enter("10", at: key("A", "Item B1"))
		#expect(shown("A", "Item B1") == .number(10))
		#expect(shown("B", "Item B1") == .number(6))
		#expect(session.resultsAreStale)
		storeFormula("Item B1 = 1")
		#expect(session.calculation.checks[worksheet.formulas[2].id]?.status == .checked)
		session.recalculate()
		#expect(!session.resultsAreStale)
		#expect(shown("B", "Item B1") == .number(1))
		settings.recalculation = .automatic
		action {
			session.setModelSettings(settings)
		}
		enter("5", at: key("A", "Item B1"))
		#expect(!session.resultsAreStale)
	}

	@Test func newWorksheetIsShownAndUndoReturnsToTheFirst() {
		let first = worksheet.id
		action {
			session.addWorksheet()
		}
		#expect(document.model.worksheets.map(\.name) == ["Worksheet1", "Worksheet2"])
		#expect(session.worksheetID != first)
		#expect(session.worksheet.name == "Worksheet2")
		undoManager.undo()
		session.documentDidChange()
		#expect(session.worksheetID == first)
		#expect(document.model.worksheets.count == 1)
	}

	@Test func undoDiscardsAnOpenFormulaLineAndLeavesNoStepAfterIt() {
		buildChain()
		let formulas = worksheet.formulas
		session.select(.cell(key("C", "Item B1")))
		// Outside an undo group: opening is no step, and an empty group made
		// by hand would stay.
		session.beginFormulaFromSelection()
		#expect(session.formulaEditor != nil)
		// The line becomes a step when its text changes.
		action {
			session.formulaTextChanged("C = B", cursor: 5..<5)
		}
		#expect(undoManager.undoActionName == String(localized: Strings.actionEditFormula))
		undoManager.undo()
		#expect(session.formulaEditor == nil)
		#expect(worksheet.formulas == formulas)
		// A stored formula is one step; the open line's step is gone.
		session.beginFormulaFromSelection()
		action {
			session.commitFormula()
		}
		#expect(worksheet.formulas.count == formulas.count + 1)
		undoManager.undo()
		#expect(worksheet.formulas == formulas)
		#expect(session.formulaEditor == nil)
		// The next step is the one before the line, not a leftover of it.
		undoManager.undo()
		#expect(!worksheet.formulas.map(\.text).contains("C = B + 1"))
	}

	@Test func formulaMessagesOfThisStageHaveTheSpecifiedWording() {
		let expected: [(FormulaProblem.Kind, String)] = [
			(.positionAfterIn, "PREV, NEXT and THIS can’t be used after In."),
			(.positionCategories, "All position words in a formula must follow the same category."),
			(.positionOnLeft, "Only [THIS] or a position number can be used on the left side."),
			(.positionWithOtherWorksheet, "Position words can’t be used with another worksheet."),
			(.circular, "These cells depend on each other; results are found by repeating the calculation."),
			(.mismatch, "The two sides of this formula cover a different number of items; some cells may show Error or stay empty."),
			(.wrongArgumentCount(function: "PMT", count: 3), "PMT needs 3 values."),
		]
		for (kind, text) in expected {
			#expect(String(localized: Strings.formulaProblem(kind)) == text, "\(kind)")
		}
		#expect(String(localized: Strings.overlaps([1])) == "Overlaps formula 1")
		#expect(String(localized: Strings.overlaps([1, 2])) == "Overlaps formulas 1, 2")
		#expect(String(localized: Strings.overlappedBy([3])) == "Overlapped by formula 3")
		#expect(String(localized: Strings.overlappedBy([3, 4])) == "Overlapped by formulas 3, 4")
		#expect(String(localized: Strings.enteredOverResults("Mar:Cost of Goods, Apr:Cost of Goods")) == "Values entered over results: Mar:Cost of Goods, Apr:Cost of Goods")
		#expect(String(localized: Strings.valueOverridesResult) == "This value overrides a calculated value.")
	}
}
