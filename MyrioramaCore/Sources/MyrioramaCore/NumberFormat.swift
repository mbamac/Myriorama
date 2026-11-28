// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation

/// How a cell shows a number. The value itself never changes.
public enum NumberFormat: Hashable, Sendable {
	case general
	case number(NumberOptions)
	/// A code of the format language: the built-in date, time and custom
	/// formats and the model's own.
	case code(String)
	/// A date or time format of the region, shown as the current region
	/// settings say.
	case region(RegionStyle)

	public enum RegionStyle: String, Codable, Sendable, CaseIterable {
		case shortDate
		case mediumDate
		case longDate
		case shortTime
		case mediumTime

		var isTime: Bool {
			self == .shortTime || self == .mediumTime
		}
	}

	/// Built-in date and time formats, in the order of the menu.
	public static let builtInDateTimeCodes = [
		"Mo/d/yy", "Mo/d", "d-Mon-yy", "d-Mon", "Mon-yy", "Month d, yyyy", "Weekday, Month d, yyyy",
		"h:MMi AMPM", "h:MMi:SS AMPM", "HH:MMi", "HH:MMi:SS", "Mo/d/yy h:MMi AMPM",
	]

	/// Built-in custom number formats, in the order of the menu.
	public static let builtInCustomCodes = ["0", "0.00", "0%", "0.00%", "0E+00", "0.00E+00", "0e+00", "0.00e+00", "$,0;($,0)", "$,0.00;($,0.00)"]

	public static func isBuiltIn(code: String) -> Bool {
		builtInDateTimeCodes.contains(code) || builtInCustomCodes.contains(code)
	}

	/// Whether the format shows dates or times, so a General cell entered
	/// with a date keeps it.
	public var isDateTime: Bool {
		switch self {
		case .code(let text):
			(try? FormatCode(text))?.isDateTime ?? false
		case .region:
			true
		default:
			false
		}
	}
}

/// Options of the Number format.
public struct NumberOptions: Hashable, Codable, Sendable {
	public static let placesRange = 0...15

	public var places: Int
	public var currency: Bool
	public var thousands: Bool
	public var parentheses: Bool
	public var scientific: Bool
	public var percent: Bool

	public init(places: Int = 2, currency: Bool = false, thousands: Bool = false, parentheses: Bool = false, scientific: Bool = false, percent: Bool = false) {
		self.places = min(max(places, Self.placesRange.lowerBound), Self.placesRange.upperBound)
		self.currency = currency
		self.thousands = thousands
		self.parentheses = parentheses
		self.scientific = scientific
		self.percent = percent
	}

	private enum CodingKeys: String, CodingKey {
		case places, currency, thousands, parentheses, scientific, percent
	}

	public init(from decoder: any Decoder) throws {
		let container = try decoder.container(keyedBy: CodingKeys.self)
		func flag(_ key: CodingKeys) throws -> Bool {
			try container.decodeIfPresent(Bool.self, forKey: key) ?? false
		}
		self.init(
			places: try container.decodeIfPresent(Int.self, forKey: .places) ?? 2,
			currency: try flag(.currency), thousands: try flag(.thousands), parentheses: try flag(.parentheses),
			scientific: try flag(.scientific), percent: try flag(.percent)
		)
	}

	public func encode(to encoder: any Encoder) throws {
		var container = encoder.container(keyedBy: CodingKeys.self)
		try container.encode(places, forKey: .places)
		for (key, value) in [(CodingKeys.currency, currency), (.thousands, thousands), (.parentheses, parentheses), (.scientific, scientific), (.percent, percent)] where value {
			try container.encode(value, forKey: key)
		}
	}
}

extension NumberFormat: Codable {
	private enum CodingKeys: String, CodingKey {
		case number, code, region
	}

	public init(from decoder: any Decoder) throws {
		if let single = try? decoder.singleValueContainer(), let text = try? single.decode(String.self) {
			guard text == "general" else {
				throw DecodingError.dataCorrupted(.init(codingPath: decoder.codingPath, debugDescription: "Unknown format."))
			}
			self = .general
			return
		}
		let container = try decoder.container(keyedBy: CodingKeys.self)
		if let options = try container.decodeIfPresent(NumberOptions.self, forKey: .number) {
			self = .number(options)
		} else if let code = try container.decodeIfPresent(String.self, forKey: .code) {
			guard (try? FormatCode(code)) != nil else {
				throw DecodingError.dataCorruptedError(forKey: .code, in: container, debugDescription: "Invalid format code.")
			}
			self = .code(code)
		} else if let style = try container.decodeIfPresent(RegionStyle.self, forKey: .region) {
			self = .region(style)
		} else {
			throw DecodingError.dataCorrupted(.init(codingPath: decoder.codingPath, debugDescription: "Unknown format."))
		}
	}

	public func encode(to encoder: any Encoder) throws {
		switch self {
		case .general:
			var container = encoder.singleValueContainer()
			try container.encode("general")
		case .number(let options):
			var container = encoder.container(keyedBy: CodingKeys.self)
			try container.encode(options, forKey: .number)
		case .code(let code):
			var container = encoder.container(keyedBy: CodingKeys.self)
			try container.encode(code, forKey: .code)
		case .region(let style):
			var container = encoder.container(keyedBy: CodingKeys.self)
			try container.encode(style, forKey: .region)
		}
	}
}

/// Text of numbers in a format, for one region.
public struct ValueFormatter: Sendable {
	public static let stars = "***"
	/// Most significant digits the General format shows.
	public static let generalDigits = 15

	public let locale: Locale
	public let symbols: NumberSymbols

	public init(locale: Locale) {
		self.locale = locale
		symbols = NumberSymbols(locale: locale)
	}

	/// The text of a number in `format`. `fits` tells whether a text fits
	/// the cell: General then drops digits and falls back to scientific
	/// notation; any format shows stars when nothing fits.
	public func text(for number: Double, format: NumberFormat, fits: (String) -> Bool = { _ in true }) -> String {
		let text: String?
		switch format {
		case .general:
			return general(number, fits: fits)
		case .number(let options):
			text = self.number(number, options: options)
		case .code(let code):
			guard let formatCode = try? FormatCode(code) else {
				return general(number, fits: fits)
			}
			text = formatCode.text(for: number, symbols: symbols)
		case .region(let style):
			text = region(number, style: style)
		}
		guard let text, fits(text) else {
			return Self.stars
		}
		return text
	}

	/// General: as many significant digits as fit (up to 15), then
	/// scientific notation with as many as fit, then stars.
	public func general(_ number: Double, fits: (String) -> Bool = { _ in true }) -> String {
		guard number.isFinite else {
			return Self.stars
		}
		let magnitude = abs(number)
		let integerDigits = magnitude < 1 ? 1 : Int(log10(magnitude).rounded(.down)) + 1
		// Plain notation for numbers whose digits show within 15 places.
		let plainAllowed = magnitude == 0 || (integerDigits <= Self.generalDigits && magnitude >= 1e-9)
		if plainAllowed {
			for digits in stride(from: Self.generalDigits, through: max(1, integerDigits), by: -1) {
				let text = plain(number, significantDigits: digits)
				if fits(text) {
					return text
				}
			}
		}
		for digits in stride(from: Self.generalDigits, through: 1, by: -1) {
			let text = scientific(number, significantDigits: digits)
			if fits(text) {
				return text
			}
		}
		return Self.stars
	}

	private func plain(_ number: Double, significantDigits: Int) -> String {
		let magnitude = abs(number)
		let leading = magnitude == 0 ? 0 : Int(log10(magnitude).rounded(.down))
		let places = max(0, significantDigits - 1 - leading)
		var (integer, fraction) = Rounding.digits(magnitude, places: min(places, 20))
		while fraction.last == "0" {
			fraction.removeLast()
		}
		if integer.isEmpty {
			integer = "0"
		}
		let isZero = integer.allSatisfy { $0 == "0" } && fraction.isEmpty
		let text = fraction.isEmpty ? integer : integer + symbols.decimal + fraction
		return number < 0 && !isZero ? "-" + text : text
	}

	private func scientific(_ number: Double, significantDigits: Int) -> String {
		let magnitude = abs(number)
		var exponent = magnitude == 0 ? 0 : Int(log10(magnitude).rounded(.down))
		var (integer, fraction) = Rounding.digits(magnitude / pow(10, Double(exponent)), places: significantDigits - 1)
		if integer.count > 1 {
			exponent += 1
			(integer, fraction) = Rounding.digits(magnitude / pow(10, Double(exponent)), places: significantDigits - 1)
		}
		while fraction.last == "0" {
			fraction.removeLast()
		}
		var text = fraction.isEmpty ? integer : integer + symbols.decimal + fraction
		let exponentDigits = String(abs(exponent))
		let sign = exponent < 0 ? "-" : "+"
		let padding = exponentDigits.count < 2 ? "0" : ""
		text += "E" + sign + padding + exponentDigits
		return number < 0 ? "-" + text : text
	}

	func number(_ number: Double, options: NumberOptions) -> String {
		var code: String
		let places = options.places > 0 ? "." + String(repeating: "0", count: options.places) : ""
		if options.scientific {
			code = "0" + places + "E+00"
		} else {
			code = (options.thousands ? ",0" : "0") + places
			if options.percent {
				code += "%"
			}
		}
		guard let formatCode = try? FormatCode(code), case .number(let sections) = formatCode.kind else {
			return Self.stars
		}
		var text = sections[0].format(abs(number), symbols: symbols, writesMinus: false)
		if options.currency, !options.scientific, !options.percent {
			text = symbols.currencyFollows ? text + symbols.currencySpacing + symbols.currency : symbols.currency + symbols.currencySpacing + text
		}
		let rounded = Rounding.digits(abs(number) * (options.percent ? 100 : 1), places: options.places)
		let isZero = options.scientific ? number == 0 : (rounded.integer + rounded.fraction).allSatisfy { $0 == "0" }
		if number < 0, !isZero {
			text = options.parentheses ? "(" + text + ")" : "-" + text
		}
		return text
	}

	private static let utc = TimeZone(identifier: "UTC")!

	func region(_ number: Double, style: NumberFormat.RegionStyle) -> String? {
		let (day, seconds) = DateSerial.split(number)
		if style.isTime {
			guard number >= 0, number < Double(DateSerial.maximum + 1) else {
				return nil
			}
		} else {
			guard (1...DateSerial.maximum).contains(day) else {
				return nil
			}
		}
		let civil = DateSerial.date(serial: max(day, 1))
		// February 29, 1900 does not exist in the system calendar.
		let dayNumber = DateSerial.days(year: civil.year, month: civil.month, day: min(civil.day, civil.month == 2 && civil.year == 1900 ? 28 : civil.day))
		let date = Date(timeIntervalSince1970: TimeInterval(dayNumber) * 86400 + TimeInterval(seconds))
		return date.formatted(Self.regionStyle(style, locale: locale))
	}

	static func regionStyle(_ style: NumberFormat.RegionStyle, locale: Locale) -> Date.FormatStyle {
		let (date, time): (Date.FormatStyle.DateStyle, Date.FormatStyle.TimeStyle) = switch style {
		case .shortDate: (.numeric, .omitted)
		case .mediumDate: (.abbreviated, .omitted)
		case .longDate: (.long, .omitted)
		case .shortTime: (.omitted, .shortened)
		case .mediumTime: (.omitted, .standard)
		}
		return Date.FormatStyle(date: date, time: time, locale: locale, calendar: Calendar(identifier: .gregorian), timeZone: utc)
	}
}
