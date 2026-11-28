// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import MyrioramaCore
import SwiftUI

/// `Worksheet > Add Group Summary…`: the kind of summary for the selected
/// group.
struct GroupSummarySheet: View {
	let session: WorksheetSession
	let request: GroupSummaryRequest
	@Environment(\.dismiss) private var dismiss
	@State private var kind = SummaryKind.total

	var body: some View {
		VStack(alignment: .leading, spacing: 12) {
			Text(Strings.groupSummaryTitle)
				.font(.headline)
				.accessibilityAddTraits(.isHeader)
			Form {
				Picker(selection: $kind) {
					ForEach(SummaryKind.allCases, id: \.self) { choice in
						Text(Strings.summaryKind(choice))
							.tag(choice)
					}
				} label: {
					Text(Strings.groupSummaryKind)
				}
				.pickerStyle(.inline)
				.accessibilityIdentifier("groupSummary.kind")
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
					session.addGroupSummary(kind, to: request)
					dismiss()
				} label: {
					Text(Strings.groupSummaryAdd)
				}
				.keyboardShortcut(.defaultAction)
				.accessibilityIdentifier("groupSummary.add")
			}
		}
		.padding(20)
		.frame(width: 360)
	}
}
