// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import MyrioramaCore
import SwiftUI

/// The inspector: pages depending on what is selected. View while the
/// selection is in the data pane, Formulas while formulas are selected or
/// typed; Recalc, and Notes of the view shown (the part selected in the
/// Browser), always.
struct ModelInspector: View {
	enum Page: Hashable {
		case style
		case view
		case formulas
		case recalc
		case notes

		var title: LocalizedStringResource {
			switch self {
			case .style: Strings.inspectorStyle
			case .view: Strings.inspectorView
			case .formulas: Strings.inspectorFormulas
			case .recalc: Strings.inspectorRecalc
			case .notes: Strings.inspectorNotes
			}
		}
	}

	let session: WorksheetSession
	@State private var chosen = Page.style

	private var pages: [Page] {
		session.selectedFormulas.isEmpty && session.formulaEditor == nil ? [.style, .view, .recalc, .notes] : [.formulas, .recalc, .notes]
	}

	/// What is selected: one formula by its number, otherwise the name of
	/// the selection.
	private var title: Text {
		if session.formulaEditor == nil, session.selectedFormulas.count == 1, let id = session.selectedFormulas.first, let line = session.lineNumbers([id]).first {
			return Text(Strings.formulaLine(line))
		}
		return Text(verbatim: session.selectionName)
	}

	var body: some View {
		let pages = pages
		let page = pages.contains(chosen) ? chosen : pages[0]
		VStack(spacing: 0) {
			title
				.font(.headline)
				.lineLimit(1)
				.truncationMode(.middle)
				.frame(maxWidth: .infinity, alignment: .leading)
				.padding([.horizontal, .top], 8)
				.accessibilityAddTraits(.isHeader)
				.accessibilityIdentifier("inspector.title")
			Picker(selection: Binding { page } set: { chosen = $0 }) {
				ForEach(pages, id: \.self) { page in
					Text(page.title)
						.tag(page)
				}
			} label: {
				Text(Strings.inspectorPages)
			}
			.pickerStyle(.segmented)
			.labelsHidden()
			.padding(8)
			.accessibilityIdentifier("inspector.page")
			Form {
				switch page {
				case .style:
					StylePage(session: session)
				case .view:
					ViewPage(session: session)
				case .recalc:
					RecalcPage(session: session)
				case .formulas:
					FormulasPage(session: session)
				case .notes:
					NotesPage(session: session)
				}
			}
			.formStyle(.grouped)
		}
		.modifier(InspectorWidth())
		.onChange(of: session.selectedFormulas.isEmpty) { _, empty in
			chosen = empty ? .style : .formulas
		}
	}
}

/// Settings of the model for recalculation.
struct RecalcPage: View {
	let session: WorksheetSession

	var body: some View {
		let settings = session.modelSettings
		Picker(selection: binding(\.recalculation)) {
			Text(Strings.automatically)
				.tag(ModelSettings.Recalculation.automatic)
			Text(Strings.manually)
				.tag(ModelSettings.Recalculation.manual)
		} label: {
			Text(Strings.recalculateMode)
		}
		.pickerStyle(.radioGroup)
		.accessibilityIdentifier("inspector.recalculate")
		LabeledContent {
			HStack(spacing: 4) {
				TextField(value: binding(\.iterations), format: .number) {
					Text(Strings.iterations)
				}
				.labelsHidden()
				.frame(width: 64)
				.multilineTextAlignment(.trailing)
				.accessibilityIdentifier("inspector.iterations")
				Stepper(value: binding(\.iterations), in: ModelSettings.iterationRange) {
					Text(Strings.adjustIterations)
				}
				.labelsHidden()
			}
		} label: {
			Text(Strings.iterations)
		}
		.help(Text(verbatim: settings.iterations.formatted()))
	}

	/// A setting, changed as an undoable step; numbers outside the range
	/// are brought into it.
	private func binding<Value>(_ keyPath: WritableKeyPath<ModelSettings, Value>) -> Binding<Value> {
		Binding {
			session.modelSettings[keyPath: keyPath]
		} set: { value in
			var settings = session.modelSettings
			settings[keyPath: keyPath] = value
			settings.iterations = min(max(settings.iterations, ModelSettings.iterationRange.lowerBound), ModelSettings.iterationRange.upperBound)
			session.setModelSettings(settings)
		}
	}
}

/// Settings of the model for checking and showing formulas.
struct FormulasPage: View {
	let session: WorksheetSession

	var body: some View {
		Section {
			Toggle(isOn: binding(\.autoCheckFormulas)) {
				Text(Strings.autoCheckFormulas)
			}
			.accessibilityIdentifier("inspector.autoCheckFormulas")
		} header: {
			Text(Strings.checking)
		}
		Section {
			Toggle(isOn: binding(\.inlineFormulaErrors)) {
				Text(Strings.inlineFormulaErrors)
			}
			.accessibilityIdentifier("inspector.inlineFormulaErrors")
			Picker(selection: binding(\.overlapInfo)) {
				ForEach(ModelSettings.OverlapInfo.allCases) { setting in
					Text(setting.title)
						.tag(setting)
				}
			} label: {
				Text(Strings.overlapInfo)
			}
			.accessibilityIdentifier("inspector.overlapInfo")
			Toggle(isOn: binding(\.autoMarkCalculatedCells)) {
				Text(Strings.autoMarkCalculatedCells)
			}
			.accessibilityIdentifier("inspector.autoMarkCalculatedCells")
		} header: {
			Text(Strings.display)
		}
	}

	private func binding<Value>(_ keyPath: WritableKeyPath<ModelSettings, Value>) -> Binding<Value> {
		Binding {
			session.modelSettings[keyPath: keyPath]
		} set: { value in
			var settings = session.modelSettings
			settings[keyPath: keyPath] = value
			session.setModelSettings(settings)
		}
	}
}

/// Settings of the view shown: what it shows and how the row names stand.
struct ViewPage: View {
	let session: WorksheetSession

	var body: some View {
		Section {
			toggle(\.rowItemNames, Strings.rowItemNames, "rowItemNames")
			toggle(\.columnItemNames, Strings.columnItemNames, "columnItemNames")
			toggle(\.pageItemNames, Strings.pageItemNames, "pageItemNames")
			toggle(\.itemMarkers, Strings.itemMarkers, "itemMarkers")
			toggle(\.itemGridLines, Strings.itemGridLines, "itemGridLines")
			toggle(\.cellGridLines, Strings.cellGridLines, "cellGridLines")
			toggle(\.worksheetGrid, Strings.worksheetGridSetting, "worksheetGrid")
			toggle(\.categoryTiles, Strings.categoryTiles, "categoryTiles")
			toggle(\.pageBreaks, Strings.pageBreaks, "pageBreaks")
		} header: {
			Text(Strings.inThisViewShow)
		}
		Section {
			Picker(selection: binding(\.rowLayout)) {
				Text(Strings.rowLayoutBlock)
					.tag(ViewSettings.RowLayout.block)
				Text(Strings.rowLayoutOutline)
					.tag(ViewSettings.RowLayout.outline)
			} label: {
				Text(Strings.rowItemLayout)
			}
			.pickerStyle(.radioGroup)
			.accessibilityIdentifier("viewSettings.rowLayout")
			toggle(\.applyStylesToAllViews, Strings.applyStylesToAllViews, "applyStylesToAllViews")
			toggle(\.autoMarkCalculatingFormulas, Strings.autoMarkCalculatingFormulas, "autoMarkCalculatingFormulas")
		}
	}

	private func toggle(_ keyPath: WritableKeyPath<ViewSettings, Bool>, _ title: LocalizedStringResource, _ identifier: String) -> some View {
		Toggle(isOn: binding(keyPath)) {
			Text(title)
		}
		.accessibilityIdentifier("viewSettings." + identifier)
	}

	private func binding<Value>(_ keyPath: WritableKeyPath<ViewSettings, Value>) -> Binding<Value> {
		Binding {
			session.viewSettings[keyPath: keyPath]
		} set: { value in
			var settings = session.viewSettings
			settings[keyPath: keyPath] = value
			session.setViewSettings(settings)
		}
	}
}

/// The note of the view shown. Typing changes a draft; the note changes,
/// as one undoable step, when the field loses the keyboard.
struct NotesPage: View {
	let session: WorksheetSession
	@State private var draft = ""
	@State private var editedView: ViewID?
	@FocusState private var focused: Bool

	var body: some View {
		Section {
			TextEditor(text: $draft)
				.focused($focused)
				.frame(minHeight: 160)
				.font(.body)
				.accessibilityLabel(Text(Strings.inspectorNotes))
				.accessibilityIdentifier("inspector.notes")
				.onChange(of: draft) { _, text in
					if text.count > ViewLimits.noteLength {
						draft = String(text.prefix(ViewLimits.noteLength))
					}
				}
		} header: {
			Text(Strings.partTitle(worksheet: session.worksheet.name, view: session.view.name))
		}
		.onAppear(perform: load)
		.onChange(of: session.viewID) { oldView, _ in
			save(to: oldView)
			load()
		}
		.onChange(of: session.view.note) {
			if !focused {
				load()
			}
		}
		.onChange(of: focused) { _, isFocused in
			if !isFocused {
				save(to: session.viewID)
			}
		}
		.onDisappear {
			save(to: session.viewID)
		}
	}

	private func load() {
		draft = session.view.note
		editedView = session.viewID
	}

	private func save(to view: ViewID) {
		guard editedView == view, let worksheet = session.document.model.worksheets.first(where: { $0.view(view) != nil }) else {
			return
		}
		session.setNote(draft, of: view, in: worksheet.id)
	}
}

/// One fixed width for every page of both inspectors: a wider inspector
/// would take too much of the window, and changing the page must not move
/// the document. Pages fit their controls into it.
struct InspectorWidth: ViewModifier {
	static let width: CGFloat = 300

	func body(content: Content) -> some View {
		content
			.inspectorColumnWidth(min: Self.width, ideal: Self.width, max: Self.width)
	}
}
