// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation

/// Series of item names: when the name of an item continues a known
/// series, items added after (before) it get the next (previous) terms.
/// The English names of months, weekdays and quarters belong to the
/// document vocabulary and do not follow the interface language.
public enum Series {
	private static let months = ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"]
	private static let weekdays = ["Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday", "Sunday"]

	/// The term `step` places after `name` (a negative step goes back), or
	/// `nil` when `name` is not in a series or the series has no such term.
	/// Recognition order: quarter with year, quarter, month, weekday, year,
	/// integer, letter, text ending in a number.
	public static func term(after name: String, step: Int) -> String? {
		quarterWithYear(name, step)
			?? quarter(name, step)
			?? named(name, step, names: months)
			?? named(name, step, names: weekdays)
			?? integer(name, step)
			?? letters(name, step)
			?? textWithNumber(name, step)
	}

	// MARK: Kinds

	/// `Q1 1993`, `q4 '93`: the quarter wraps into the next year.
	private static func quarterWithYear(_ name: String, _ step: Int) -> String? {
		guard let match = name.wholeMatch(of: /([Qq])([1-4])(\s+)('?)([0-9]{2}|[0-9]{4})/) else {
			return nil
		}
		let (_, letter, quarter, space, apostrophe, year) = match.output
		let width = year.count
		let modulus = width == 2 ? 100 : 10_000
		let index = (Int(year)! * 4 + Int(quarter)! - 1) + step
		guard index >= 0 else {
			return nil
		}
		let newYear = (index / 4) % modulus
		return "\(letter)\(index % 4 + 1)\(space)\(apostrophe)\(padded(newYear, width: width))"
	}

	/// `Quarter 1` … `Quarter 4`, wrapping around.
	private static func quarter(_ name: String, _ step: Int) -> String? {
		guard let match = name.wholeMatch(of: /(?i)(quarter)(\s+)([1-4])/) else {
			return nil
		}
		let (_, word, space, number) = match.output
		return "\(word)\(space)\(wrapped(Int(number)! - 1, step, count: 4) + 1)"
	}

	/// Full or three-letter names, wrapping around, in the case of the
	/// pattern.
	private static func named(_ name: String, _ step: Int, names: [String]) -> String? {
		for abbreviated in [false, true] {
			let forms = abbreviated ? names.map { String($0.prefix(3)) } : names
			if let index = forms.firstIndex(where: { $0.compare(name, options: .caseInsensitive) == .orderedSame }) {
				return LetterCase(of: name).apply(to: forms[wrapped(index, step, count: forms.count)])
			}
		}
		return nil
	}

	/// Whole numbers from 1, years included; the number of digits is kept,
	/// so `007` is followed by `008`.
	private static func integer(_ name: String, _ step: Int) -> String? {
		guard name.wholeMatch(of: /[0-9]{1,18}/) != nil, let value = Int(name) else {
			return nil
		}
		let next = value + step
		guard next >= 1 else {
			return nil
		}
		return padded(next, width: name.count)
	}

	/// `A`, `B`… `Z`, `AA`, `AB`…: one letter, or two letters of one case.
	private static func letters(_ name: String, _ step: Int) -> String? {
		guard name.wholeMatch(of: /[A-Z]{1,2}|[a-z]{1,2}/) != nil else {
			return nil
		}
		let lower = name.first!.isLowercase
		// Bijective base 26: A = 1, Z = 26, AA = 27.
		let value = name.uppercased().unicodeScalars.reduce(0) { $0 * 26 + Int($1.value) - 64 }
		let next = value + step
		guard next >= 1 else {
			return nil
		}
		let letters = Names.letter(at: next - 1)
		return lower ? letters.lowercased() : letters
	}

	/// Text with a number: the last number in the text counts, keeping its
	/// leading zeros (`X003`, `X004`; `10-a`, `11-a`).
	private static func textWithNumber(_ name: String, _ step: Int) -> String? {
		// Digits alone are an integer, whose series has no term below 1.
		guard name.contains(where: { !("0"..."9").contains($0) }), let match = name.firstMatch(of: /([0-9]+)([^0-9]*)$/), let value = Int(match.output.1) else {
			return nil
		}
		let next = value + step
		guard next >= 0 else {
			return nil
		}
		return String(name[..<match.range.lowerBound]) + padded(next, width: match.output.1.count) + match.output.2
	}

	// MARK: Helpers

	private static func wrapped(_ index: Int, _ step: Int, count: Int) -> Int {
		((index + step) % count + count) % count
	}

	private static func padded(_ value: Int, width: Int) -> String {
		let digits = String(value)
		return String(repeating: "0", count: max(0, width - digits.count)) + digits
	}

	private enum LetterCase {
		case upper
		case lower
		case capitalized

		init(of text: String) {
			if text == text.uppercased() {
				self = .upper
			} else if text == text.lowercased() {
				self = .lower
			} else {
				self = .capitalized
			}
		}

		func apply(to text: String) -> String {
			switch self {
			case .upper:
				text.uppercased()
			case .lower:
				text.lowercased()
			case .capitalized:
				text
			}
		}
	}
}
