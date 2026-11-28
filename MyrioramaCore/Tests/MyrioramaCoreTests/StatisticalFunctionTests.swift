// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation
import Testing
@testable import MyrioramaCore

private let salaries = "34500, 75000, 45500, 65000, 53000"
private let sample: [CellValue?] = numbers(34, 35, 37, 36, 30, 38)
/// 10, “x”, 20: text counts as 0 in a list and is left out by PURE*.
private let mixed: [CellValue?] = [.number(10), .text("x"), .number(20)]

struct StatisticalFunctionTests {
	@Test("AVG") func AVG() {
		expectNumber("AVG(\(salaries))", "54600")
		expectNumber(columnResult(mixed, "AVG(a1 .. a3)"), "10", "AVG(10, x, 20)")
		// A blank in a range is skipped, a blank argument of its own counts.
		expectNumber(columnResult([.number(10), nil, .number(20)], "AVG(a1 .. a3)"), "15", "AVG(range)")
		expectNumber(columnResult([.number(10), nil], "AVG(a1, a2)"), "5", "AVG(a1, a2)")
		expectValue("AVG(@NA, @ERR)", .error)
	}

	@Test("BINOMIAL") func BINOMIAL() {
		expectNumber("BINOMIAL(10,7,0.5)", "0.1172")
		expectNumber("BINOMIAL(10,7,0.5,2)", "0.1719")
		expectNumber("BINOMIAL(10,7,0.5,1)", "0.9453")
		expectNumber("BINOMIAL(10.5,7.2,0.5)", "0.1172")
		expectValue("BINOMIAL(10,11,0.5)", .error)
	}

	@Test("CHIDIST") func CHIDIST() {
		expectNumber("CHIDIST(12.592,6)", "0.0500")
		expectNumber("CHIDIST(0.05,6,1)", "12.59159")
		expectNumber("CHIDIST(0.05,6.7,1)", "12.59159")
		expectValue("CHIDIST(-1,6)", .error)
	}

	@Test("COMBIN") func COMBIN() {
		expectNumber("COMBIN(5,3)", "10")
		expectNumber("COMBIN(5.9,3.2)", "10")
		expectValue("COMBIN(3,5)", .error)
	}

	@Test("COUNT") func COUNT() {
		expectNumber(columnResult([.number(3), .text("a"), nil, .error, .na], "COUNT(a1 .. a5)"), "4", "COUNT")
	}

	@Test("FDIST") func FDIST() {
		expectNumber("FDIST(3.07,8,10)", "0.050")
		expectNumber("FDIST(0.05,8,10,1)", "3.07")
	}

	@Test("MAX") func MAX() {
		expectNumber("MAX(\(salaries))", "75000")
		expectNumber(columnResult([.number(-5), .text("x")], "MAX(a1 .. a2)"), "0", "MAX(-5, x)")
	}

	@Test("MEDIAN") func MEDIAN() {
		expectNumber("MEDIAN(5,12,65,82,9)", "12")
		expectNumber("MEDIAN(5,12,65,82,9,78)", "38.5")
	}

	@Test("MIN") func MIN() {
		expectNumber("MIN(\(salaries))", "34500")
	}

	@Test("NORMAL") func NORMAL() {
		expectNumber("NORMAL(1.96)", "0.9750")
		expectNumber("NORMAL(110,100,10)", "0.8413")
		expectNumber("NORMAL(0.975,0,1,1)", "1.95996")
		expectValue("NORMAL(1,0,0)", .error)
	}

	@Test("PERMUT") func PERMUT() {
		expectNumber("PERMUT(5,3)", "60")
	}

	@Test("PUREAVG") func PUREAVG() {
		expectNumber(columnResult(mixed, "PUREAVG(a1 .. a3)"), "15", "PUREAVG")
	}

	@Test("PURECOUNT") func PURECOUNT() {
		expectNumber(columnResult([.number(10), .text("x"), nil, .error, .na], "PURECOUNT(a1 .. a5)"), "3", "PURECOUNT")
	}

	@Test("PUREMAX") func PUREMAX() {
		expectNumber(columnResult([.number(-5), .text("x")], "PUREMAX(a1 .. a2)"), "-5", "PUREMAX")
	}

	@Test("PUREMIN") func PUREMIN() {
		expectNumber(columnResult(mixed, "PUREMIN(a1 .. a3)"), "10", "PUREMIN")
	}

	@Test("PURESTD") func PURESTD() {
		expectNumber(columnResult(mixed, "PURESTD(a1 .. a3)"), "5", "PURESTD")
	}

	@Test("PURESTDS") func PURESTDS() {
		expectNumber(columnResult(mixed, "PURESTDS(a1 .. a3)"), "7.071068", "PURESTDS")
	}

	@Test("PUREVAR") func PUREVAR() {
		expectNumber(columnResult(mixed, "PUREVAR(a1 .. a3)"), "25", "PUREVAR")
	}

	@Test("PUREVARS") func PUREVARS() {
		expectNumber(columnResult(mixed, "PUREVARS(a1 .. a3)"), "50", "PUREVARS")
	}

	@Test("RANK") func RANK() {
		let countries = ["France", "Germany", "England", "Italy", "Spain"]
		var sheet = makeSheet([("Line", countries + ["Germany Rank", "Italy Rank", "Spain Rank", "Bad"]), ("Column", ["Sales"])], formulas: [
			"Germany Rank = RANK(Germany, France .. Spain)",
			"Italy Rank = RANK(Italy, France .. Spain, 1)",
			"Spain Rank = RANK(Spain, France .. Spain)",
			"Bad = RANK(10, France .. Spain)",
		])
		sheet.enter(["France": 5000, "Germany": 4900, "England": 5150, "Italy": 4800, "Spain": 4900], at: "Sales")
		let calculation = calculated(sheet)
		#expect(number(calculation.value(at: sheet.cell("Germany Rank", "Sales"), in: sheet)) == 3)
		#expect(number(calculation.value(at: sheet.cell("Italy Rank", "Sales"), in: sheet)) == 1)
		// Equal values share the better position.
		#expect(number(calculation.value(at: sheet.cell("Spain Rank", "Sales"), in: sheet)) == 3)
		#expect(calculation.value(at: sheet.cell("Bad", "Sales"), in: sheet) == .error)
		expectValue(columnResult([.number(1), .text("x")], "RANK(a1, a1 .. a2)"), .error)
	}

	@Test("SKEWNESS") func SKEWNESS() {
		let values = numbers(2, 5, 6, 9, 1, 2, 4)
		expectNumber(columnResult(values, "SKEWNESS(a1 .. a7)"), "0.584816", "SKEWNESS")
		expectNumber(columnResult(values, "SKEWNESS(a1 .. a7, 1)"), "0.758007", "SKEWNESS sample")
		#expect(columnResult(numbers(1, 2), "SKEWNESS(a1 .. a2)") == .na)
	}

	@Test("STD") func STD() {
		expectNumber(columnResult(sample, "STD(a1 .. a6)"), "2.58", "STD")
	}

	@Test("STDS") func STDS() {
		expectNumber(columnResult(sample, "STDS(a1 .. a6)"), "2.828427", "STDS")
	}

	@Test("SUM") func SUM() {
		expectNumber("SUM(150, 75, 125)", "350")
		expectValue("SUM(@NA, 1)", .na)
	}

	@Test("SUMPRODUCT") func SUMPRODUCT() {
		let (sheet, calculation) = calculatedSheet([("Line", ["Sold", "Price", "Total"]), ("Item", ["i1", "i2", "i3", "All"])], entries: [
			["Sold", "i1"]: .number(150), ["Sold", "i2"]: .number(75), ["Sold", "i3"]: .number(125),
			["Price", "i1"]: .number(6.5), ["Price", "i2"]: .number(2.5), ["Price", "i3"]: .number(1.25),
		], formulas: ["Total:All = SUMPRODUCT(Sold:i1 .. Sold:i3, Price:i1 .. Price:i3)"])
		#expect(number(calculation.value(at: sheet.cell("Total", "All"), in: sheet)) == 1318.75)
		expectValue(columnResult(numbers(1, 2, 3), "SUMPRODUCT(a1 .. a2, a1 .. a3)"), .error)
	}

	@Test("SUMSQ") func SUMSQ() {
		expectNumber("SUMSQ(2,4,6)", "56")
	}

	@Test("TDIST") func TDIST() {
		expectNumber("TDIST(2.228,10)", "0.050")
		expectNumber("TDIST(2.228,10,0,1)", "0.025")
		expectNumber("TDIST(0.05,10,1)", "2.228")
	}

	@Test("VAR") func VAR() {
		expectNumber(columnResult(sample, "VAR(a1 .. a6)"), "6.67", "VAR")
	}

	@Test("VARS") func VARS() {
		expectNumber(columnResult(sample, "VARS(a1 .. a6)"), "8.000000", "VARS")
	}
}

/// A group G of the given cells with formulas computing over it.
private func groupResult(_ values: [CellValue?], _ function: String) throws -> CellValue? {
	let names = values.indices.map { "a\($0 + 1)" }
	var sheet = makeSheet([("Line", names + ["Result"]), ("Column", ["V"])], formulas: ["Result = \(function)(G)"])
	_ = try sheet.group(names, in: "Line", as: "G")
	var changes: [CellKey: CellValue?] = [:]
	for (name, value) in zip(names, values) where value != nil {
		changes[sheet.cell(name, "V")] = value
	}
	sheet.apply(.setCells(changes))
	return calculated(sheet).value(at: sheet.cell("Result", "V"), in: sheet)
}

/// 10, “x”, blank, 20.
private let groupCells: [CellValue?] = [.number(10), .text("x"), nil, .number(20)]
private let spread: [CellValue?] = numbers(2, 4, 4, 4, 5, 5, 7, 9)

struct GroupFunctionTests {
	@Test("GROUPAVG") func GROUPAVG() throws {
		expectNumber(try groupResult(groupCells, "GROUPAVG"), "10", "GROUPAVG")
	}

	@Test("GROUPCOUNT") func GROUPCOUNT() throws {
		expectNumber(try groupResult(groupCells, "GROUPCOUNT"), "3", "GROUPCOUNT")
	}

	@Test("GROUPMAX") func GROUPMAX() throws {
		expectNumber(try groupResult(groupCells, "GROUPMAX"), "20", "GROUPMAX")
	}

	@Test("GROUPMIN") func GROUPMIN() throws {
		expectNumber(try groupResult(groupCells, "GROUPMIN"), "0", "GROUPMIN")
	}

	@Test("GROUPSTD") func GROUPSTD() throws {
		expectNumber(try groupResult(spread, "GROUPSTD"), "2.000000", "GROUPSTD")
	}

	@Test("GROUPSTDS") func GROUPSTDS() throws {
		expectNumber(try groupResult(spread, "GROUPSTDS"), "2.138090", "GROUPSTDS")
	}

	@Test("GROUPSUM") func GROUPSUM() throws {
		var sheet = try makeKellySheet()
		let totals = sheet.formulas.filter { !$0.text.isEmpty }
		sheet.apply(.setFormulas(sheet.formulasSettingText("Sales:Kelly.Total = GROUPSUM(Kelly)", at: totals.count - 1)))
		let calculation = calculated(sheet)
		#expect(sheet.shown(calculation, sheet.itemID("Kelly.Total", in: "Accounts"), sheet.item("Sales")) == 350)
		expectNumber(try groupResult(groupCells, "GROUPSUM"), "30", "GROUPSUM")
	}

	@Test("GROUPVAR") func GROUPVAR() throws {
		expectNumber(try groupResult(spread, "GROUPVAR"), "4.000000", "GROUPVAR")
	}

	@Test("GROUPVARS") func GROUPVARS() throws {
		expectNumber(try groupResult(spread, "GROUPVARS"), "4.571429", "GROUPVARS")
	}
}

/// Houses by age and price; `Test = Age<50`.
private func houses(_ expression: String) -> CellValue? {
	let ages: [Double] = [48, 22, 21, 70, 52, 42, 23, 75]
	let prices: [Double] = [290000, 90000, 195000, 245000, 174000, 89000, 134000, 280000]
	let names = ages.indices.map { "h\($0 + 1)" }
	var entries: [[String]: CellValue] = [:]
	for (index, name) in names.enumerated() {
		entries[["Age", name]] = .number(ages[index])
		entries[["Price", name]] = .number(prices[index])
	}
	let (sheet, calculation) = calculatedSheet([("Field", ["Age", "Price", "Test", "Result"]), ("House", names + ["Out"])], entries: entries, formulas: [
		"Test = Age<50",
		"Result:Out = " + expression,
	])
	return calculation.value(at: sheet.cell("Result", "Out"), in: sheet)
}

/// Territories with values.
private func territories(_ expression: String) -> CellValue? {
	let rows: [(String, Double)] = [("West", 6), ("East", 8), ("West", 2), ("East", 9), ("West", 5), ("West", 6), ("East", 7)]
	let names = rows.indices.map { "t\($0 + 1)" }
	var entries: [[String]: CellValue] = [:]
	for (index, name) in names.enumerated() {
		entries[["Territory", name]] = .text(rows[index].0)
		entries[["Value", name]] = .number(rows[index].1)
	}
	let (sheet, calculation) = calculatedSheet([("Field", ["Territory", "Value", "Result"]), ("Row", names + ["Out"])], entries: entries, formulas: ["Result:Out = " + expression])
	return calculation.value(at: sheet.cell("Result", "Out"), in: sheet)
}

struct SelectFunctionTests {
	@Test("SELECT") func SELECT() {
		let codes = ["A", "B", "C", "B"]
		func select(_ key: String, rows: Int) -> CellValue? {
			var entries: [[String]: CellValue] = [:]
			for index in 0..<rows {
				entries[["Code", "r\(index + 1)"]] = .text(codes[index])
				entries[["Price", "r\(index + 1)"]] = .number(Double(index + 1))
			}
			let (sheet, calculation) = calculatedSheet([("Field", ["Code", "Price", "Result"]), ("Row", (1...rows).map { "r\($0)" } + ["Out"])], entries: entries, formulas: ["Result:Out = SELECT(Price:Row, Code:Row, \(key))"])
			return calculation.value(at: sheet.cell("Result", "Out"), in: sheet)
		}
		#expect(number(select("\"B\"", rows: 3)) == 2)
		#expect(select("\"D\"", rows: 3) == .error)
		// More than one match.
		#expect(select("\"B\"", rows: 4) == .error)
	}

	@Test("SELECTAVG") func SELECTAVG() {
		#expect(number(houses("SELECTAVG(Price:House, Test:House, TRUE)")) == 159600)
		#expect(number(houses("SELECTAVG(Price:House, Test:House, FALSE)")) == 233000)
	}

	@Test("SELECTCOUNT") func SELECTCOUNT() {
		let heat = ["Gas", "Oil", "Electric", "Electric", "Oil", "Gas"]
		func count(_ keys: String) -> CellValue? {
			var entries: [[String]: CellValue] = [:]
			for (index, value) in heat.enumerated() {
				entries[["Heat", "p\(index + 1)"]] = .text(value)
			}
			let (sheet, calculation) = calculatedSheet([("Field", ["Heat", "Result"]), ("Home", heat.indices.map { "p\($0 + 1)" } + ["Out"])], entries: entries, formulas: ["Result:Out = SELECTCOUNT(Heat:Home, Heat:Home, \(keys))"])
			return calculation.value(at: sheet.cell("Result", "Out"), in: sheet)
		}
		#expect(number(count("\"Gas\", \"Electric\"")) == 4)
		#expect(number(count("\"Oil\"")) == 2)
		#expect(count("\"Coal\"") == .error)
	}

	@Test("SELECTMAX") func SELECTMAX() {
		#expect(number(houses("SELECTMAX(Price:House, Test:House, TRUE)")) == 290000)
	}

	@Test("SELECTMIN") func SELECTMIN() {
		#expect(number(houses("SELECTMIN(Price:House, Test:House, TRUE)")) == 89000)
	}

	@Test("SELECTSUM") func SELECTSUM() {
		#expect(number(houses("SELECTSUM(Price:House, Test:House, TRUE)")) == 798000)
	}

	@Test("SELECTSTD") func SELECTSTD() {
		expectNumber(territories("SELECTSTD(Value:Row, Territory:Row, \"East\")"), "0.82", "SELECTSTD East")
		expectNumber(territories("SELECTSTD(Value:Row, Territory:Row, \"West\")"), "1.64", "SELECTSTD West")
	}

	@Test("SELECTSTDS") func SELECTSTDS() {
		expectNumber(territories("SELECTSTDS(Value:Row, Territory:Row, \"East\")"), "1.000000", "SELECTSTDS East")
		expectNumber(territories("SELECTSTDS(Value:Row, Territory:Row, \"West\")"), "1.892969", "SELECTSTDS West")
	}

	@Test("SELECTVAR") func SELECTVAR() {
		expectNumber(territories("SELECTVAR(Value:Row, Territory:Row, \"East\")"), "0.67", "SELECTVAR East")
		expectNumber(territories("SELECTVAR(Value:Row, Territory:Row, \"West\")"), "2.69", "SELECTVAR West")
	}

	@Test("SELECTVARS") func SELECTVARS() {
		expectNumber(territories("SELECTVARS(Value:Row, Territory:Row, \"East\")"), "1.000000", "SELECTVARS East")
		expectNumber(territories("SELECTVARS(Value:Row, Territory:Row, \"West\")"), "3.583333", "SELECTVARS West")
	}
}
