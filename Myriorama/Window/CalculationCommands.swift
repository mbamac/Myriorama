// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation
import MyrioramaCore
import SwiftUI

/// Worksheets, recalculation, checking, priorities, marking and clearing.
extension WorksheetSession {
	// MARK: Worksheets

	/// `Create > Worksheet`: a new worksheet after the others, shown in
	/// this window.
	func addWorksheet() {
		let added = document.model.addWorksheet(font: AppSettings.defaultFont(in: settings))
		performModel(added.edit, Strings.actionAddWorksheet)
		if let worksheet = document.model.worksheet(added.worksheet) {
			showView(worksheet.views[0].id, of: worksheet.id)
		}
	}

	// MARK: Settings and recalculation

	var modelSettings: ModelSettings {
		document.model.settings
	}

	/// Changes the model's settings as one undoable step.
	func setModelSettings(_ settings: ModelSettings) {
		guard settings != modelSettings else {
			return
		}
		performModel(.setSettings(settings), Strings.actionChangeSettings)
	}

	/// `Recalculate` and `Calc`.
	func recalculate() {
		document.recalculate()
	}

	var resultsAreStale: Bool {
		document.resultsAreStale
	}

	// MARK: Checking

	/// Formulas typed while automatic checking is off stay unchecked: they
	/// are stored without being calculated.
	func formulasStoring(_ text: String, at line: Int) -> [Formula] {
		var list = worksheet.formulasSettingText(text, at: line)
		if line < list.count {
			list[line].isUnchecked = !modelSettings.autoCheckFormulas && !text.isEmpty
		}
		return list
	}

	var canCheckFormulas: Bool {
		formulaEditor == nil && worksheet.formulas.contains { $0.isUnchecked && (selectedFormulas.isEmpty || selectedFormulas.contains($0.id)) }
	}

	/// `Check Formulas` (⌘K): the selected formulas, or all of them.
	func checkFormulas() {
		guard formulaEditor == nil, let list = worksheet.formulasChecking(selectedFormulas) else {
			return
		}
		performModel(ModelEdit(worksheet: worksheetID, edit: .setFormulas(list)), Strings.actionCheckFormulas)
	}

	/// A click on the status of an unchecked formula checks it; on any
	/// status it selects the line, whose message then shows. Without inline
	/// messages it goes to the status bar.
	func clickFormulaStatus(_ id: FormulaID) {
		clickFormula(id, modifiers: [])
		if !modelSettings.inlineFormulaErrors, let problem = calculation.checks[id]?.problem {
			warn(Strings.formulaProblem(problem.kind), offersUndo: false)
		}
		if let list = worksheet.formulasChecking([id]) {
			performModel(ModelEdit(worksheet: worksheetID, edit: .setFormulas(list)), Strings.actionCheckFormulas)
		}
	}

	// MARK: Priorities

	/// Moves a formula to another place in the list, changing its priority.
	func moveFormula(_ id: FormulaID, to index: Int) {
		guard formulaEditor == nil, let list = worksheet.formulasMoving(id, to: index) else {
			return
		}
		performModel(ModelEdit(worksheet: worksheetID, edit: .setFormulas(list)), Strings.actionMoveFormula)
		selectedFormulas = [id]
		requestFormulaReveal(id)
	}

	/// The one selected formula when it overlaps others.
	var overlappingFormula: FormulaID? {
		guard selectedFormulas.count == 1, let id = selectedFormulas.first, let overlap = calculation.overlaps[id], !overlap.isEmpty else {
			return nil
		}
		return id
	}

	/// Lines of the formulas taking part in the overlap with `id`, in
	/// priority order.
	func overlapGroup(of id: FormulaID) -> [(index: Int, formula: Formula)] {
		let overlap = calculation.overlaps[id] ?? FormulaOverlap(overlaps: [], overlappedBy: [])
		let members = Set(overlap.overlaps + overlap.overlappedBy + [id])
		return worksheet.formulas.enumerated().filter { members.contains($0.element.id) }.map { ($0.offset, $0.element) }
	}

	/// Numbers of the formulas, ascending.
	func lineNumbers(_ ids: [FormulaID]) -> [Int] {
		let formulas = worksheet.formulas
		return ids.compactMap { id in formulas.firstIndex { $0.id == id }.map { $0 + 1 } }.sorted()
	}

	/// The Audit list: cells whose entered values cover the formula's
	/// results, by name, at most five and how many more.
	func enteredOverResults(of id: FormulaID) -> (names: [String], more: Int)? {
		let worksheet = worksheet
		let keys = calculation.enteredOverResults(of: id, in: worksheet)
		guard !keys.isEmpty else {
			return nil
		}
		let names = keys.map { worksheet.cellName($0) }.sorted { $0.localizedStandardCompare($1) == .orderedAscending }
		return (Array(names.prefix(5)), max(names.count - 5, 0))
	}

	// MARK: Marking

	/// The formula whose cells are marked in the grid: the selected one when
	/// calculated cells are marked automatically, or the one `Mark Cells`
	/// chose while it stays selected.
	var formulaMarkingCells: FormulaID? {
		guard selectedFormulas.count == 1, let id = selectedFormulas.first, calculation.checks[id] != nil else {
			return nil
		}
		return modelSettings.autoMarkCalculatedCells || markedFormula == id ? id : nil
	}

	/// How the formulas relate to the selected cells: those computing them
	/// dark, those covered there light. Marked automatically (the view's
	/// setting comes with view settings) or after `Mark Formulas`.
	var formulaMarks: [FormulaID: FormulaMark] {
		guard viewMarksCalculatingFormulas || markingFormulas, selectedFormulas.isEmpty, formulaEditor == nil, case .cells(let active, let corner) = resolvedSelection else {
			return [:]
		}
		let worksheet = worksheet
		let calculation = calculation
		var keys = [active]
		if corner != active, let start = layout.gridPosition(of: active), let end = layout.gridPosition(of: corner) {
			let rows = min(start.row, end.row)...max(start.row, end.row)
			let columns = min(start.column, end.column)...max(start.column, end.column)
			// Large rectangles are marked from their corners only.
			if rows.count * columns.count <= 2_000 {
				let pages = layout.pageItems(of: active)
				keys = rows.flatMap { row in columns.map { layout.cellKey(row: row, column: $0, pages: pages) } }
			} else {
				keys.append(corner)
			}
		}
		var marks: [FormulaID: FormulaMark] = [:]
		for formula in worksheet.formulas where calculation.checks[formula.id] != nil {
			for key in keys {
				switch calculation.mark(of: key, in: worksheet, for: formula.id) {
				case .computes:
					marks[formula.id] = .computes
				case .covered where marks[formula.id] == nil:
					marks[formula.id] = .covered
				default:
					continue
				}
				if marks[formula.id] == .computes {
					break
				}
			}
		}
		return marks
	}

	/// The view's `Auto-mark calculating formulas`.
	var viewMarksCalculatingFormulas: Bool {
		view.settings.autoMarkCalculatingFormulas
	}

	var canMark: Bool {
		formulaEditor == nil && (selectedFormulas.count == 1 || selectedFormulas.isEmpty)
	}

	/// The menu names the command after what is selected.
	var markCommandName: LocalizedStringResource {
		selectedFormulas.isEmpty ? Strings.markFormulas : Strings.markCells
	}

	/// `Mark Cells` / `Mark Formulas` (⇧⌘M).
	func mark() {
		if let id = selectedFormulas.first, selectedFormulas.count == 1 {
			markedFormula = id
		} else {
			markingFormulas = true
			formulaPaneVisible = true
		}
	}

	// MARK: Clearing

	var canClear: Bool {
		editor == nil && formulaEditor == nil && selectedFormulas.isEmpty && selectedCellKeys != nil
	}

	/// Keys of the selected cells (on the pages a cell selection spans, on
	/// every page for an item selection), `nil` when names or a tile are
	/// selected.
	var selectedCellKeys: [CellKey]? {
		switch resolvedSelection {
		case .cells:
			break
		case .items(let items) where items.scope != .namesOnly:
			break
		default:
			return nil
		}
		let worksheet = worksheet
		let coverage = SelectionCoverage(selection: resolvedSelection, layout: layout, worksheet: worksheet)
		let candidates = Set(worksheet.cells.values.keys).union(calculation.calculatedKeys(in: worksheet))
		return candidates.filter { coverage.covers($0) }
	}

	/// `Edit > Clear…`.
	func clear(_ mode: ClearMode) {
		guard let keys = selectedCellKeys else {
			return
		}
		let worksheet = worksheet
		let calculation = calculation
		let edit = worksheet.clear(keys, mode: mode) { calculation.isCalculated($0, in: worksheet) }
		if let edit {
			performEdit(edit, Strings.actionClear)
		}
	}

	// MARK: Status bar

	/// Worksheets with cells in a cycle, by name.
	var cycleWorksheetNames: [String] {
		calculation.cycleWorksheets.compactMap { document.model.worksheet($0)?.name }
	}

	/// The cycle indicator: the first formula of a cycle, in this worksheet
	/// or the first one that has one.
	func showFirstCircularFormula() {
		var target = worksheet
		if calculation.firstCircular(in: target) == nil, let id = calculation.cycleWorksheets.first, let other = document.model.worksheet(id) {
			showView(other.views[0].id, of: other.id)
			target = other
		}
		guard let line = calculation.firstCircular(in: target) else {
			return
		}
		formulaPaneVisible = true
		selectedFormulas = [line]
		requestFormulaReveal(line)
	}
}
