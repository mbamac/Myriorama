// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import MyrioramaCore
import SwiftUI

/// Buttons at the bottom of a sheet: Cancel and the default action.
struct SheetButtons: View {
	let title: LocalizedStringResource
	let identifier: String
	let action: () -> Void
	@Environment(\.dismiss) private var dismiss

	var body: some View {
		HStack {
			Spacer()
			Button(role: .cancel) {
				dismiss()
			} label: {
				Text(Strings.cancel)
			}
			.keyboardShortcut(.cancelAction)
			Button(action: action) {
				Text(title)
			}
			.keyboardShortcut(.defaultAction)
			.accessibilityIdentifier(identifier)
		}
	}
}

/// The status bar under a sheet is hidden; its message shows and is read in
/// the sheet.
private struct SheetMessage: View {
	let session: WorksheetSession

	var body: some View {
		Group {
			if let message = session.message {
				Text(message.text)
					.font(.callout)
					.foregroundStyle(.secondary)
					.fixedSize(horizontal: false, vertical: true)
					.accessibilityIdentifier("sheet.message")
			}
		}
		.onChange(of: session.message) { _, message in
			if let message {
				AccessibilityNotification.Announcement(AttributedString(localized: message.text)).post()
			}
		}
	}
}

/// `Edit > Paste Special…`: which parts of the copied cells to paste and how
/// values combine with the cells' own.
struct PasteSpecialSheet: View {
	let session: WorksheetSession
	@Environment(\.dismiss) private var dismiss
	@State private var options = PasteOptions()

	var body: some View {
		VStack(alignment: .leading, spacing: 12) {
			Text(Strings.pasteSpecialTitle)
				.font(.headline)
				.accessibilityAddTraits(.isHeader)
			Form {
				Section {
					Toggle(isOn: $options.values) {
						Text(Strings.pasteSpecialValues)
					}
					.accessibilityIdentifier("pasteSpecial.values")
					Toggle(isOn: $options.styles) {
						Text(Strings.pasteSpecialStyles)
					}
					.accessibilityIdentifier("pasteSpecial.styles")
				} header: {
					Text(Strings.pasteSpecialPaste)
				}
				Section {
					Picker(selection: $options.operation) {
						Text(Strings.pasteSpecialReplace).tag(PasteOperation.replace)
						Text(Strings.pasteSpecialAdd).tag(PasteOperation.add)
						Text(Strings.pasteSpecialSubtract).tag(PasteOperation.subtract)
						Text(Strings.pasteSpecialEmptyOnly).tag(PasteOperation.emptyCellsOnly)
					} label: {
						Text(Strings.pasteSpecialPasteValues)
					}
					.pickerStyle(.inline)
					.labelsHidden()
					.disabled(!options.values)
					.accessibilityIdentifier("pasteSpecial.operation")
				} header: {
					Text(Strings.pasteSpecialPasteValues)
				}
				Toggle(isOn: $options.transpose) {
					Text(Strings.pasteSpecialTranspose)
				}
				.accessibilityIdentifier("pasteSpecial.transpose")
			}
			SheetButtons(title: Strings.pasteSpecialButton, identifier: "pasteSpecial.paste") {
				session.pasteSpecial(options)
				dismiss()
			}
			.disabled(!options.values && !options.styles)
		}
		.padding(20)
		.frame(width: 360)
	}
}

/// `Worksheet > Data Fill…`: numbers, dates or times into the selected cells
/// or item names.
struct DataFillSheet: View {
	let session: WorksheetSession
	@Environment(\.dismiss) private var dismiss
	@State private var request = DataFillRequest()

	var body: some View {
		VStack(alignment: .leading, spacing: 12) {
			Text(Strings.dataFillTitle)
				.font(.headline)
				.accessibilityAddTraits(.isHeader)
			Form {
				field($request.start, Strings.dataFillStart, "dataFill.start")
				field($request.step, Strings.dataFillStep, "dataFill.step")
				field($request.end, Strings.dataFillEnd, "dataFill.end")
				Picker(selection: $request.stepType) {
					ForEach(FillStepType.allCases, id: \.self) { type in
						Text(Self.title(type)).tag(type)
					}
				} label: {
					Text(Strings.dataFillStepType)
				}
				.accessibilityIdentifier("dataFill.stepType")
				Picker(selection: $request.order) {
					Text(Strings.dataFillByRow).tag(FillOrder.byRow)
					Text(Strings.dataFillByColumn).tag(FillOrder.byColumn)
				} label: {
					Text(Strings.dataFillOrder)
				}
				.pickerStyle(.inline)
				.disabled(session.dataFillsNames)
				.accessibilityIdentifier("dataFill.order")
			}
			SheetMessage(session: session)
			SheetButtons(title: Strings.dataFillButton, identifier: "dataFill.fill") {
				if session.dataFill(request) {
					dismiss()
				}
			}
		}
		.padding(20)
		.frame(width: 360)
	}

	private func field(_ text: Binding<String>, _ label: LocalizedStringResource, _ identifier: String) -> some View {
		TextField(text: text) {
			Text(label)
		}
		.autocorrectionDisabled()
		.accessibilityIdentifier(identifier)
	}

	static func title(_ type: FillStepType) -> LocalizedStringResource {
		switch type {
		case .linear: Strings.dataFillLinear
		case .geometric: Strings.dataFillGeometric
		case .days: Strings.dataFillByDays
		case .weeks: Strings.dataFillByWeeks
		case .months: Strings.dataFillByMonths
		case .years: Strings.dataFillByYears
		}
	}
}

/// `Worksheet > Sort Items…`: the selected items by cell contents (up to
/// three keys) or by name. Its choices live in the session, so the sheet
/// can go away while a key is chosen in the grid.
struct SortItemsSheet: View {
	@Bindable var session: WorksheetSession
	@Environment(\.dismiss) private var dismiss
	@State private var choices: [SortKeyChoice] = []

	var body: some View {
		VStack(alignment: .leading, spacing: 12) {
			Text(Strings.sortTitle)
				.font(.headline)
				.accessibilityAddTraits(.isHeader)
			Form {
				Picker(selection: $session.sortSheet.byNames) {
					Text(Strings.sortCellContents).tag(false)
					Text(Strings.sortItemNames).tag(true)
				} label: {
					Text(Strings.sortBy)
				}
				.pickerStyle(.inline)
				.accessibilityIdentifier("sort.by")
				if session.sortSheet.byNames {
					direction($session.sortSheet.namesAscending, identifier: "sort.namesDirection")
				} else {
					ForEach(0..<3, id: \.self) { index in
						keyRow(index)
					}
				}
				Toggle(isOn: $session.sortSheet.ignoreCase) {
					Text(Strings.sortIgnoreCase)
				}
				.accessibilityIdentifier("sort.ignoreCase")
			}
			SheetButtons(title: Strings.sortButton, identifier: "sort.sort") {
				sort()
				dismiss()
			}
			.disabled(!session.sortSheet.byNames && session.sortSheet.keys[0] == nil)
		}
		.padding(20)
		.frame(width: 440)
		.onAppear {
			choices = session.sortKeyChoices
		}
	}

	@ViewBuilder
	private func keyRow(_ index: Int) -> some View {
		let label = [Strings.sortFirstKey, Strings.sortSecondKey, Strings.sortThirdKey][index]
		let enabled = index == 0 || session.sortSheet.keys[index - 1] != nil
		HStack {
			Picker(selection: $session.sortSheet.keys[index]) {
				if index > 0 {
					Text(Strings.sortNoKey).tag(String?.none)
				}
				ForEach(choices) { choice in
					Text(verbatim: choice.name).tag(Optional(choice.id))
				}
			} label: {
				Text(label)
			}
			.accessibilityIdentifier("sort.key\(index + 1)")
			Button {
				session.pickSortKeyInGrid(index)
			} label: {
				Text(Strings.sortChooseInGrid)
			}
			.accessibilityIdentifier("sort.choose\(index + 1)")
		}
		.disabled(!enabled)
		direction($session.sortSheet.ascending[index], identifier: "sort.direction\(index + 1)")
			.disabled(session.sortSheet.keys[index] == nil)
	}

	private func direction(_ value: Binding<Bool>, identifier: String) -> some View {
		Picker(selection: value) {
			Text(Strings.sortAscending).tag(true)
			Text(Strings.sortDescending).tag(false)
		} label: {
			Text(Strings.sortDirection)
		}
		.pickerStyle(.segmented)
		.accessibilityIdentifier(identifier)
	}

	private func sort() {
		let state = session.sortSheet
		if state.byNames {
			session.sortItems(.names(ascending: state.namesAscending), ignoreCase: state.ignoreCase)
			return
		}
		var sortKeys: [SortKey] = []
		for index in 0..<3 {
			// A key after an empty one does not count.
			guard let id = state.keys[index], let choice = choices.first(where: { $0.id == id }) else {
				break
			}
			sortKeys.append(SortKey(items: choice.items, ascending: state.ascending[index]))
		}
		session.sortItems(.cells(sortKeys), ignoreCase: state.ignoreCase)
	}
}
