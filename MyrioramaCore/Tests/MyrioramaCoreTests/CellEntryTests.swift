// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation
import Testing
@testable import MyrioramaCore

struct CellEntryTests {
	private let english = Locale(identifier: "en_US")
	private let polish = Locale(identifier: "pl_PL")

	@Test func emptyEntryEmptiesCell() {
		#expect(CellEntry.value(for: "", locale: english) == nil)
	}

	@Test(arguments: [
		("740", 740.0), ("-12.5", -12.5), ("+3", 3.0), (".5", 0.5), ("2.", 2.0),
		("1e3", 1000.0), ("1.5E-2", 0.015), (" 42 ", 42.0),
	])
	func numbersAreRecognized(_ entry: String, _ expected: Double) {
		#expect(CellEntry.value(for: entry, locale: english) == .number(expected))
	}

	@Test(arguments: ["inf", "nan", "0x10", "1,00", "12 apples", "1e", "--1", "=1+1", "+"])
	func otherEntriesAreText(_ entry: String) {
		#expect(CellEntry.value(for: entry, locale: english) == .text(entry))
	}

	@Test func regionDecimalSeparatorIsUsed() throws {
		let separator = try #require(polish.decimalSeparator)
		#expect(CellEntry.value(for: "12\(separator)5", locale: polish) == .number(12.5))
		// A period is taken as the decimal separator when the entry has no comma.
		#expect(CellEntry.value(for: "12.5", locale: polish) == .number(12.5))
	}

	@Test func numberOutOfRangeIsError() {
		#expect(CellEntry.value(for: "1e400", locale: english) == .error)
	}

	@Test func leadingQuoteForcesText() {
		#expect(CellEntry.value(for: "\"740", locale: english) == .text("740"))
		#expect(CellEntry.value(for: "\"\"Hamlet", locale: english) == .text("\"Hamlet"))
	}

	@Test(arguments: [("@NA", CellValue.na), ("@na", .na), ("@ERR", .error), ("@Err", .error)])
	func specialValuesAreEntered(_ entry: String, _ expected: CellValue) {
		#expect(CellEntry.value(for: entry, locale: english) == expected)
	}

	@Test(arguments: [
		(CellValue.number(740), "740"), (.number(888.0), "888"), (.number(0.1 + 0.2), "0.3"),
		(.number(-1.25), "-1.25"), (.number(1234567), "1234567"), (.text("Planes"), "Planes"),
		(.error, "Error"), (.na, "NA"),
	])
	func valuesAreDisplayedInGeneralFormat(_ value: CellValue, _ expected: String) {
		#expect(CellEntry.displayText(for: value, locale: english) == expected)
	}

	@Test func displayUsesRegionDecimalSeparator() throws {
		let separator = try #require(polish.decimalSeparator)
		#expect(CellEntry.displayText(for: .number(12.5), locale: polish) == "12\(separator)5")
	}

	@Test(arguments: [
		CellValue.number(740), .number(-0.015), .number(1e20), .text("Planes"), .text("740"),
		.text("@NA"), .text("\"quoted"), .error, .na,
	])
	func editingTextReadsBackAsSameValue(_ value: CellValue) {
		for locale in [english, polish] {
			let text = CellEntry.editingText(for: value, locale: locale)
			#expect(CellEntry.value(for: text, locale: locale) == value, "\(locale.identifier): \(text)")
		}
	}
}
