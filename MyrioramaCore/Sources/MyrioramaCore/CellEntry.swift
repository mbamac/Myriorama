// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation

/// Turns what the user typed into a cell into a value, and a value back into
/// the text shown in a cell.
public enum CellEntry {
	/// Words for special values; they belong to the formula language and are
	/// not localized.
	public static let errorText = "Error"
	public static let naText = "NA"

	/// Interprets typed text: empty text empties the cell; a leading `"`
	/// forces text; `@NA` and `@ERR` enter special values; numbers, dates and
	/// times in the region's notation become numbers (7.2); anything else is
	/// text.
	public static func value(for entry: String, locale: Locale) -> CellValue? {
		EntryRecognizer(locale: locale).recognize(entry).value
	}

	/// Text shown in a cell in the General format: up to 15 significant
	/// digits with the region's decimal separator.
	public static func displayText(for value: CellValue, locale: Locale) -> String {
		switch value {
		case .number(let number):
			let magnitude = abs(number)
			let scientific = magnitude >= 1e15 || (magnitude != 0 && magnitude < 1e-9)
			let style = FloatingPointFormatStyle<Double>.number
				.locale(locale)
				.grouping(.never)
				.precision(.significantDigits(1...15))
			return scientific ? number.formatted(style.notation(.scientific)) : number.formatted(style)
		case .text(let text):
			return text
		case .error:
			return errorText
		case .na:
			return naText
		case .blank:
			return ""
		}
	}

	/// Text put into the editor when an existing cell is edited.
	public static func editingText(for value: CellValue?, locale: Locale) -> String {
		switch value {
		case nil, .blank:
			""
		case .number:
			displayText(for: value!, locale: locale)
		case .text(let text):
			// Text that would be read back as something else keeps its quote.
			self.value(for: text, locale: locale) == .text(text) ? text : "\"" + text
		case .error:
			"@ERR"
		case .na:
			"@NA"
		}
	}
}
