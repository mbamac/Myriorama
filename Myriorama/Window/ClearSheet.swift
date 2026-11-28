// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import MyrioramaCore
import SwiftUI

/// `Edit > Clear…`: what to take out of the selected cells.
struct ClearSheet: View {
	let session: WorksheetSession
	@Environment(\.dismiss) private var dismiss
	@State private var mode = Choice.data(.dataOnly)

	/// What the sheet offers: data (as Delete clears it) or styles.
	enum Choice: Hashable {
		case data(ClearMode)
		case styles
	}

	var body: some View {
		VStack(alignment: .leading, spacing: 12) {
			Text(Strings.clearTitle)
				.font(.headline)
				.accessibilityAddTraits(.isHeader)
			Form {
				Picker(selection: $mode) {
					Text(Strings.clearDataOnly)
						.tag(Choice.data(.dataOnly))
					Text(Strings.clearDataAndCalculated)
						.tag(Choice.data(.dataAndCalculatedValues))
					Text(Strings.clearStylesOnly)
						.tag(Choice.styles)
				} label: {
					Text(Strings.clearTitle)
				}
				.pickerStyle(.inline)
				.labelsHidden()
				.accessibilityIdentifier("clear.mode")
			}
			HStack {
				Spacer()
				Button(role: .cancel) {
					dismiss()
				} label: {
					Text(Strings.cancel)
				}
				.keyboardShortcut(.cancelAction)
				Button {
					switch mode {
					case .data(let mode):
						session.clear(mode)
					case .styles:
						session.clearStyles()
					}
					dismiss()
				} label: {
					Text(Strings.clearButton)
				}
				.keyboardShortcut(.defaultAction)
				.accessibilityIdentifier("clear.clear")
			}
		}
		.padding(20)
		.frame(width: 320)
	}
}
