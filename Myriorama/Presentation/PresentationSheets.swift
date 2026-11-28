// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import MyrioramaCore
import SwiftUI

/// `Create > Hotview` and `Create > Chart` in a model with presentations:
/// a new presentation or one of them.
struct HotviewTargetSheet: View {
	let session: WorksheetSession
	let makesChart: Bool
	@Environment(\.dismiss) private var dismiss
	/// `nil` for a new presentation.
	@State private var target: PresentationID?

	var body: some View {
		VStack(alignment: .leading, spacing: 12) {
			Text(makesChart ? Strings.addChartTitle : Strings.addHotviewTitle)
				.font(.headline)
				.accessibilityAddTraits(.isHeader)
			Picker(selection: $target) {
				Text(Strings.newPresentationChoice)
					.tag(PresentationID?.none)
				ForEach(session.document.model.presentations) { presentation in
					Text(verbatim: presentation.name)
						.tag(PresentationID?.some(presentation.id))
				}
			} label: {
				Text(Strings.addTo)
			}
			.accessibilityIdentifier("hotview.target")
			HStack {
				Spacer()
				Button(role: .cancel) {
					dismiss()
				} label: {
					Text(Strings.cancel)
				}
				.keyboardShortcut(.cancelAction)
				Button {
					dismiss()
					if makesChart {
						session.createChart(in: target)
					} else {
						session.createHotview(in: target)
					}
				} label: {
					Text(Strings.addButton)
				}
				.keyboardShortcut(.defaultAction)
				.accessibilityIdentifier("hotview.add")
			}
		}
		.padding(20)
		.frame(width: 340)
	}
}

/// `Paste Special…` in a presentation: the clipboard as a picture or as
/// text.
struct PresentationPasteSheet: View {
	let session: WorksheetSession
	@Environment(\.dismiss) private var dismiss
	@State private var kind: WorksheetSession.PresentationPaste?

	var body: some View {
		let kinds = session.presentationPasteKinds
		VStack(alignment: .leading, spacing: 12) {
			Text(Strings.pasteSpecialTitle)
				.font(.headline)
				.accessibilityAddTraits(.isHeader)
			Picker(selection: Binding { kind ?? kinds.first } set: { kind = $0 }) {
				Text(Strings.pasteAsPicture)
					.tag(WorksheetSession.PresentationPaste?.some(.picture))
					.disabled(!kinds.contains(.picture))
				Text(Strings.pasteAsText)
					.tag(WorksheetSession.PresentationPaste?.some(.text))
					.disabled(!kinds.contains(.text))
			} label: {
				Text(Strings.pasteSpecialTitle)
			}
			.pickerStyle(.inline)
			.labelsHidden()
			.accessibilityIdentifier("presentationPaste.kind")
			HStack {
				Spacer()
				Button(role: .cancel) {
					dismiss()
				} label: {
					Text(Strings.cancel)
				}
				.keyboardShortcut(.cancelAction)
				Button {
					let chosen = kind ?? kinds.first
					dismiss()
					if let chosen {
						session.pasteIntoPresentation(as: chosen)
					}
				} label: {
					Text(Strings.pasteButton)
				}
				.keyboardShortcut(.defaultAction)
				.disabled(kinds.isEmpty)
				.accessibilityIdentifier("presentationPaste.paste")
			}
		}
		.padding(20)
		.frame(width: 300)
	}
}
