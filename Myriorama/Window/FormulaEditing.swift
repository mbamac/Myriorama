// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation
import MyrioramaCore

/// A formula line being typed.
struct FormulaEditorState: Equatable {
	/// The reference the last click in the data pane inserted.
	struct Pointed: Equatable {
		/// Character offsets of the reference in the text.
		var range: Range<Int>
		var selection: Selection
	}

	/// Index of the line in the formula list; the empty last line for a new
	/// formula.
	var line: Int
	var text: String
	/// Cursor or selected text, in character offsets.
	var cursor: Range<Int>
	var pointed: Pointed?
	/// Changes whenever the session changes the text or the cursor, so the
	/// field applies them.
	var generation = 0
}

extension WorksheetSession {
	/// Characters typed straight after a pointed reference that get a space
	/// on both sides.
	static let spacedOperators: Set<Character> = ["=", "+", "-", "*", "/", "^", "&", "<", ">"]

	// MARK: Starting and finishing

	/// Index of the empty line at the end, where a new formula goes.
	private var newFormulaLine: Int {
		let formulas = worksheet.formulas
		return formulas.last?.text.isEmpty == true ? formulas.count - 1 : formulas.count
	}

	/// Starts typing on a formula line, keeping its text.
	func beginFormula(line: Int) {
		if editor != nil, !commitEditing() {
			return
		}
		if formulaEditor != nil {
			commitFormula(returningFocus: false)
		}
		let formulas = worksheet.formulas
		let text = line < formulas.count ? formulas[line].text : ""
		let end = text.count
		formulaEditor = FormulaEditorState(line: line, text: text, cursor: end..<end)
		selectedFormulas = []
	}

	/// `=`, `+` or `Create > Formula`: a new line naming the selection,
	/// followed by `= `.
	func beginFormulaFromSelection() {
		if editor != nil, !commitEditing() {
			return
		}
		if formulaEditor != nil {
			commitFormula(returningFocus: false)
		}
		guard let reference = worksheet.referenceText(for: resolvedSelection) else {
			return
		}
		formulaPaneVisible = true
		let text = reference + " = "
		formulaEditor = FormulaEditorState(line: newFormulaLine, text: text, cursor: text.count..<text.count)
		selectedFormulas = []
	}

	/// Return: stores the line, which checks and calculates it. The line
	/// stays selected so its status and message are in view.
	/// `returningFocus` is false when another line or pane takes the
	/// keyboard next.
	func commitFormula(returningFocus: Bool = true) {
		guard let state = formulaEditor else {
			return
		}
		let formulas = worksheet.formulas
		let current = state.line < formulas.count ? formulas[state.line].text : ""
		if state.text != current {
			// The document changes anyway: the line's step only goes away.
			formulaStepRevision = nil
		}
		formulaEditor = nil
		if returningFocus {
			gridFocusRequest += 1
		}
		if state.text != current {
			performEdit(.setFormulas(formulasStoring(state.text, at: state.line)), Strings.actionEditFormula)
		}
		let updated = worksheet.formulas
		if state.line < updated.count {
			selectedFormulas = [updated[state.line].id]
			requestFormulaReveal(updated[state.line].id)
		}
	}

	/// Esc: the line keeps its text from before.
	func cancelFormula() {
		formulaEditor = nil
		gridFocusRequest += 1
	}

	/// An opened line has no undo step until its text changes, since any
	/// step marks the document as edited. Undo meanwhile closes the line as
	/// Esc does before taking back the change under it, so the line never
	/// shows text the undo replaced.
	func formulaLineOpened() {
		formulaStepRegistered = false
		formulaStepRevision = nil
		if let observer = formulaUndoObserver {
			NotificationCenter.default.removeObserver(observer)
		}
		formulaUndoObserver = nil
		guard let undoManager = document.undoManager else {
			return
		}
		formulaUndoObserver = NotificationCenter.default.addObserver(forName: .NSUndoManagerWillUndoChange, object: undoManager, queue: nil) { [weak self] _ in
			MainActor.assumeIsolated {
				if let self, self.formulaEditor != nil, !self.formulaStepRegistered {
					self.cancelFormula()
				}
			}
		}
	}

	/// From the first change of the line's text, Undo first takes back
	/// what was typed and then discards the line as Esc does, instead of
	/// undoing an earlier change of the document under the open line.
	/// Ending the line removes the step.
	func registerFormulaCancel() {
		// Without grouping by event a step needs an open group.
		guard let undoManager = document.undoManager, undoManager.groupsByEvent || undoManager.groupingLevel > 0 else {
			return
		}
		formulaStepRegistered = true
		formulaUndoTarget = FormulaUndoTarget()
		undoManager.registerUndo(withTarget: formulaUndoTarget) { [weak self] _ in
			MainActor.assumeIsolated {
				if self?.formulaEditor != nil {
					self?.cancelFormula()
				}
			}
		}
		undoManager.setActionName(String(localized: Strings.actionEditFormula))
		formulaStepRevision = document.revision
	}

	/// Ends the step of the open line. Registering it marked the document
	/// as edited, and removing actions does not take that back; undoing it
	/// does, without changing the model (with the field's typing in the
	/// same group). That is done only while the step is the last one and
	/// no change of the document came after it.
	func dropFormulaCancel() {
		if let observer = formulaUndoObserver {
			NotificationCenter.default.removeObserver(observer)
		}
		formulaUndoObserver = nil
		let revision = formulaStepRevision
		let target = formulaUndoTarget
		formulaStepRevision = nil
		guard formulaStepRegistered else {
			return
		}
		formulaStepRegistered = false
		guard let undoManager = document.undoManager else {
			return
		}
		guard let revision, !undoManager.isUndoing, !undoManager.isRedoing else {
			undoManager.removeAllActions(withTarget: target)
			return
		}
		if undoManager.groupingLevel == 0 {
			finishFormulaCancel(target, revision: revision)
		} else {
			// Undo works on closed groups, and a line ended by Return is
			// stored after this in the same group: decided once it closes.
			DispatchQueue.main.async { [weak self] in
				self?.finishFormulaCancel(target, revision: revision)
			}
		}
	}

	private func finishFormulaCancel(_ target: FormulaUndoTarget, revision: Int) {
		guard let undoManager = document.undoManager else {
			return
		}
		if revision == document.revision, undoManager.groupingLevel == 0, !undoManager.isUndoing, !undoManager.isRedoing, undoManager.canUndo, undoManager.undoActionName == String(localized: Strings.actionEditFormula) {
			undoManager.undo()
		}
		undoManager.removeAllActions(withTarget: target)
	}

	// MARK: Typing

	/// Text and cursor from the field, as one typing step.
	func formulaTextChanged(_ text: String, cursor: Range<Int>) {
		let spaced = formulaTextChanged(text)
		if !spaced {
			formulaCursorChanged(cursor)
		}
	}

	/// Text from the field. An operator typed right after a pointed
	/// reference gets spaces around it; returns whether it did. The field
	/// reports the text before the cursor, so the check uses the text only.
	@discardableResult
	func formulaTextChanged(_ text: String) -> Bool {
		guard var state = formulaEditor, text != state.text else {
			return false
		}
		if let pointed = state.pointed, text.count == state.text.count + 1, pointed.range.upperBound < text.count {
			var characters = Array(text)
			let typed = characters[pointed.range.upperBound]
			var without = characters
			without.remove(at: pointed.range.upperBound)
			if Self.spacedOperators.contains(typed), without == Array(state.text) {
				characters.replaceSubrange(pointed.range.upperBound...pointed.range.upperBound, with: [" ", typed, " "])
				let end = pointed.range.upperBound + 3
				state.text = String(characters)
				state.cursor = end..<end
				state.pointed = nil
				state.generation += 1
				formulaEditor = state
				return true
			}
		}
		// Until the field reports the cursor, it stands after the changed
		// part, so the field is not sent back an old position.
		let old = Array(state.text)
		let new = Array(text)
		var prefix = 0
		while prefix < old.count, prefix < new.count, old[prefix] == new[prefix] {
			prefix += 1
		}
		var suffix = 0
		while suffix < old.count - prefix, suffix < new.count - prefix, old[old.count - 1 - suffix] == new[new.count - 1 - suffix] {
			suffix += 1
		}
		let end = new.count - suffix
		state.text = text
		state.pointed = nil
		state.cursor = end..<end
		formulaEditor = state
		return false
	}

	/// An operator key pressed right after a pointed reference: inserted
	/// with a space on both sides. Returns whether it was.
	func typeOperatorAfterPointing(_ characters: String) -> Bool {
		guard var state = formulaEditor, let pointed = state.pointed, characters.count == 1,
			let typed = characters.first, Self.spacedOperators.contains(typed),
			state.cursor == pointed.range.upperBound..<pointed.range.upperBound
		else {
			return false
		}
		var text = Array(state.text)
		text.insert(contentsOf: [" ", typed, " "], at: pointed.range.upperBound)
		let end = pointed.range.upperBound + 3
		state.text = String(text)
		state.cursor = end..<end
		state.pointed = nil
		state.generation += 1
		formulaEditor = state
		return true
	}

	/// Cursor from the field. It does not end the pointing: after the
	/// session changes the text, the field reports positions of its own
	/// before taking the session's.
	func formulaCursorChanged(_ cursor: Range<Int>) {
		guard var state = formulaEditor, cursor != state.cursor else {
			return
		}
		state.cursor = cursor
		formulaEditor = state
	}

	/// Characters typed while the field did not have the keyboard, as if
	/// typed into it.
	func typeIntoFormula(_ characters: String) {
		guard let state = formulaEditor else {
			return
		}
		for character in characters {
			let current = formulaEditor ?? state
			var text = Array(current.text)
			let range = current.cursor.clamped(to: 0..<(text.count + 1))
			text.replaceSubrange(range, with: [character])
			let end = range.lowerBound + 1
			formulaTextChanged(String(text), cursor: end..<end)
		}
		formulaEditor?.generation += 1
	}

	/// Inserts text at the cursor, replacing selected text; `selecting`
	/// selects a part of the inserted text (offsets within it).
	func insertIntoFormula(_ snippet: String, selecting: Range<Int>? = nil) {
		guard var state = formulaEditor else {
			return
		}
		var characters = Array(state.text)
		let range = state.cursor.clamped(to: 0..<(characters.count + 1))
		characters.replaceSubrange(range, with: Array(snippet))
		state.text = String(characters)
		if let selecting {
			state.cursor = (range.lowerBound + selecting.lowerBound)..<(range.lowerBound + selecting.upperBound)
		} else {
			let end = range.lowerBound + snippet.count
			state.cursor = end..<end
		}
		state.pointed = nil
		state.generation += 1
		formulaEditor = state
	}

	/// A formula bar operator: with spaces around it, unless a space is
	/// already before the cursor.
	func insertOperator(_ symbol: String) {
		guard let state = formulaEditor else {
			return
		}
		let characters = Array(state.text)
		let start = min(state.cursor.lowerBound, characters.count)
		let spaced = start > 0 && !characters[start - 1].isWhitespace ? " " + symbol + " " : symbol + " "
		insertIntoFormula(spaced)
	}

	/// `In` opens a restricting clause at the start of the line.
	func insertInClause() {
		guard var state = formulaEditor else {
			return
		}
		state.text = "In " + state.text
		state.cursor = 3..<3
		state.pointed = nil
		state.generation += 1
		formulaEditor = state
	}

	func showFunctions() {
		cursorBeforeFunctions = formulaEditor?.cursor
		functionsRequested = true
	}

	/// Puts the cursor back where it was when `Functions…` opened and gives
	/// the field the keyboard again.
	func functionsClosed() {
		guard let cursor = cursorBeforeFunctions, var state = formulaEditor else {
			return
		}
		cursorBeforeFunctions = nil
		state.cursor = cursor.clamped(to: 0..<(state.text.count + 1))
		state.generation += 1
		formulaEditor = state
	}

	/// A function from `Functions…`: its name with argument placeholders,
	/// the first one selected so typing replaces it.
	func insertFunction(_ name: String, arguments: [String]) {
		functionsClosed()
		let call = name + "(" + arguments.joined(separator: ", ") + ")"
		let first = arguments.first.map { (name.count + 1)..<(name.count + 1 + $0.count) }
		insertIntoFormula(call, selecting: first)
	}

	// MARK: Pointing

	/// Inserts the reference to `selection` at the cursor. A drag replaces
	/// the reference it inserted when it started; Shift with a cell extends
	/// the pointed cell to a rectangle.
	func point(at selection: Selection, extending: Bool = false, replacingLast: Bool = false) {
		guard var state = formulaEditor else {
			return
		}
		var selection = selection
		var range = state.cursor.clamped(to: 0..<(state.text.count + 1))
		var replacing = false
		if let pointed = state.pointed, state.cursor == pointed.range.upperBound..<pointed.range.upperBound,
			case .cells(let active, _) = pointed.selection
		{
			if extending, case .cells(let key, _) = selection {
				selection = .cells(active: active, corner: key)
				range = pointed.range
				replacing = true
			} else if replacingLast, case .cells(let start, _) = selection, start == active {
				range = pointed.range
				replacing = true
			}
		}
		guard let reference = worksheet.referenceText(for: selection) else {
			return
		}
		replace(range, with: reference, selection: selection, spacing: !replacing, in: &state)
		formulaEditor = state
	}

	/// A click on an item or group name; with Shift on a name of another
	/// category right after a pointed name, the two make a refined item.
	func pointAt(_ member: Member, of category: CategoryID, occurrence: Int, refining: Bool) {
		guard var state = formulaEditor else {
			return
		}
		if refining, let pointed = state.pointed, state.cursor == pointed.range.upperBound..<pointed.range.upperBound,
			case .items(let items) = pointed.selection
		{
			let refined = Selection.items(worksheet.shiftSelecting(member, of: category, in: items))
			if let reference = worksheet.referenceText(for: refined) {
				replace(pointed.range, with: reference, selection: refined, spacing: false, in: &state)
				formulaEditor = state
			}
			return
		}
		switch member {
		case .item(let item):
			point(at: .items(ItemSelection(category: category, item: item, occurrence: occurrence)))
		case .group(let group):
			point(at: .items(ItemSelection(category: worksheet.category(category)!, group: group, occurrence: occurrence)))
		}
	}

	private func replace(_ range: Range<Int>, with reference: String, selection: Selection, spacing: Bool, in state: inout FormulaEditorState) {
		var characters = Array(state.text)
		var insertion = reference
		if spacing, range.lowerBound > 0 {
			let previous = characters[range.lowerBound - 1]
			if !previous.isWhitespace, previous != "(" {
				insertion = " " + reference
			}
		}
		characters.replaceSubrange(range, with: Array(insertion))
		let start = range.lowerBound + insertion.count - reference.count
		let end = range.lowerBound + insertion.count
		state.text = String(characters)
		state.cursor = end..<end
		state.pointed = FormulaEditorState.Pointed(range: start..<end, selection: selection)
		state.generation += 1
	}

	// MARK: Lines

	/// Click, Shift-click and Command-click on a formula line.
	func clickFormula(_ id: FormulaID, modifiers: ClickModifiers) {
		if formulaEditor != nil {
			commitFormula(returningFocus: false)
		}
		if editor != nil, !commitEditing() {
			return
		}
		let formulas = worksheet.formulas
		if modifiers.contains(.command) {
			if selectedFormulas.contains(id) {
				selectedFormulas.remove(id)
			} else {
				selectedFormulas.insert(id)
			}
		} else if modifiers.contains(.shift), let anchor = formulas.firstIndex(where: { selectedFormulas.contains($0.id) }),
			let index = formulas.firstIndex(where: { $0.id == id })
		{
			selectedFormulas = Set(formulas[min(anchor, index)...max(anchor, index)].map(\.id))
		} else {
			selectedFormulas = [id]
		}
	}

	/// Up and Down arrows in the formula pane: the line before the first
	/// selected one or after the last; Shift adds it to the selection.
	func moveFormulaSelection(by delta: Int, extending: Bool) {
		let formulas = worksheet.formulas
		guard formulaEditor == nil, !formulas.isEmpty else {
			return
		}
		let selected = formulas.indices.filter { selectedFormulas.contains(formulas[$0].id) }
		let target: Int
		if let first = selected.first, let last = selected.last {
			target = min(max(delta < 0 ? first + delta : last + delta, 0), formulas.count - 1)
		} else {
			target = delta < 0 ? formulas.count - 1 : 0
		}
		let id = formulas[target].id
		if extending {
			selectedFormulas.insert(id)
		} else {
			selectedFormulas = [id]
		}
		requestFormulaReveal(id)
	}

	/// F2 in the formula pane: types into the first selected line.
	func editSelectedFormula() {
		guard formulaEditor == nil, let index = worksheet.formulas.firstIndex(where: { selectedFormulas.contains($0.id) }) else {
			return
		}
		beginFormula(line: index)
	}

	func selectAllFormulas() {
		selectedFormulas = Set(worksheet.formulas.filter { !$0.text.isEmpty }.map(\.id))
	}

	var canDeleteFormulas: Bool {
		formulaEditor == nil && !selectedFormulas.isEmpty
	}

	/// Delete: the cells the formulas computed are no longer computed.
	func deleteSelectedFormulas() {
		guard canDeleteFormulas else {
			return
		}
		performEdit(.setFormulas(worksheet.formulasRemoving(selectedFormulas)), Strings.actionDeleteFormulas)
		selectedFormulas = []
	}

	/// Return on a selected line: an empty line after it, ready for typing.
	func insertFormulaLine() {
		let formulas = worksheet.formulas
		guard formulaEditor == nil, let last = formulas.lastIndex(where: { selectedFormulas.contains($0.id) }) else {
			return
		}
		performEdit(.setFormulas(worksheet.formulasInsertingLine(at: last + 1)), Strings.actionInsertFormulaLine)
		beginFormula(line: last + 1)
	}

	/// The status bar warning: selects the first line with an error or a
	/// mismatch and shows it.
	func showFirstFormulaWarning() {
		let calculation = calculation
		guard let line = worksheet.formulas.first(where: { formula in
			switch calculation.checks[formula.id]?.status {
			case .error, .mismatch:
				true
			default:
				false
			}
		}) else {
			return
		}
		formulaPaneVisible = true
		selectedFormulas = [line.id]
		requestFormulaReveal(line.id)
	}
}

/// Undo target of an open formula line; removing its actions leaves the
/// document's steps alone.
final class FormulaUndoTarget {}
