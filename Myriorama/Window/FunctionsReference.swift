// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import MyrioramaCore
import MyrioramaDrawing
import SwiftUI

/// `Help > Functions Reference`: every function by category, with what it
/// does; the same descriptions as in `Functions…`.
struct FunctionsReference: View {
	static let windowID = "functions-reference"

	@State private var category: FunctionCategory?
	@State private var search = ""
	@State private var chosen: FunctionInfo.ID?

	private var shown: [FunctionInfo] {
		functions(matching: search, in: category)
	}

	var body: some View {
		NavigationSplitView {
			List(selection: $category) {
				Text(Strings.functionsAll)
					.tag(FunctionCategory?.none)
				ForEach(FunctionCategory.allCases, id: \.self) { category in
					Text(Strings.functionCategory(category))
						.tag(FunctionCategory?.some(category))
				}
			}
			.navigationSplitViewColumnWidth(min: 140, ideal: 160)
		} content: {
			List(shown, selection: $chosen) { info in
				Text(verbatim: info.name)
					.font(GridMetrics.font.monospaced())
					.tag(info.id)
			}
			.overlay {
				if shown.isEmpty {
					Text(Strings.functionsNoneFound)
						.foregroundStyle(.secondary)
				}
			}
			.searchable(text: $search, prompt: Text(Strings.functionsSearch))
			.navigationSplitViewColumnWidth(min: 160, ideal: 200)
		} detail: {
			Group {
				if let info = chosen.flatMap(FunctionInfo.named) {
					ScrollView {
						FunctionDetail(info: info)
							.padding(20)
					}
				} else {
					Text(Strings.functionsChoose)
						.foregroundStyle(.secondary)
						.multilineTextAlignment(.center)
						.padding(20)
						.frame(maxWidth: .infinity, maxHeight: .infinity)
				}
			}
			.frame(minWidth: 220, idealWidth: 280, maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
		}
		.autocorrectionDisabled()
		// Descriptions are a few sentences: the window stays narrow, so the
		// detail column does not leave a wide empty space.
		.frame(minWidth: 560, idealWidth: 640, maxWidth: 720, minHeight: 400, idealHeight: 460)
	}
}

/// `Help > Functions Reference`.
struct FunctionsReferenceCommands: Commands {
	@Environment(\.openWindow) private var openWindow

	var body: some Commands {
		CommandGroup(after: .help) {
			Button {
				openWindow(id: FunctionsReference.windowID)
			} label: {
				Text(Strings.functionsReference)
			}
		}
	}
}
