// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation
import Testing
@testable import MyrioramaCore

/// Custom format codes, each example of the format language in its own case.
struct FormatCodeTests {
	private let english = NumberSymbols()

	private func text(_ code: String, _ value: Double) throws -> String? {
		try FormatCode(code).text(for: value, symbols: english)
	}

	@Test(arguments: [
		("9,999", 5555.42, "5,555"),
		("9,999.99", 5555.42, "5,555.42"),
		("9,999.99", 5555, "5,555"),
		("9,900.09", 3.456, "03.46"),
		("990.0%", 3.8, "380.0%"),
		("990.0%", 0.061, "6.1%"),
		("0.0E+00", 55555, "5.6E+04"),
		("0.0e+0", 0.000004, "4.0e-6"),
		("0.0E-00", 0.000004, "4.0E-06"),
		("0.0e-0", 55555, "5.6e4"),
		("9,900.09;0.0", 3379.25, "3,379.25"),
		("9,900.09;0.0", -12, "12.0"),
		("990.00;zero;(990.0)", 0.457, "0.46"),
		("990.00;zero;(990.0)", 0, "zero"),
		("990.00;zero;(990.0)", -2933, "(2933.0)"),
		("$999.00; ;($999.00)", 12, "$12.00"),
		("$999.00; ;($999.00)", 0, " "),
		("$999.00; ;($999.00)", -12, "($12.00)"),
		("\"TRUE\";\"FALSE\";\"TRUE\"", 1, "TRUE"),
		("\"TRUE\";\"FALSE\";\"TRUE\"", 0, "FALSE"),
		("£9,999.00", 5555, "£5,555.00"),
		("DM9,999.99", 5555, "DM5,555"),
		("999.00 F", 5555, "5555.00 F"),
		("\"The answer is \"99", 12, "The answer is 12"),
		("99\" pounds\"", 2110, "2110 pounds"),
		("99\" pounds, \"99\" ounces\"", 2110, "21 pounds, 10 ounces"),
		("99\" centimeters\"", 4, "4 centimeters"),
		("$9,999", 5555, "$5,555"),
		("Drs9,999", 5555, "Drs5,555"),
	])
	func numberFormats(_ code: String, _ value: Double, _ expected: String) throws {
		#expect(try text(code, value) == expected)
	}

	@Test(arguments: [
		("Weekday", 33911, "Tuesday"),
		("Month d, yyyy", 33911, "November 3, 1992"),
		("hh.MMi.SS ampm", 0.677512, "04.15.37 PM"),
		("h:MMi AMPM", 0.677512, "4:15 PM"),
		("Wday, MON dd, yyyy, h:Mi", 33911.677512, "Tue, NOV 03, 1992, 16:15"),
		("H:MMi AMPM\" Eastern Standard Time\"", 1, "12:00 AM Eastern Standard Time"),
		("\"Lunch is at \"h:mmi", 0.5, "Lunch is at 12:00"),
		("d.mon.yy Weekday", 33911, "3.nov.92 Tuesday"),
		("WEEKDAY, H:Mi:S", 33911.677512, "TUESDAY, 16:15:37"),
		("T\\he \\mont\\h i\\s Month", 33911, "The month is November"),
	])
	func dateTimeFormats(_ code: String, _ value: Double, _ expected: String) throws {
		#expect(try text(code, value) == expected)
	}

	/// The number rows again in the Polish region: `.` and `,` of a number
	/// format stand for the region's separators.
	@Test(arguments: [
		("9,999", 5555.42, "5,555"),
		("9,999.99", 5555.42, "5,555.42"),
		("9,900.09", 3.456, "03.46"),
		("990.0%", 3.8, "380.0%"),
		("0.0E+00", 55555, "5.6E+04"),
		("0.0e+0", 0.000004, "4.0e-6"),
		("9,900.09;0.0", 3379.25, "3,379.25"),
		("990.00;zero;(990.0)", -2933, "(2933.0)"),
		("$999.00; ;($999.00)", -12, "($12.00)"),
		("£9,999.00", 5555, "£5,555.00"),
		("999.00 F", 5555, "5555.00 F"),
		("0.0E-00", 0.000004, "4.0E-06"),
		("0.0e-0", 55555, "5.6e4"),
		("9,900.09;0.0", -12, "12.0"),
		("990.00;zero;(990.0)", 0.457, "0.46"),
		("$999.00; ;($999.00)", 12, "$12.00"),
		("DM9,999.99", 5555, "DM5,555"),
		("$9,999", 5555, "$5,555"),
		("Drs9,999", 5555, "Drs5,555"),
		("9,999.99", 5555, "5,555"),
		("990.0%", 0.061, "6.1%"),
		("0.0E+00", 55555, "5.6E+04"),
	])
	func numberFormatsInPolishRegion(_ code: String, _ value: Double, _ expected: String) throws {
		let locale = Locale(identifier: "pl_PL")
		let symbols = NumberSymbols(locale: locale)
		let decimal = try #require(locale.decimalSeparator)
		let grouping = try #require(locale.groupingSeparator)
		let regional = String(expected.map { $0 == "." ? "\u{1}" : $0 == "," ? "\u{2}" : $0 })
			.replacingOccurrences(of: "\u{1}", with: decimal).replacingOccurrences(of: "\u{2}", with: grouping)
		#expect(try FormatCode(code).text(for: value, symbols: symbols) == regional)
	}

	/// Rows of literals only read the same in every region.
	@Test(arguments: [
		("990.00;zero;(990.0)", 0.0, "zero"),
		("$999.00; ;($999.00)", 0.0, " "),
		("\"TRUE\";\"FALSE\";\"TRUE\"", 1.0, "TRUE"),
		("\"TRUE\";\"FALSE\";\"TRUE\"", 0.0, "FALSE"),
		("\"The answer is \"99", 12.0, "The answer is 12"),
		("99\" pounds\"", 2110.0, "2110 pounds"),
		("99\" pounds, \"99\" ounces\"", 2110.0, "21 pounds, 10 ounces"),
		("99\" centimeters\"", 4.0, "4 centimeters"),
	])
	func literalFormatsInPolishRegion(_ code: String, _ value: Double, _ expected: String) throws {
		#expect(try FormatCode(code).text(for: value, symbols: NumberSymbols(locale: Locale(identifier: "pl_PL"))) == expected)
	}

	@Test func datesReadTheSameInPolishRegion() throws {
		let symbols = NumberSymbols(locale: Locale(identifier: "pl_PL"))
		#expect(try FormatCode("Month d, yyyy").text(for: 33911, symbols: symbols) == "November 3, 1992")
		#expect(try FormatCode("hh.MMi.SS ampm").text(for: 0.677512, symbols: symbols) == "04.15.37 PM")
	}

	@Test func roundsHalvesAwayFromZero() throws {
		#expect(try text("0.00", 2.675) == "2.68")
		#expect(try text("0", -2.5) == "-3")
		#expect(try text("0.0", -0.04) == "0.0")
	}

	@Test func minuteFollowsHourMonthOtherwise() throws {
		#expect(try text("h:mm", 33911.677512) == "16:15")
		#expect(try text("mm/dd", 33911) == "11/03")
	}

	@Test func twoDigitYearOnlyInTwentiethCentury() throws {
		#expect(try text("yy", 33911) == "92")
		let serial = try #require(DateSerial.serial(year: 2005, month: 1, day: 2))
		#expect(try text("yy", Double(serial)) == "2005")
	}

	@Test func dateOutOfRangeCannotBeShown() throws {
		#expect(try text("d-Mon-yy", 0) == nil)
		#expect(try text("d-Mon-yy", 73051) == nil)
		#expect(try text("d-Mon-yy", 73050) == "31-Dec-2099")
		#expect(try text("h:Mi", 0.25) == "6:0")
		#expect(try text("h:MMi", 0.25) == "6:00")
	}

	@Test func digitPlaceholderMakesNumberFormat() throws {
		#expect(try !FormatCode("Drs9,999").isDateTime)
		#expect(try FormatCode("d-Mon").isDateTime)
		#expect(try !FormatCode("\"TRUE\"").isDateTime)
	}

	@Test func invalidCodesAreRefused() {
		#expect(throws: FormatCodeError.unclosedQuote) { try FormatCode("\"abc") }
		#expect(throws: FormatCodeError.trailingBackslash) { try FormatCode("0\\") }
		#expect(throws: FormatCodeError.tooManySections) { try FormatCode("0;0;0;0") }
		#expect(throws: FormatCodeError.empty) { try FormatCode("") }
	}

	@Test func dateNumbersFollowThe1900DateSystem() {
		#expect(DateSerial.serial(year: 1900, month: 1, day: 1) == 1)
		#expect(DateSerial.serial(year: 1900, month: 2, day: 29) == 60)
		#expect(DateSerial.serial(year: 1900, month: 3, day: 1) == 61)
		#expect(DateSerial.serial(year: 1992, month: 11, day: 3) == 33911)
		#expect(DateSerial.serial(year: 1993, month: 1, day: 23) == 33992)
		#expect(DateSerial.serial(year: 1991, month: 6, day: 3) == 33392)
		#expect(DateSerial.serial(year: 2099, month: 12, day: 31) == 73050)
		#expect(DateSerial.date(serial: 33911) == DateSerial.CivilDate(year: 1992, month: 11, day: 3))
		#expect(DateSerial.weekday(serial: 33911) == 1)
	}
}

/// Built-in formats and the General format.
struct ValueFormatterTests {
	private let english = ValueFormatter(locale: Locale(identifier: "en_US"))
	private let polish = ValueFormatter(locale: Locale(identifier: "pl_PL"))

	@Test func value158InCurrencyScientificAndPercent() {
		#expect(english.text(for: 158, format: .number(NumberOptions(places: 2, currency: true))) == "$158.00")
		#expect(english.text(for: 158, format: .number(NumberOptions(places: 2, scientific: true))) == "1.58E+02")
		#expect(english.text(for: 158, format: .number(NumberOptions(places: 0, percent: true))) == "15800%")
	}

	@Test func formatChangesDisplayNotValue() {
		#expect(english.text(for: 1.46, format: .number(NumberOptions(places: 1))) == "1.5")
	}

	@Test func numberOptionsCombine() {
		#expect(english.text(for: -2154902, format: .number(NumberOptions(places: 0, thousands: true, parentheses: true))) == "(2,154,902)")
		#expect(english.text(for: -5, format: .number(NumberOptions(places: 2, currency: true))) == "-$5.00")
		#expect(english.text(for: 0.875, format: .number(NumberOptions(places: 15))) == "0.875000000000000")
	}

	@Test func generalShowsDigitsThatFit() {
		#expect(english.general(1.0 / 3) == "0.333333333333333")
		#expect(english.general(1.0 / 3) { $0.count <= 6 } == "0.3333")
		#expect(english.general(123456789) { $0.count <= 9 } == "123456789")
	}

	@Test func generalFallsBackToScientificThenStars() {
		#expect(english.general(123456789) { $0.count <= 7 } == "1.2E+08")
		#expect(english.general(123456789) { $0.count <= 3 } == "***")
		#expect(english.general(1e20) == "1E+20")
	}

	@Test func fixedFormatThatDoesNotFitShowsStars() {
		#expect(english.text(for: 5555, format: .code("9,999.00"), fits: { $0.count <= 4 }) == "***")
		#expect(english.text(for: 0, format: .code("d-Mon-yy")) == "***")
	}

	@Test(arguments: NumberFormat.builtInCustomCodes + NumberFormat.builtInDateTimeCodes)
	func builtInCodesAreValid(_ code: String) throws {
		_ = try FormatCode(code)
	}

	@Test func builtInCustomFormatsRender() {
		#expect(english.text(for: -1234.5, format: .code("$,0.00;($,0.00)")) == "($1,234.50)")
		#expect(english.text(for: 0.25, format: .code("0.00%")) == "25.00%")
	}

	@Test func polishNumbersUseRegionSymbols() throws {
		let locale = Locale(identifier: "pl_PL")
		let decimal = try #require(locale.decimalSeparator)
		let grouping = try #require(locale.groupingSeparator)
		let currency = try #require(locale.currencySymbol)
		#expect(polish.text(for: 5555.42, format: .code("9,999.99")) == "5\(grouping)555\(decimal)42")
		#expect(polish.text(for: 1.46, format: .number(NumberOptions(places: 1))) == "1\(decimal)5")
		let amount = polish.text(for: 252.85, format: .number(NumberOptions(places: 2, currency: true)))
		#expect(amount.contains(currency))
		#expect(amount.contains("252\(decimal)85"))
		#expect(!amount.contains("$"))
		#expect(polish.general(12.5) == "12\(decimal)5")
	}
}

/// Recognition of typed entries and the formats they give.
struct EntryRecognitionTests {
	private let english = EntryRecognizer(locale: Locale(identifier: "en_US"), currentYear: 1993)
	private let polish = EntryRecognizer(locale: Locale(identifier: "pl_PL"), currentYear: 1993)

	@Test(arguments: [
		("$252.85", 252.85, NumberOptions(places: 2, currency: true)),
		("2,154,902", 2154902, NumberOptions(places: 0, thousands: true)),
		("(204)", -204, NumberOptions(places: 0, parentheses: true)),
		("87%", 0.87, NumberOptions(places: 0, percent: true)),
		("150%", 1.5, NumberOptions(places: 0, percent: true)),
		("1.75E-01", 0.175, NumberOptions(places: 2, scientific: true)),
		("12.5%", 0.125, NumberOptions(places: 1, percent: true)),
		("$1,234.50", 1234.5, NumberOptions(places: 2, currency: true, thousands: true)),
		("($5.00)", -5, NumberOptions(places: 2, currency: true, parentheses: true)),
		("-$5.00", -5, NumberOptions(places: 2, currency: true)),
		("$-5.00", -5, NumberOptions(places: 2, currency: true)),
	])
	func formattedNumbers(_ entry: String, _ value: Double, _ options: NumberOptions) {
		let result = english.recognize(entry)
		#expect(result.value == .number(value))
		#expect(result.format == .number(options))
	}

	@Test func parenthesesWithDecimals() {
		#expect(english.recognize("(204.50)") == RecognizedEntry(value: .number(-204.5), format: .number(NumberOptions(places: 2, parentheses: true))))
	}

	@Test func regionMediumDateGivesTheRegionFormat() throws {
		let serial = try #require(DateSerial.serial(year: 1993, month: 9, day: 25))
		let locale = Locale(identifier: "en_US")
		let written = Date(timeIntervalSince1970: TimeInterval(DateSerial.days(year: 1993, month: 9, day: 25)) * 86400)
			.formatted(ValueFormatter.regionStyle(.mediumDate, locale: locale))
		#expect(english.recognize(written) == RecognizedEntry(value: .number(Double(serial)), format: .region(.mediumDate)))
		// The region's short date, written with a four-digit year.
		let short = Date(timeIntervalSince1970: TimeInterval(DateSerial.days(year: 1993, month: 9, day: 25)) * 86400)
			.formatted(ValueFormatter.regionStyle(.shortDate, locale: locale))
		#expect(english.recognize(short).value == .number(Double(serial)))
	}

	@Test func dateWithoutYearTakesTheCurrentYear() throws {
		let recognizer = EntryRecognizer(locale: Locale(identifier: "en_US"), currentYear: 2026)
		#expect(recognizer.recognize("9/25").value == .number(Double(try #require(DateSerial.serial(year: 2026, month: 9, day: 25)))))
	}

	@Test func constantExpressionsInEditMode() {
		#expect(ConstantExpression.value(of: "+1/3") == 1.0 / 3)
		#expect(ConstantExpression.value(of: "=2*(3+4)") == 14)
		#expect(ConstantExpression.value(of: "+-2^2") == -4)
		#expect(ConstantExpression.value(of: "+5") == 5)
		#expect(ConstantExpression.value(of: "+Planes") == nil)
		#expect(ConstantExpression.value(of: "1/3") == nil)
		#expect(ConstantExpression.value(of: "+1/0") == nil)
	}

	@Test func plainNumberStaysGeneral() {
		#expect(english.recognize("740") == RecognizedEntry(value: .number(740)))
		#expect(english.recognize("2,15,902").value == .text("2,15,902"))
	}

	@Test(arguments: [
		("25-Sep-93", 1993, 9, 25, "d-Mon-yy"),
		("25-Sep-1993", 1993, 9, 25, "d-Mon-yyyy"),
		("Sep-93", 1993, 9, 1, "Mon-yy"),
		("Sep-1993", 1993, 9, 1, "Mon-yyyy"),
		("9/25", 1993, 9, 25, "Mo/d"),
		("9/25/93", 1993, 9, 25, "Mo/d/yy"),
		("9/25/1993", 1993, 9, 25, "Mo/d/yyyy"),
		("1/3", 1993, 1, 3, "Mo/d"),
	])
	func datesAreRecognized(_ entry: String, _ year: Int, _ month: Int, _ day: Int, _ code: String) throws {
		let serial = try #require(DateSerial.serial(year: year, month: month, day: day))
		#expect(english.recognize(entry) == RecognizedEntry(value: .number(Double(serial)), format: .code(code)))
	}

	@Test(arguments: [
		// Seconds of the day.
		("23:14", 83640, "HH:MMi"),
		("23:14:35", 83675, "HH:MMi:SS"),
		("11:14 AM", 40440, "h:MMi AMPM"),
		("11:14:35 AM", 40475, "h:MMi:SS AMPM"),
		("11:14 pm", 83640, "h:MMi AMPM"),
	])
	func timesAreRecognized(_ entry: String, _ seconds: Int, _ code: String) {
		#expect(english.recognize(entry) == RecognizedEntry(value: .number(Double(seconds) / 86400), format: .code(code)))
	}

	@Test func dateWithTime() throws {
		let serial = try #require(DateSerial.serial(year: 1993, month: 9, day: 25))
		let result = english.recognize("9/25/93 11:14 AM")
		#expect(result == RecognizedEntry(value: .number(Double(serial) + Double(11 * 3600 + 14 * 60) / 86400), format: .code("Mo/d/yy h:MMi AMPM")))
	}

	@Test func twoDigitYearPivotsAtFifty() throws {
		#expect(english.recognize("1/2/49").value == .number(Double(try #require(DateSerial.serial(year: 2049, month: 1, day: 2)))))
		#expect(english.recognize("1/2/50").value == .number(Double(try #require(DateSerial.serial(year: 1950, month: 1, day: 2)))))
	}

	@Test func impossibleDatesAndTimesAreText() {
		#expect(english.recognize("4/31/93").value == .text("4/31/93"))
		#expect(english.recognize("25:00").value == .text("25:00"))
		#expect(english.recognize("13:00 PM").value == .text("13:00 PM"))
		#expect(english.recognize("1/1/2100").value == .text("1/1/2100"))
	}

	@Test func polishDatesPutDayFirst() throws {
		let serial = try #require(DateSerial.serial(year: 1993, month: 9, day: 25))
		#expect(polish.recognize("25.09.1993") == RecognizedEntry(value: .number(Double(serial)), format: .code("d.MMo.yyyy")))
		#expect(polish.recognize("25/9/93").value == .number(Double(serial)))
	}

	@Test func polishNumbersUseRegionSeparators() throws {
		let locale = Locale(identifier: "pl_PL")
		let decimal = try #require(locale.decimalSeparator)
		let grouping = try #require(locale.groupingSeparator)
		let currency = try #require(locale.currencySymbol)
		#expect(polish.recognize("2\(grouping)154\(grouping)902") == RecognizedEntry(value: .number(2154902), format: .number(NumberOptions(places: 0, thousands: true))))
		#expect(polish.recognize("2 154 902").value == .number(2154902))
		#expect(polish.recognize("252\(decimal)85 \(currency)") == RecognizedEntry(value: .number(252.85), format: .number(NumberOptions(places: 2, currency: true))))
		#expect(polish.recognize("$252.85").format == .number(NumberOptions(places: 2, currency: true)))
		#expect(polish.recognize("12\(decimal)5%") == RecognizedEntry(value: .number(0.125), format: .number(NumberOptions(places: 1, percent: true))))
	}
}
