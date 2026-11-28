// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation

/// What a typed entry means: its value and the format it suggests for a
/// cell in the General format.
public struct RecognizedEntry: Equatable, Sendable {
	public var value: CellValue?
	public var format: NumberFormat?

	public init(value: CellValue?, format: NumberFormat? = nil) {
		self.value = value
		self.format = format
	}
}

/// Recognizes numbers in the region's notation (with currency, grouping,
/// parentheses, percent and exponents), dates and times.
public struct EntryRecognizer: Sendable {
	public let locale: Locale
	/// Year of dates typed without one.
	public let currentYear: Int
	let symbols: NumberSymbols
	let dayFirst: Bool
	let monthNames: [[String]]

	public init(locale: Locale, currentYear: Int = Calendar(identifier: .gregorian).component(.year, from: Date())) {
		self.locale = locale
		self.currentYear = currentYear
		symbols = NumberSymbols(locale: locale)
		let pattern = DateFormatter.dateFormat(fromTemplate: "dMy", options: 0, locale: locale) ?? "M/d/y"
		if let day = pattern.firstIndex(of: "d"), let month = pattern.firstIndex(of: "M") {
			dayFirst = day < month
		} else {
			dayFirst = false
		}
		var calendar = Calendar(identifier: .gregorian)
		calendar.locale = locale
		// Names accepted for each month: English and the region's.
		let lists: [[String]] = [
			DateSerial.monthAbbreviations, DateSerial.monthNames, calendar.shortMonthSymbols, calendar.monthSymbols,
			calendar.shortStandaloneMonthSymbols, calendar.standaloneMonthSymbols,
		]
		let dots = CharacterSet(charactersIn: ".")
		monthNames = (0..<12).map { index -> [String] in
			lists.map { list -> String in list[index].lowercased().trimmingCharacters(in: dots) }
		}
	}

	public func recognize(_ entry: String) -> RecognizedEntry {
		if entry.isEmpty {
			return RecognizedEntry(value: nil)
		}
		if entry.hasPrefix("\"") {
			return RecognizedEntry(value: .text(String(entry.dropFirst())))
		}
		switch entry.uppercased() {
		case "@NA":
			return RecognizedEntry(value: .na)
		case "@ERR":
			return RecognizedEntry(value: .error)
		default:
			break
		}
		let text = entry.trimmingCharacters(in: .whitespaces)
		if let (number, format) = number(text) {
			return RecognizedEntry(value: number.isFinite ? .number(number) : .error, format: format)
		}
		if let (number, code) = dateTime(text) {
			return RecognizedEntry(value: .number(number), format: .code(code))
		}
		if let (number, style) = regionDate(text) {
			return RecognizedEntry(value: .number(Double(number)), format: .region(style))
		}
		return RecognizedEntry(value: .text(entry))
	}

	// MARK: Numbers

	/// A number with the features that make its format; the format is
	/// `nil` for a plain number.
	func number(_ entry: String) -> (Double, NumberFormat?)? {
		var text = Substring(entry)
		var negative = false
		var parentheses = false
		if text.hasPrefix("("), text.hasSuffix(")") {
			parentheses = true
			negative = true
			text = text.dropFirst().dropLast()
		}
		var currency = false
		var percent = false
		var signTaken = false
		func takeSign() {
			guard !signTaken else {
				return
			}
			signTaken = text.hasPrefix("-") || text.hasPrefix("+")
			if text.hasPrefix("-") {
				negative.toggle()
				text = text.dropFirst()
			} else if text.hasPrefix("+") {
				text = text.dropFirst()
			}
		}
		func takeCurrency() {
			for symbol in Set(["$", symbols.currency]) {
				if text.hasPrefix(symbol) {
					currency = true
					text = text.dropFirst(symbol.count).drop { $0.isWhitespace }
					return
				}
				if text.hasSuffix(symbol) {
					currency = true
					text = Substring(text.dropLast(symbol.count).reversed().drop { $0.isWhitespace }.reversed())
					return
				}
			}
		}
		if !parentheses {
			takeSign()
		}
		takeCurrency()
		if !parentheses {
			takeSign()
		}
		if text.hasSuffix("%") {
			percent = true
			text = text.dropLast()
		}
		guard let body = numberBody(String(text)) else {
			return nil
		}
		if parentheses, body.value < 0 {
			return nil
		}
		var value = body.value
		if percent {
			value /= 100
		}
		if negative {
			value = -value
		}
		guard currency || percent || parentheses || body.grouped || body.exponent else {
			return (value, nil)
		}
		let options = NumberOptions(places: body.places, currency: currency && !body.exponent && !percent, thousands: body.grouped && !body.exponent, parentheses: parentheses, scientific: body.exponent, percent: percent && !body.exponent)
		return (value, .number(options))
	}

	/// Digits with optional grouping, decimal separator and exponent.
	func numberBody(_ text: String) -> (value: Double, places: Int, grouped: Bool, exponent: Bool)? {
		var mantissa = Substring(text)
		var exponentText: Substring?
		if let index = text.firstIndex(where: { $0 == "e" || $0 == "E" }) {
			mantissa = text[..<index]
			exponentText = text[text.index(after: index)...]
			guard let exponentText, exponentText.wholeMatch(of: #/[+-]?\d+/#) != nil else {
				return nil
			}
		}
		var decimal = symbols.decimal
		if decimal != ".", !mantissa.contains(decimal), mantissa.contains("."), !isGroupingSeparator(".") {
			decimal = "."
		}
		let pieces = mantissa.components(separatedBy: decimal)
		guard pieces.count <= 2 else {
			return nil
		}
		let integerText = pieces[0]
		let fractionText = pieces.count == 2 ? pieces[1] : ""
		guard fractionText.allSatisfy(\.isASCIIDigit), !(integerText.isEmpty && fractionText.isEmpty) else {
			return nil
		}
		var grouped = false
		var digits = integerText
		if !integerText.allSatisfy(\.isASCIIDigit) {
			// Grouped digits: a first group of 1 to 3, then groups of 3.
			let groups = integerText.split(omittingEmptySubsequences: false) { isGroupingSeparator(String($0)) }
			guard groups.count > 1, (1...3).contains(groups[0].count), groups.dropFirst().allSatisfy({ $0.count == 3 }),
				groups.allSatisfy({ $0.allSatisfy(\.isASCIIDigit) })
			else {
				return nil
			}
			grouped = true
			digits = groups.joined()
		}
		guard let value = Double((digits.isEmpty ? "0" : digits) + "." + (fractionText.isEmpty ? "0" : fractionText) + (exponentText.map { "e" + $0 } ?? "")) else {
			return nil
		}
		return (value, fractionText.count, grouped, exponentText != nil)
	}

	private func isGroupingSeparator(_ text: String) -> Bool {
		if text == symbols.grouping {
			return true
		}
		// A region grouping with a space also takes the other spaces.
		let spaces: Set<String> = ["\u{00A0}", "\u{202F}", " "]
		return spaces.contains(symbols.grouping) && spaces.contains(text)
	}

	// MARK: Dates and times

	/// A date, a time, or a date followed by a time, with its format code.
	func dateTime(_ text: String) -> (Double, String)? {
		if let (seconds, code) = time(text) {
			return (Double(seconds) / 86400, code)
		}
		if let (serial, code) = date(text) {
			return (Double(serial), code)
		}
		// A date and a time separated by a space.
		var index = text.endIndex
		while let space = text[..<index].lastIndex(of: " ") {
			let datePart = text[..<space].trimmingCharacters(in: .whitespaces)
			let timePart = text[text.index(after: space)...].trimmingCharacters(in: .whitespaces)
			if let (serial, dateCode) = date(datePart), let (seconds, timeCode) = time(timePart) {
				return (Double(serial) + Double(seconds) / 86400, dateCode + " " + timeCode)
			}
			index = space
		}
		return nil
	}

	func time(_ text: String) -> (Int, String)? {
		guard let match = text.wholeMatch(of: #/(\d{1,2}):(\d{2})(?::(\d{2}))?(?:\s*([AaPp][Mm]))?/#),
			var hour = Int(match.1), let minute = Int(match.2)
		else {
			return nil
		}
		let second = match.3.flatMap { Int($0) }
		guard minute < 60, (second ?? 0) < 60 else {
			return nil
		}
		var code: String
		if let marker = match.4 {
			guard (1...12).contains(hour) else {
				return nil
			}
			let afternoon = marker.uppercased() == "PM"
			hour = hour % 12 + (afternoon ? 12 : 0)
			code = second == nil ? "h:MMi AMPM" : "h:MMi:SS AMPM"
		} else {
			guard hour < 24 else {
				return nil
			}
			code = second == nil ? "HH:MMi" : "HH:MMi:SS"
		}
		return (hour * 3600 + minute * 60 + (second ?? 0), code)
	}

	func date(_ text: String) -> (Int, String)? {
		numericDate(text) ?? namedDate(text)
	}

	/// `9/25`, `9/25/93`, `9/25/1993` in the region's order of day and
	/// month, with `/`, `-` or `.`.
	func numericDate(_ text: String) -> (Int, String)? {
		for separator in ["/", "-", "."] {
			let pieces = text.components(separatedBy: separator)
			guard (2...3).contains(pieces.count), pieces.allSatisfy({ !$0.isEmpty && $0.allSatisfy(\.isASCIIDigit) }),
				pieces[0].count <= 2, pieces[1].count <= 2
			else {
				continue
			}
			let (dayText, monthText) = dayFirst ? (pieces[0], pieces[1]) : (pieces[1], pieces[0])
			guard let day = Int(dayText), let month = Int(monthText) else {
				continue
			}
			var year = currentYear
			var yearCode = ""
			if pieces.count == 3 {
				guard let resolved = self.year(pieces[2]) else {
					continue
				}
				year = resolved.year
				yearCode = separator + resolved.code
			}
			guard let serial = DateSerial.serial(year: year, month: month, day: day), (1...DateSerial.maximum).contains(serial) else {
				return nil
			}
			let dayCode = dayText.count == 2 && dayText.hasPrefix("0") ? "dd" : "d"
			let monthCode = monthText.count == 2 && monthText.hasPrefix("0") ? "MMo" : "Mo"
			let code = (dayFirst ? dayCode + separator + monthCode : monthCode + separator + dayCode) + yearCode
			return (serial, code)
		}
		return nil
	}

	/// `25-Sep-93`, `25-Sep-1993`, `Sep-93`, `Sep-1993`.
	func namedDate(_ text: String) -> (Int, String)? {
		let pieces = text.split { $0 == "-" || $0 == " " }.map(String.init)
		switch pieces.count {
		case 3:
			guard let day = Int(pieces[0]), pieces[0].allSatisfy(\.isASCIIDigit), let month = month(named: pieces[1]), let year = year(pieces[2]),
				let serial = DateSerial.serial(year: year.year, month: month, day: day), (1...DateSerial.maximum).contains(serial)
			else {
				return nil
			}
			return (serial, "d-Mon-" + year.code)
		case 2:
			guard let month = month(named: pieces[0]), let year = year(pieces[1]),
				let serial = DateSerial.serial(year: year.year, month: month, day: 1), (1...DateSerial.maximum).contains(serial)
			else {
				return nil
			}
			return (serial, "Mon-" + year.code)
		default:
			return nil
		}
	}

	private func month(named name: String) -> Int? {
		let key = name.lowercased().trimmingCharacters(in: CharacterSet(charactersIn: "."))
		guard key.count >= 3 else {
			return nil
		}
		return monthNames.firstIndex { $0.contains(key) }.map { $0 + 1 }
	}

	/// Two digits: 00–49 → 2000–2049, 50–99 → 1950–1999; four digits as
	/// written.
	private func year(_ text: String) -> (year: Int, code: String)? {
		guard text.allSatisfy(\.isASCIIDigit), let number = Int(text) else {
			return nil
		}
		switch text.count {
		case 2:
			return (number < 50 ? 2000 + number : 1900 + number, "yy")
		case 4:
			return (number, "yyyy")
		default:
			return nil
		}
	}

	/// An entry in the region's short or medium date format.
	func regionDate(_ text: String) -> (Int, NumberFormat.RegionStyle)? {
		for style in [NumberFormat.RegionStyle.shortDate, .mediumDate] {
			let format = ValueFormatter.regionStyle(style, locale: locale)
			// Only an entry written exactly as the region writes the date: a
			// lenient parse would roll 4/31 over to May.
			guard let date = try? Date(text, strategy: format.parseStrategy),
				date.formatted(format).compare(text, options: .caseInsensitive) == .orderedSame
			else {
				continue
			}
			var calendar = Calendar(identifier: .gregorian)
			calendar.timeZone = TimeZone(identifier: "UTC")!
			let parts = calendar.dateComponents([.year, .month, .day], from: date)
			if let year = parts.year, let month = parts.month, let day = parts.day,
				let serial = DateSerial.serial(year: year, month: month, day: day), (1...DateSerial.maximum).contains(serial)
			{
				return (serial, style)
			}
		}
		return nil
	}
}

/// A constant expression typed in edit mode after `+` or `=`: numbers in
/// the formula notation (period decimal), `+ - * / ^` and parentheses. Its
/// value is entered as a number (`+1/3`); anything else is not constant.
public enum ConstantExpression {
	public static func value(of entry: String) -> Double? {
		guard let first = entry.first, first == "+" || first == "=" else {
			return nil
		}
		var parser = Parser(characters: Array(entry.dropFirst().filter { !$0.isWhitespace }))
		guard let value = parser.sum(), parser.index == parser.characters.count, value.isFinite else {
			return nil
		}
		return value
	}

	private struct Parser {
		let characters: [Character]
		var index = 0

		private var current: Character? {
			index < characters.count ? characters[index] : nil
		}

		mutating func sum() -> Double? {
			guard var value = product() else {
				return nil
			}
			while let symbol = current, symbol == "+" || symbol == "-" {
				index += 1
				guard let right = product() else {
					return nil
				}
				value = symbol == "+" ? value + right : value - right
			}
			return value
		}

		mutating func product() -> Double? {
			guard var value = power() else {
				return nil
			}
			while let symbol = current, symbol == "*" || symbol == "/" {
				index += 1
				guard let right = power() else {
					return nil
				}
				value = symbol == "*" ? value * right : value / right
			}
			return value
		}

		/// `^` binds tighter than a leading minus, so `-2^2` is −4.
		mutating func power() -> Double? {
			if current == "-" || current == "+" {
				let negative = current == "-"
				index += 1
				return power().map { negative ? -$0 : $0 }
			}
			guard let base = atom() else {
				return nil
			}
			if current == "^" {
				index += 1
				guard let exponent = power() else {
					return nil
				}
				return pow(base, exponent)
			}
			return base
		}

		mutating func atom() -> Double? {
			if current == "(" {
				index += 1
				guard let value = sum(), current == ")" else {
					return nil
				}
				index += 1
				return value
			}
			let start = index
			while let character = current, character.isASCIIDigit || character == "." {
				index += 1
			}
			return index > start ? Double(String(characters[start..<index])) : nil
		}
	}
}

extension Character {
	var isASCIIDigit: Bool {
		isASCII && isNumber
	}
}
