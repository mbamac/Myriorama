// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import MyrioramaCore
import MyrioramaDrawing
import SwiftUI

/// What a function does: its signature, category and description, as
/// `Functions…` and the Functions Reference show it.
struct FunctionDetail: View {
	let info: FunctionInfo

	var body: some View {
		VStack(alignment: .leading, spacing: 6) {
			Text(verbatim: info.signature)
				.font(GridMetrics.font.monospaced().bold())
				.textSelection(.enabled)
			Text(Strings.functionCategory(info.category))
				.foregroundStyle(.secondary)
			Text(Strings.functionDescription(info.name))
				.fixedSize(horizontal: false, vertical: true)
				.textSelection(.enabled)
		}
		.frame(maxWidth: .infinity, alignment: .leading)
		// Selectable texts drop out of a combined element; each stays its own.
		.accessibilityElement(children: .contain)
		.accessibilityIdentifier("functions.detail")
	}
}

/// Functions whose name holds the search text, alphabetically.
func functions(matching search: String, in category: FunctionCategory? = nil) -> [FunctionInfo] {
	let wanted = search.trimmingCharacters(in: .whitespaces)
	return FunctionInfo.all.filter { info in
		(category == nil || info.category == category) && (wanted.isEmpty || info.name.localizedCaseInsensitiveContains(wanted))
	}
}

/// `Functions…`: the functions in alphabetical order with their category
/// and signature, and what the chosen one does; it goes into the formula
/// being typed.
struct FunctionsSheet: View {
	let session: WorksheetSession
	@Environment(\.dismiss) private var dismiss
	@State private var search = ""
	@State private var chosen: FunctionInfo.ID?

	private var shown: [FunctionInfo] {
		functions(matching: search)
	}

	var body: some View {
		VStack(alignment: .leading, spacing: 12) {
			Text(Strings.functionsTitle)
				.font(.headline)
			TextField(text: $search) {
				Text(Strings.functionsSearch)
			}
			.textFieldStyle(.roundedBorder)
			.autocorrectionDisabled()
			.accessibilityIdentifier("functions.search")
			List(shown, selection: $chosen) { entry in
				HStack {
					Text(verbatim: entry.signature)
						.font(GridMetrics.font.monospaced())
					Spacer()
					Text(Strings.functionCategory(entry.category))
						.foregroundStyle(.secondary)
				}
				.tag(entry.id)
				.accessibilityElement(children: .combine)
			}
			.frame(minHeight: 240)
			.contextMenu(forSelectionType: FunctionInfo.ID.self) { _ in
			} primaryAction: { ids in
				if let id = ids.first {
					insert(id)
				}
			}
			Group {
				if let info = chosen.flatMap(FunctionInfo.named) {
					FunctionDetail(info: info)
				} else {
					Text(Strings.functionsChoose)
						.foregroundStyle(.secondary)
						.frame(maxWidth: .infinity, alignment: .leading)
				}
			}
			.frame(minHeight: 96, alignment: .topLeading)
			HStack {
				Spacer()
				Button {
					dismiss()
				} label: {
					Text(Strings.cancel)
				}
				.keyboardShortcut(.cancelAction)
				Button {
					if let chosen {
						insert(chosen)
					}
				} label: {
					Text(Strings.functionsInsert)
				}
				.keyboardShortcut(.defaultAction)
				.disabled(chosen == nil || session.formulaEditor == nil)
				.accessibilityIdentifier("functions.insert")
			}
		}
		.padding(20)
		.frame(width: 460)
	}

	private func insert(_ id: FunctionInfo.ID) {
		guard let entry = FunctionInfo.named(id) else {
			return
		}
		if let arguments = entry.requiredArguments {
			session.insertFunction(entry.name, arguments: arguments)
		} else {
			session.functionsClosed()
			session.insertIntoFormula(entry.name)
		}
		dismiss()
	}
}
