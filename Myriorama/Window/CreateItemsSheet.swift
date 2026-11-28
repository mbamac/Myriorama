// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import SwiftUI

/// `Create > Items…`: several items at once next to the selected item.
struct CreateItemsSheet: View {
	let session: WorksheetSession
	@Environment(\.dismiss) private var dismiss
	@State private var count = 1
	@State private var firstName = ""
	@State private var before = false

	var body: some View {
		VStack(alignment: .leading, spacing: 12) {
			Text(Strings.createItemsTitle)
				.font(.headline)
			Form {
				TextField(value: $count, format: .number) {
					Text(Strings.numberOfItems)
				}
				.accessibilityIdentifier("createItems.count")
				TextField(text: $firstName) {
					Text(Strings.firstItemName)
				}
				.autocorrectionDisabled()
				.accessibilityIdentifier("createItems.firstName")
				Toggle(isOn: $before) {
					Text(Strings.createBefore)
				}
				.accessibilityIdentifier("createItems.before")
			}
			if let message = session.message {
				Text(message.text)
					.font(.callout)
					.foregroundStyle(.secondary)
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
					if session.createItems(count: count, firstName: firstName, before: before) {
						dismiss()
					}
				} label: {
					Text(Strings.create)
				}
				.keyboardShortcut(.defaultAction)
				.disabled(count < 1 || count > Self.maximumCount)
			}
		}
		.padding(20)
		.frame(width: 360)
		// The status bar under the sheet is hidden; its message is read here.
		.onChange(of: session.message) { _, message in
			if let message {
				AccessibilityNotification.Announcement(AttributedString(localized: message.text)).post()
			}
		}
	}

	/// Keeps a mistyped count from creating a worksheet nobody can use.
	private static let maximumCount = 10_000
}
