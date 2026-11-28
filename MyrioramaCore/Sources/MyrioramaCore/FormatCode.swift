// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation

/// Why a format code cannot be used.
public enum FormatCodeError: Error, Equatable, Sendable {
	case unclosedQuote
	case trailingBackslash
	case tooManySections
	case empty
}

/// A custom format written in the format language: digit placeholders,
/// separators and literals for numbers, or date and time codes.
public struct FormatCode: Hashable, Sendable {
	public let text: String
	let kind: Kind

	enum Kind: Hashable, Sendable {
		case number([NumberSection])
		case dateTime([DateToken])
	}

	public var isDateTime: Bool {
		if case .dateTime = kind {
			return true
		}
		return false
	}

	public init(_ text: String) throws(FormatCodeError) {
		let sections = try Self.lex(text)
		guard sections.count <= 3 else {
			throw .tooManySections
		}
		guard !text.isEmpty else {
			throw .empty
		}
		self.text = text
		let symbols = sections.flatMap { $0 }
		if symbols.contains(where: { !$0.isLiteral && ($0.character == "0" || $0.character == "9") }) {
			kind = .number(sections.map(NumberSection.init))
		} else if let tokens = DateToken.parse(symbols), tokens.contains(where: \.isCode) {
			kind = .dateTime(tokens)
		} else {
			kind = .number(sections.map(NumberSection.init))
		}
	}

	/// A character of the code: one that may be a code, or one written
	/// literally (quoted or after `\`).
	struct Symbol: Hashable, Sendable {
		var character: Character
		var isLiteral: Bool
	}

	/// Splits the code into sections at unquoted `;`.
	static func lex(_ text: String) throws(FormatCodeError) -> [[Symbol]] {
		var sections: [[Symbol]] = [[]]
		var characters = text.makeIterator()
		while let character = characters.next() {
			switch character {
			case "\"":
				var closed = false
				while let quoted = characters.next() {
					if quoted == "\"" {
						closed = true
						break
					}
					sections[sections.count - 1].append(Symbol(character: quoted, isLiteral: true))
				}
				guard closed else {
					throw .unclosedQuote
				}
			case "\\":
				guard let escaped = characters.next() else {
					throw .trailingBackslash
				}
				sections[sections.count - 1].append(Symbol(character: escaped, isLiteral: true))
			case ";":
				sections.append([])
			default:
				sections[sections.count - 1].append(Symbol(character: character, isLiteral: false))
			}
		}
		return sections
	}

	/// The value shown in this format; `nil` when it cannot be shown (a
	/// date out of range).
	public func text(for value: Double, symbols: NumberSymbols) -> String? {
		switch kind {
		case .number(let sections):
			NumberSection.format(value, sections: sections, symbols: symbols)
		case .dateTime(let tokens):
			DateToken.format(value, tokens: tokens)
		}
	}
}

/// Separators of the region used to show numbers.
public struct NumberSymbols: Hashable, Sendable {
	public var decimal: String
	public var grouping: String
	public var currency: String
	/// Whether the currency symbol follows the number, and the text between.
	public var currencyFollows: Bool
	public var currencySpacing: String

	public init(decimal: String = ".", grouping: String = ",", currency: String = "$", currencyFollows: Bool = false, currencySpacing: String = "") {
		self.decimal = decimal
		self.grouping = grouping
		self.currency = currency
		self.currencyFollows = currencyFollows
		self.currencySpacing = currencySpacing
	}

	public init(locale: Locale) {
		decimal = locale.decimalSeparator ?? "."
		grouping = locale.groupingSeparator ?? ","
		currency = locale.currencySymbol ?? "$"
		// Where the region puts the symbol, read from a formatted amount.
		let sample = 1.0.formatted(.currency(code: locale.currency?.identifier ?? "USD").locale(locale))
		if let range = sample.range(of: currency), range.lowerBound != sample.startIndex {
			currencyFollows = true
			let digits = sample[..<range.lowerBound]
			currencySpacing = String(digits.reversed().prefix { !$0.isNumber }.reversed())
		} else {
			currencyFollows = false
			if let range = sample.range(of: currency) {
				currencySpacing = String(sample[range.upperBound...].prefix { !$0.isNumber })
			} else {
				currencySpacing = ""
			}
		}
	}
}

// MARK: - Numbers

/// One section of a number format.
struct NumberSection: Hashable, Sendable {
	enum Part: Hashable, Sendable {
		case literal(String)
		/// Placeholders of one run of integer digits.
		case integer([Character])
		case point
		/// Placeholders of fraction digits.
		case fraction([Character])
		case exponent(uppercase: Bool, alwaysSign: Bool, digits: Int)
	}

	var parts: [Part]
	var grouping: Bool
	var percent: Bool

	init(_ symbols: [FormatCode.Symbol]) {
		var parts: [Part] = []
		var grouping = false
		var percent = false
		var seenPoint = false
		var seenExponent = false
		var index = 0
		func appendLiteral(_ text: String) {
			if case .literal(let previous)? = parts.last {
				parts[parts.count - 1] = .literal(previous + text)
			} else {
				parts.append(.literal(text))
			}
		}
		func isDigit(_ at: Int) -> Bool {
			at < symbols.count && !symbols[at].isLiteral && (symbols[at].character == "0" || symbols[at].character == "9")
		}
		while index < symbols.count {
			let symbol = symbols[index]
			if symbol.isLiteral {
				appendLiteral(String(symbol.character))
				index += 1
				continue
			}
			switch symbol.character {
			case "0", "9":
				if seenExponent {
					appendLiteral(String(symbol.character))
				} else if seenPoint {
					if case .fraction(let placeholders)? = parts.last {
						parts[parts.count - 1] = .fraction(placeholders + [symbol.character])
					} else {
						parts.append(.fraction([symbol.character]))
					}
				} else if case .integer(let placeholders)? = parts.last {
					parts[parts.count - 1] = .integer(placeholders + [symbol.character])
				} else {
					parts.append(.integer([symbol.character]))
				}
				index += 1
			case "." where !seenPoint && !seenExponent:
				seenPoint = true
				parts.append(.point)
				index += 1
			case "," where !seenPoint:
				grouping = true
				index += 1
			case "%":
				percent = true
				appendLiteral("%")
				index += 1
			case "E", "e":
				let next = index + 1
				if !seenExponent, next < symbols.count, !symbols[next].isLiteral,
					symbols[next].character == "+" || symbols[next].character == "-", isDigit(next + 1)
				{
					var end = next + 1
					while isDigit(end) {
						end += 1
					}
					seenExponent = true
					parts.append(.exponent(uppercase: symbol.character == "E", alwaysSign: symbols[next].character == "+", digits: end - next - 1))
					index = end
				} else {
					appendLiteral(String(symbol.character))
					index += 1
				}
			default:
				appendLiteral(String(symbol.character))
				index += 1
			}
		}
		self.parts = parts
		self.grouping = grouping
		self.percent = percent
	}

	static func format(_ value: Double, sections: [NumberSection], symbols: NumberSymbols) -> String {
		switch sections.count {
		case 2:
			return value >= 0 ? sections[0].format(value, symbols: symbols) : sections[1].format(-value, symbols: symbols, writesMinus: false)
		case 3:
			if value > 0 {
				return sections[0].format(value, symbols: symbols)
			}
			if value == 0 {
				return sections[1].format(0, symbols: symbols)
			}
			return sections[2].format(-value, symbols: symbols, writesMinus: false)
		default:
			return sections[0].format(value, symbols: symbols)
		}
	}

	func format(_ value: Double, symbols: NumberSymbols, writesMinus: Bool = true) -> String {
		var magnitude = abs(value)
		if percent {
			magnitude *= 100
		}
		let integerRuns = parts.compactMap { part -> [Character]? in
			if case .integer(let placeholders) = part {
				return placeholders
			}
			return nil
		}
		let fractionPattern = parts.flatMap { part -> [Character] in
			if case .fraction(let placeholders) = part {
				return placeholders
			}
			return []
		}
		var exponent = 0
		var exponentPart: (uppercase: Bool, alwaysSign: Bool, digits: Int)?
		for part in parts {
			if case .exponent(let uppercase, let alwaysSign, let digits) = part {
				exponentPart = (uppercase, alwaysSign, digits)
			}
		}
		var digits: (integer: String, fraction: String)
		if exponentPart != nil {
			let integerCount = max(1, integerRuns.reduce(0) { $0 + $1.count })
			if magnitude > 0 {
				exponent = Int(log10(magnitude).rounded(.down)) - (integerCount - 1)
			}
			digits = Rounding.digits(magnitude / pow(10, Double(exponent)), places: fractionPattern.count)
			if digits.integer.count > integerCount {
				exponent += 1
				digits = Rounding.digits(magnitude / pow(10, Double(exponent)), places: fractionPattern.count)
			}
		} else {
			digits = Rounding.digits(magnitude, places: fractionPattern.count)
		}
		let isZero = digits.integer.allSatisfy { $0 == "0" } && digits.fraction.allSatisfy { $0 == "0" }

		// Fraction digits: trailing zeros on optional places are dropped.
		var fraction = Array(digits.fraction)
		var shown = fraction.count
		while shown > 0, fractionPattern[shown - 1] == "9", fraction[shown - 1] == "0" {
			shown -= 1
		}
		fraction = Array(fraction.prefix(shown))

		// Integer digits, split among the runs from the right; the leftmost
		// run takes the digits left over.
		var remaining = Array(digits.integer.drop { $0 == "0" })
		var runTexts = [String](repeating: "", count: integerRuns.count)
		for runIndex in integerRuns.indices.reversed() {
			var text: [Character] = []
			for placeholder in integerRuns[runIndex].reversed() {
				if let digit = remaining.popLast() {
					text.append(digit)
				} else if placeholder == "0" {
					text.append("0")
				}
			}
			if runIndex == 0 {
				while let digit = remaining.popLast() {
					text.append(digit)
				}
			}
			runTexts[runIndex] = String(text.reversed())
		}
		if grouping, runTexts.count == 1 {
			runTexts[0] = Rounding.grouped(runTexts[0], separator: symbols.grouping)
		}

		var result = ""
		var runIndex = 0
		var fractionIndex = 0
		for part in parts {
			switch part {
			case .literal(let text):
				result += text
			case .integer:
				result += runTexts[runIndex]
				runIndex += 1
			case .point:
				if !fraction.isEmpty {
					result += symbols.decimal
				}
			case .fraction(let placeholders):
				let end = min(fraction.count, fractionIndex + placeholders.count)
				if fractionIndex < end {
					result += String(fraction[fractionIndex..<end])
				}
				fractionIndex += placeholders.count
			case .exponent(let uppercase, let alwaysSign, let count):
				var text = uppercase ? "E" : "e"
				if exponent < 0 {
					text += "-"
				} else if alwaysSign {
					text += "+"
				}
				let number = String(abs(exponent))
				text += String(repeating: "0", count: max(0, count - number.count)) + number
				result += text
			}
		}
		if writesMinus, value < 0, !isZero {
			result = "-" + result
		}
		return result
	}
}

/// Rounding to shown digits with halves away from zero, done in decimal so
/// that 2.675 rounds as written rather than as its binary approximation.
enum Rounding {
	/// Integer and fraction digits of a non-negative value rounded to
	/// `places`; the fraction has exactly `places` digits.
	static func digits(_ value: Double, places: Int) -> (integer: String, fraction: String) {
		if value < 1e30, var decimal = Decimal(string: "\(value)", locale: Locale(identifier: "en_US_POSIX")) {
			var rounded = Decimal()
			NSDecimalRound(&rounded, &decimal, places, .plain)
			let text = NSDecimalNumber(decimal: rounded).stringValue
			let pieces = text.split(separator: ".", omittingEmptySubsequences: false)
			let integer = String(pieces[0])
			let fraction = pieces.count > 1 ? String(pieces[1]) : ""
			return (integer, fraction + String(repeating: "0", count: max(0, places - fraction.count)))
		}
		let text = String(format: "%.\(places)f", value)
		let pieces = text.split(separator: ".", omittingEmptySubsequences: false)
		return (String(pieces[0]), pieces.count > 1 ? String(pieces[1]) : "")
	}

	static func grouped(_ digits: String, separator: String) -> String {
		var result = ""
		for (index, character) in digits.enumerated() {
			if index > 0, (digits.count - index) % 3 == 0 {
				result += separator
			}
			result.append(character)
		}
		return result
	}
}

// MARK: - Dates and times

enum DateToken: Hashable, Sendable {
	enum Spelling: Hashable, Sendable {
		case lower
		case capitalized
		case upper

		init(_ text: String) {
			if text == text.lowercased() {
				self = .lower
			} else if text == text.uppercased() {
				self = .upper
			} else {
				self = .capitalized
			}
		}

		func apply(_ name: String) -> String {
			switch self {
			case .lower: name.lowercased()
			case .capitalized: name
			case .upper: name.uppercased()
			}
		}
	}

	case literal(String)
	case day(padded: Bool)
	case weekdayAbbreviation(Spelling)
	case weekdayName(Spelling)
	case month(padded: Bool)
	case monthAbbreviation(Spelling)
	case monthName(Spelling)
	case minute(padded: Bool)
	case year(fourDigits: Bool)
	case hour(padded: Bool)
	case second(padded: Bool)
	case ampm

	var isCode: Bool {
		if case .literal = self {
			return false
		}
		return true
	}

	var needsDate: Bool {
		switch self {
		case .day, .weekdayAbbreviation, .weekdayName, .month, .monthAbbreviation, .monthName, .year:
			true
		default:
			false
		}
	}

	/// Codes by length, so the longest one matches first.
	private static let codes = ["weekday", "month", "wday", "yyyy", "ampm", "mmo", "mmi", "mon", "mo", "mi", "mm", "dd", "yy", "hh", "ss", "m", "d", "h", "s"]

	static func parse(_ symbols: [FormatCode.Symbol]) -> [DateToken]? {
		var tokens: [DateToken] = []
		var index = 0
		var afterHour = false
		func appendLiteral(_ text: String) {
			if case .literal(let previous)? = tokens.last {
				tokens[tokens.count - 1] = .literal(previous + text)
			} else {
				tokens.append(.literal(text))
			}
		}
		while index < symbols.count {
			if symbols[index].isLiteral {
				appendLiteral(String(symbols[index].character))
				index += 1
				continue
			}
			var matched: (code: String, source: String)?
			for code in codes where index + code.count <= symbols.count {
				let slice = symbols[index..<(index + code.count)]
				guard slice.allSatisfy({ !$0.isLiteral }) else {
					continue
				}
				let source = String(slice.map(\.character))
				if source.lowercased() == code {
					matched = (code, source)
					break
				}
			}
			guard let (code, source) = matched else {
				appendLiteral(String(symbols[index].character))
				index += 1
				continue
			}
			index += code.count
			let token: DateToken
			switch code {
			case "weekday": token = .weekdayName(Spelling(source))
			case "wday": token = .weekdayAbbreviation(Spelling(source))
			case "month": token = .monthName(Spelling(source))
			case "mon": token = .monthAbbreviation(Spelling(source))
			case "mo": token = .month(padded: false)
			case "mmo": token = .month(padded: true)
			case "mi": token = .minute(padded: false)
			case "mmi": token = .minute(padded: true)
			case "m": token = afterHour ? .minute(padded: false) : .month(padded: false)
			case "mm": token = afterHour ? .minute(padded: true) : .month(padded: true)
			case "d": token = .day(padded: false)
			case "dd": token = .day(padded: true)
			case "yy": token = .year(fourDigits: false)
			case "yyyy": token = .year(fourDigits: true)
			case "h": token = .hour(padded: false)
			case "hh": token = .hour(padded: true)
			case "s": token = .second(padded: false)
			case "ss": token = .second(padded: true)
			default: token = .ampm
			}
			if case .hour = token {
				afterHour = true
			} else {
				afterHour = false
			}
			tokens.append(token)
		}
		return tokens
	}

	static func format(_ value: Double, tokens: [DateToken]) -> String? {
		let (day, seconds) = DateSerial.split(value)
		if tokens.contains(where: \.needsDate) {
			guard (1...DateSerial.maximum).contains(day) else {
				return nil
			}
		} else {
			guard value >= 0, value < Double(DateSerial.maximum + 1) else {
				return nil
			}
		}
		let twelveHour = tokens.contains(.ampm)
		let date = DateSerial.date(serial: max(day, 1))
		let hour = seconds / 3600
		func number(_ value: Int, padded: Bool) -> String {
			padded && value < 10 ? "0\(value)" : String(value)
		}
		var result = ""
		for token in tokens {
			switch token {
			case .literal(let text):
				result += text
			case .day(let padded):
				result += number(date.day, padded: padded)
			case .weekdayAbbreviation(let spelling):
				result += spelling.apply(DateSerial.weekdayAbbreviations[DateSerial.weekday(serial: day)])
			case .weekdayName(let spelling):
				result += spelling.apply(DateSerial.weekdayNames[DateSerial.weekday(serial: day)])
			case .month(let padded):
				result += number(date.month, padded: padded)
			case .monthAbbreviation(let spelling):
				result += spelling.apply(DateSerial.monthAbbreviations[date.month - 1])
			case .monthName(let spelling):
				result += spelling.apply(DateSerial.monthNames[date.month - 1])
			case .minute(let padded):
				result += number(seconds / 60 % 60, padded: padded)
			case .year(let fourDigits):
				if !fourDigits, (1900...1999).contains(date.year) {
					result += number(date.year - 1900, padded: true)
				} else {
					result += String(date.year)
				}
			case .hour(let padded):
				let shown = twelveHour ? (hour % 12 == 0 ? 12 : hour % 12) : hour
				result += number(shown, padded: padded)
			case .second(let padded):
				result += number(seconds % 60, padded: padded)
			case .ampm:
				result += hour < 12 ? "AM" : "PM"
			}
		}
		return result
	}
}
