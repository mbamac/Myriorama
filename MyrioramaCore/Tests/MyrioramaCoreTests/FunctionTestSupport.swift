// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation
import Testing
@testable import MyrioramaCore

/// What formulas see outside the model in tests: June 15, 2026, 12:00,
/// a seeded generator, the en_US region.
func testEnvironment() -> FormulaEnvironment {
	FormulaEnvironment(clock: FixedClock(year: 2026, month: 6, day: 15, hour: 12), random: SeededRandomSource(seed: 1993), locale: Locale(identifier: "en_US"), release: "1.0", systemVersion: "27.2.0")
}

/// Checks a number within one unit of the last digit written in `expected`.
func expectNumber(_ result: CellValue?, _ expected: String, _ label: String, sourceLocation: SourceLocation = #_sourceLocation) {
	let wanted = Double(expected)!
	let places = expected.split(separator: ".").dropFirst().first?.count ?? 0
	let tolerance = pow(10, -Double(places)) * (1 + 1e-9)
	guard let found = number(result) else {
		Issue.record("\(label) gave \(String(describing: result)), expected \(expected)", sourceLocation: sourceLocation)
		return
	}
	if places == 0 {
		// A whole number is written exactly or with its fraction cut off.
		let matches = found.rounded(.towardZero) == wanted || found.rounded() == wanted
		#expect(matches, "\(label) gave \(found), expected \(expected)", sourceLocation: sourceLocation)
		return
	}
	#expect(abs(found - wanted) <= tolerance, "\(label) gave \(found), expected \(expected)", sourceLocation: sourceLocation)
}

/// Checks the number an expression gives.
func expectNumber(_ expression: String, _ expected: String, sourceLocation: SourceLocation = #_sourceLocation) {
	expectNumber(value(of: expression), expected, expression, sourceLocation: sourceLocation)
}

func expectValue(_ expression: String, _ expected: CellValue?, sourceLocation: SourceLocation = #_sourceLocation) {
	#expect(value(of: expression) == expected, "\(expression)", sourceLocation: sourceLocation)
}

/// Checks a computed result.
func expectValue(_ result: CellValue?, _ expected: CellValue?, sourceLocation: SourceLocation = #_sourceLocation) {
	#expect(result == expected, sourceLocation: sourceLocation)
}

func expectText(_ expression: String, _ expected: String, sourceLocation: SourceLocation = #_sourceLocation) {
	expectValue(expression, .text(expected), sourceLocation: sourceLocation)
}

/// The result of `expression` computed in cell `Result` below cells
/// a1, a2, … of one column holding `values` (`nil` for blank).
func columnResult(_ values: [CellValue?], _ expression: String) -> CellValue? {
	let names = values.indices.map { "a\($0 + 1)" }
	var sheet = makeSheet([("Line", names + ["Result"]), ("Column", ["Value"])], formulas: ["Result = " + expression])
	var changes: [CellKey: CellValue?] = [:]
	for (name, value) in zip(names, values) where value != nil {
		changes[sheet.cell(name, "Value")] = value
	}
	sheet.apply(.setCells(changes))
	let calculation = calculated(sheet)
	#expect(calculation.checks.values.allSatisfy { $0.status == .checked }, "\(expression)")
	return calculation.value(at: sheet.cell("Result", "Value"), in: sheet)
}

/// Numbers as cell values.
func numbers(_ values: Double...) -> [CellValue?] {
	values.map { .number($0) }
}

/// A worksheet with the given entries, calculated: values keyed by item
/// names (one per category), formulas in order.
func calculatedSheet(_ categories: [(String, [String])], entries: [[String]: CellValue], formulas: [String]) -> (Worksheet, Calculation) {
	var sheet = makeSheet(categories, formulas: formulas)
	var changes: [CellKey: CellValue?] = [:]
	for (names, value) in entries {
		changes[sheet.cellKey(names)] = value
	}
	sheet.apply(.setCells(changes))
	let calculation = calculated(sheet)
	#expect(calculation.checks.values.allSatisfy { $0.status == .checked }, "\(calculation.checks)")
	return (sheet, calculation)
}
