// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import MyrioramaCore
import MyrioramaDrawing
import SwiftUI

/// Formula lines of the worksheet, numbered by priority, with their status
/// and messages; the line being typed has a field and the formula bar.
struct FormulaPane: View {
	let worksheet: Worksheet
	/// Document revision. Checks are not observed; a new revision redraws
	/// the lines with the checks of the edit.
	let revision: Int
	@Bindable var session: WorksheetSession
	@FocusState private var paneFocused: Bool
	@AppStorage(SettingsKey.monospaceFontFamily) private var fontFamily = ""
	@AppStorage(SettingsKey.monospaceFontSize) private var fontSize = AppSettings.fontSize
	@AppStorage(SettingsKey.markColor) private var markColor = ""

	/// Formulas are shown in the monospace font of the settings.
	private var font: Font {
		AppSettings.monospaceFont(family: fontFamily, size: fontSize)
	}

	var body: some View {
		let checks = session.calculation.checks
		let marks = session.formulaMarks
		let settings = session.modelSettings
		let highlighter = FormulaHighlighter(worksheet: worksheet, model: session.document.model)
		VStack(spacing: 0) {
			if session.formulaEditor != nil {
				FormulaBar(session: session)
				Divider()
			}
			ScrollViewReader { proxy in
				ScrollView {
					LazyVStack(alignment: .leading, spacing: 0) {
						ForEach(Array(worksheet.formulas.enumerated()), id: \.element.id) { index, formula in
							row(index: index, formula: formula, check: checks[formula.id], mark: marks[formula.id], settings: settings, highlighter: highlighter)
						}
					}
				}
				// A click below the lines ends the formula as Return does;
				// the keyboard stays in the pane.
				.background {
					Color.clear
						.contentShape(Rectangle())
						.onTapGesture {
							session.commitFormula(returningFocus: false)
							paneFocused = true
						}
				}
				.onChange(of: session.formulaRevealRequest?.generation) {
					if let line = session.formulaRevealRequest?.line {
						proxy.scrollTo(line)
					}
				}
			}
			.accessibilityElement(children: .contain)
			.accessibilityLabel(Text(Strings.formulas))
			// Stays focusable while a line is typed: a click on the empty
			// last line focuses the pane before the field takes the
			// keyboard, and the keys in between are passed to the formula.
			// The formula bar is outside: a click on its buttons would take
			// the keyboard from the field, which then reports its cursor at
			// the start of the text.
			.focusable()
			.focused($paneFocused)
			.focusEffectDisabled()
			.onKeyPress(phases: .down) { press in
				handle(press) ? .handled : .ignored
			}
			.clipboardCommands(session)
		}
		.background(.background)
	}

	private func row(index: Int, formula: Formula, check: FormulaCheck?, mark: FormulaMark?, settings: ModelSettings, highlighter: FormulaHighlighter) -> some View {
		line(index: index, formula: formula, check: check, mark: mark, settings: settings, highlighter: highlighter)
			// A line between formulas: a long formula wraps, and its lines
			// would run into the next.
			.overlay(alignment: .bottom) {
				Rectangle()
					.fill(GridStyle.gridLine)
					.frame(height: 1)
					.accessibilityHidden(true)
			}
			.id(formula.id)
	}

	private func line(index: Int, formula: Formula, check: FormulaCheck?, mark: FormulaMark?, settings: ModelSettings, highlighter: FormulaHighlighter) -> some View {
		let editing = session.formulaEditor?.line == index
		let selected = session.selectedFormulas.contains(formula.id)
		let background: Color = mark.map { GridStyle.markFill($0, color: AppSettings.markColor(markColor)) } ?? .clear
		let selectionBackground: Color = selected ? GridStyle.selectionFill(emphasized: paneFocused) : .clear
		return lineContent(index: index, formula: formula, check: check, mark: mark, settings: settings, editing: editing, selected: selected, highlighter: highlighter)
			.font(font)
			.padding(.horizontal, 8)
			.padding(.vertical, 3)
			.background(background)
			.background(selectionBackground)
			// Dragging a line to another place changes its priority.
			.draggable(formula.id.description) {
				Text(verbatim: formula.text)
					.font(font)
					.padding(4)
			}
			.dropDestination(for: String.self) { dropped, _ in
				guard let text = dropped.first, let uuid = UUID(uuidString: text) else {
					return false
				}
				session.moveFormula(FormulaID(uuid: uuid), to: index)
				return true
			}
			.contentShape(Rectangle())
			.contextMenu {
				if !editing, !formula.text.isEmpty {
					FormulaLineMenu(session: session, formula: formula)
				}
			}
			.gesture(TapGesture(count: 2).onEnded {
				session.beginFormula(line: index)
			})
			.simultaneousGesture(TapGesture(count: 1).onEnded {
				guard !editing else {
					return
				}
				// The empty last line is the place for a new formula.
				if formula.text.isEmpty, index == worksheet.formulas.count - 1 {
					session.beginFormula(line: index)
					return
				}
				session.clickFormula(formula.id, modifiers: .current)
				paneFocused = true
			})
	}

	@ViewBuilder
	private func lineContent(index: Int, formula: Formula, check: FormulaCheck?, mark: FormulaMark?, settings: ModelSettings, editing: Bool, selected: Bool, highlighter: FormulaHighlighter) -> some View {
		VStack(alignment: .leading, spacing: 1) {
			HStack(alignment: .firstTextBaseline, spacing: 6) {
				FormulaStatusIcon(status: check?.status)
					.frame(width: 14)
					.accessibilityIdentifier("formulaStatus:\(index + 1)")
					.onTapGesture {
						session.clickFormulaStatus(formula.id)
						paneFocused = true
					}
				if editing, let state = session.formulaEditor {
					number(index)
					FormulaLineEditor(session: session, state: state)
				} else {
					// One element for number and text: an empty line's text alone
					// would not appear to accessibility at all.
					HStack(alignment: .firstTextBaseline, spacing: 6) {
						number(index)
						Text(Self.text(formula.text, underlining: check?.status == .error ? check?.problem?.range : nil, bold: highlighter.syntaxRanges(in: formula.text)))
							.frame(maxWidth: .infinity, alignment: .leading)
					}
					.frame(minHeight: 14)
					.accessibilityElement(children: .ignore)
					.accessibilityLabel(Text(Strings.formulaLine(index + 1)))
					.accessibilityValue(Text(verbatim: formula.text))
					.accessibilityAddTraits(selected ? [.isStaticText, .isSelected] : .isStaticText)
					.accessibilityIdentifier("formula:\(index + 1)")
					.accessibilityHint(check?.problem.map { Text(Strings.formulaProblem($0.kind)) } ?? Text(verbatim: ""))
					.accessibilityCustomContent(Text(Strings.markedHeading), Self.markText(mark), importance: .high)
					.accessibilityAction {
						session.clickFormula(formula.id, modifiers: [])
					}
					.accessibilityAction(named: Text(Strings.editAction)) {
						session.beginFormula(line: index)
					}
					.accessibilityAction(named: Text(Strings.actionInsertFormulaLine)) {
						session.clickFormula(formula.id, modifiers: [])
						session.insertFormulaLine()
					}
					.accessibilityAction(named: Text(Strings.actionDeleteFormulas)) {
						if !selected {
							session.clickFormula(formula.id, modifiers: [])
						}
						session.deleteSelectedFormulas()
					}
				}
			}
			if !editing, settings.inlineFormulaErrors, let problem = check?.problem {
				Text(Strings.formulaProblem(problem.kind))
					.font(.caption)
					.foregroundStyle(check?.status == .error ? AnyShapeStyle(.red) : AnyShapeStyle(.secondary))
					.padding(.leading, 50)
					.accessibilityIdentifier("formulaMessage:\(index + 1)")
			}
			if !editing, settings.overlapInfo != .off {
				overlapInfo(formula.id, audit: settings.overlapInfo == .audit, line: index + 1)
			}
		}
	}

	/// The marking is shown by color only; VoiceOver reads it from here.
	private static func markText(_ mark: FormulaMark?) -> Text {
		switch mark {
		case .computes:
			Text(Strings.markFormulaComputes)
		case .covered:
			Text(Strings.markFormulaCovered)
		case nil:
			Text(verbatim: "")
		}
	}

	/// Which formulas share cells with this one, and with Audit the cells
	/// whose entered values cover its results.
	@ViewBuilder
	private func overlapInfo(_ id: FormulaID, audit: Bool, line: Int) -> some View {
		let sentences = overlapSentences(id, audit: audit)
		if !sentences.isEmpty {
			VStack(alignment: .leading, spacing: 0) {
				ForEach(sentences.indices, id: \.self) { index in
					Text(sentences[index])
				}
			}
			.font(.caption)
			.foregroundStyle(.secondary)
			.padding(.leading, 50)
			// One element read as its sentences one after another.
			.accessibilityElement(children: .ignore)
			.accessibilityLabel(Text(verbatim: sentences.map { String(localized: $0) }.joined(separator: "\n")))
			.accessibilityAddTraits(.isStaticText)
			.accessibilityIdentifier("formulaOverlap:\(line)")
		}
	}

	private func overlapSentences(_ id: FormulaID, audit: Bool) -> [LocalizedStringResource] {
		var sentences: [LocalizedStringResource] = []
		if let overlap = session.calculation.overlaps[id] {
			if !overlap.overlaps.isEmpty {
				sentences.append(Strings.overlaps(session.lineNumbers(overlap.overlaps)))
			}
			if !overlap.overlappedBy.isEmpty {
				sentences.append(Strings.overlappedBy(session.lineNumbers(overlap.overlappedBy)))
			}
		}
		if audit, let entered = session.enteredOverResults(of: id) {
			let names = entered.names.joined(separator: ", ")
			sentences.append(entered.more > 0 ? Strings.enteredOverResultsAndMore(names, entered.more) : Strings.enteredOverResults(names))
		}
		return sentences
	}

	private func number(_ index: Int) -> some View {
		Text(index + 1, format: .number)
			.monospacedDigit()
			.foregroundStyle(.secondary)
			.frame(minWidth: 24, alignment: .trailing)
	}

	/// The formula with its syntax bold and the place of the error
	/// underlined. Ranges are in characters.
	static func text(_ text: String, underlining range: Range<Int>?, bold syntax: [Range<Int>] = []) -> AttributedString {
		var attributed = AttributedString(text)
		let count = attributed.characters.count
		for part in syntax where part.upperBound <= count {
			let start = attributed.index(attributed.startIndex, offsetByCharacters: part.lowerBound)
			let end = attributed.index(attributed.startIndex, offsetByCharacters: part.upperBound)
			attributed[start..<end].inlinePresentationIntent = .stronglyEmphasized
		}
		guard let range, !text.isEmpty else {
			return attributed
		}
		let lower = min(range.lowerBound, count - 1)
		let upper = max(min(range.upperBound, count), lower + 1)
		let start = attributed.index(attributed.startIndex, offsetByCharacters: lower)
		let end = attributed.index(attributed.startIndex, offsetByCharacters: upper)
		attributed[start..<end].underlineStyle = Text.LineStyle(pattern: .solid, color: .red)
		return attributed
	}

	/// The function key F2, which starts typing into the selected line.
	private static let f2Key = KeyEquivalent(Character(UnicodeScalar(0xF705)!))

	private func handle(_ press: KeyPress) -> Bool {
		if session.formulaEditor != nil {
			// Keys of the formula field pass through here too; only those
			// that reach the pane before the field has the keyboard are
			// taken.
			guard !session.formulaFieldFocused else {
				return false
			}
			switch press.key {
			case .return:
				session.commitFormula()
			case .escape:
				session.cancelFormula()
			default:
				guard press.modifiers.isDisjoint(with: [.command, .control]), !press.characters.isEmpty else {
					return false
				}
				session.typeIntoFormula(press.characters)
			}
			return true
		}
		switch press.key {
		case .upArrow, .downArrow:
			session.moveFormulaSelection(by: press.key == .upArrow ? -1 : 1, extending: press.modifiers.contains(.shift))
		case Self.f2Key:
			session.editSelectedFormula()
		case .delete, .deleteForward, KeyEquivalent("\u{7F}"):
			session.deleteSelectedFormulas()
		case .return:
			session.insertFormulaLine()
		case KeyEquivalent("a") where press.modifiers == .command:
			session.selectAllFormulas()
		default:
			return false
		}
		return true
	}
}

/// The field for the line being typed, bound to the session's text and
/// cursor, so pointing and the formula bar change what the field shows.
struct FormulaLineEditor: View {
	let session: WorksheetSession
	let state: FormulaEditorState
	@FocusState private var focused: Bool

	var body: some View {
		TextField(text: textBinding, selection: selectionBinding, axis: .vertical) {
			Text(Strings.formulaEditor)
		}
		.textFieldStyle(.plain)
		.autocorrectionDisabled()
		.focused($focused)
		.accessibilityIdentifier("formulaEditor")
		.onAppear {
			focused = true
		}
		.onChange(of: state.generation) {
			focused = true
		}
		.onChange(of: focused, initial: true) { _, focused in
			session.formulaFieldFocused = focused
		}
		.onDisappear {
			session.formulaFieldFocused = false
		}
		// Handled before the field: a change of the text made by the session
		// while the field is processing a typed key does not reach it.
		.onKeyPress(characters: CharacterSet(charactersIn: "=+-*/^&<>"), phases: .down) { press in
			session.typeOperatorAfterPointing(press.characters) ? .handled : .ignored
		}
		.onKeyPress(.return, phases: .down) { press in
			// Option-Return puts a line break into the formula.
			if press.modifiers.contains(.option) {
				return .ignored
			}
			session.commitFormula()
			return .handled
		}
		.onSubmit {
			session.commitFormula()
		}
		.onKeyPress(.escape) {
			session.cancelFormula()
			return .handled
		}
	}

	/// Changes come only while the field has the keyboard: when it loses
	/// it, the field writes back its text, which may be older than the
	/// session's.
	private var textBinding: Binding<String> {
		Binding {
			session.formulaEditor?.text ?? ""
		} set: { text in
			if focused {
				session.formulaTextChanged(text)
			}
		}
	}

	private var selectionBinding: Binding<TextSelection?> {
		Binding {
			guard let state = session.formulaEditor else {
				return nil
			}
			let text = state.text
			let lower = text.index(text.startIndex, offsetBy: min(state.cursor.lowerBound, text.count))
			let upper = text.index(text.startIndex, offsetBy: min(state.cursor.upperBound, text.count))
			return TextSelection(range: lower..<upper)
		} set: { selection in
			guard focused, let text = session.formulaEditor?.text, case .selection(let range) = selection?.indices else {
				return
			}
			let lower = text.distance(from: text.startIndex, to: min(range.lowerBound, text.endIndex))
			let upper = text.distance(from: text.startIndex, to: min(range.upperBound, text.endIndex))
			session.formulaCursorChanged(lower..<max(lower, upper))
		}
	}
}

/// Status of a formula line; empty and comment-only lines have none.
struct FormulaStatusIcon: View {
	let status: FormulaCheck.Status?

	var body: some View {
		switch status {
		case .checked:
			image("checkmark.circle", .secondary, Strings.statusChecked)
		case .error:
			image("xmark.octagon.fill", .red, Strings.statusError)
		case .mismatch:
			image("exclamationmark.triangle.fill", .yellow, Strings.statusMismatch)
		case .circular:
			image("arrow.triangle.2.circlepath", .orange, Strings.statusCircular)
		case .unchecked:
			image("questionmark.circle", .secondary, Strings.statusUnchecked)
		case nil:
			Color.clear
				.frame(width: 1, height: 1)
				.accessibilityHidden(true)
		}
	}

	private func image(_ name: String, _ style: some ShapeStyle, _ label: LocalizedStringResource) -> some View {
		Image(systemName: name)
			.foregroundStyle(style)
			.imageScale(.small)
			.accessibilityLabel(Text(label))
	}
}

/// Buttons over the formula pane while a formula is typed.
struct FormulaBar: View {
	let session: WorksheetSession

	var body: some View {
		HStack(spacing: 2) {
			ForEach(["=", "+", "-", "*", "/", "^"], id: \.self) { symbol in
				button(symbol) {
					session.insertOperator(symbol)
				}
			}
			ForEach([":", ".", ","], id: \.self) { symbol in
				button(symbol) {
					session.insertIntoFormula(symbol)
				}
			}
			button("( )") {
				session.insertIntoFormula("()", selecting: 1..<1)
			}
			Divider()
				.frame(height: 14)
			Button {
				session.showFunctions()
			} label: {
				Text(Strings.functionsCommand)
			}
			.accessibilityIdentifier("formulaBar.functions")
			Divider()
				.frame(height: 14)
			button("In") {
				session.insertInClause()
			}
			button("This") {
				session.insertIntoFormula("[THIS]")
			}
			button("Next") {
				session.insertIntoFormula("[NEXT]")
			}
			button("Prev") {
				session.insertIntoFormula("[PREV]")
			}
			Spacer(minLength: 0)
		}
		// Without a frame, neighbouring words run together into one label.
		.buttonStyle(.bordered)
		.controlSize(.small)
		.padding(.horizontal, 8)
		.frame(height: 24)
		.accessibilityElement(children: .contain)
		.accessibilityLabel(Text(Strings.formulaBar))
	}

	/// Symbols and keywords of the formula language are not translated.
	private func button(_ symbol: String, action: @escaping () -> Void) -> some View {
		Button(action: action) {
			Text(verbatim: symbol)
				.font(GridMetrics.font.monospaced())
				.frame(minWidth: 18)
		}
		.accessibilityIdentifier("formulaBar." + symbol)
	}
}

/// Commands of a formula line, for its context menu. They act on the
/// selected lines when the menu opens on one of them, otherwise on this
/// line, which becomes selected.
struct FormulaLineMenu: View {
	let session: WorksheetSession
	let formula: Formula

	/// The menu belongs to the whole selection only when the line is in it.
	private var lines: [Formula] {
		guard session.selectedFormulas.contains(formula.id) else {
			return [formula]
		}
		return session.worksheet.formulas.filter { session.selectedFormulas.contains($0.id) }
	}

	private func prepare() {
		if !session.selectedFormulas.contains(formula.id) {
			session.clickFormula(formula.id, modifiers: [])
		}
	}

	var body: some View {
		let lines = lines
		let single = lines.count == 1
		let overlaps = !(session.calculation.overlaps[formula.id]?.isEmpty ?? true)
		Button {
			prepare()
			session.checkFormulas()
		} label: {
			Text(Strings.menuCheck)
		}
		.disabled(!lines.contains { $0.isUnchecked })
		Button {
			prepare()
			session.mark()
		} label: {
			Text(Strings.markCells)
		}
		.disabled(!single || session.calculation.checks[formula.id] == nil)
		Button {
			prepare()
			session.formulaPaneVisible = true
			session.formulaOverlapShown = true
		} label: {
			Text(Strings.menuFormulaOverlap)
		}
		.disabled(!single || !overlaps)
		Divider()
		Button {
			prepare()
			session.cut()
		} label: {
			Text(Strings.menuCut)
		}
		Button {
			prepare()
			session.copy()
		} label: {
			Text(Strings.menuCopy)
		}
		Button {
			prepare()
			session.paste()
		} label: {
			Text(Strings.menuPaste)
		}
		.disabled(!session.pasteboard.hasPastableContent)
		Button {
			prepare()
			session.deleteSelectedFormulas()
		} label: {
			Text(Strings.menuDelete)
		}
	}
}
