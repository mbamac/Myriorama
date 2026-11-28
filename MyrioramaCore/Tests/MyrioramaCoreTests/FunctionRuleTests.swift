// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation
import Testing
@testable import MyrioramaCore

struct FunctionRuleTests {
	let sheet = makeSheet([("Line", ["A", "B"]), ("Month", ["Jan"])])

	@Test func everyFunctionHasACategoryAndSignature() {
		#expect(FunctionInfo.all.count == BuiltinFunction.allCases.count)
		#expect(Set(FunctionInfo.all.map(\.category)) == Set(FunctionCategory.allCases))
		#expect(FunctionInfo.all.map(\.name) == FunctionInfo.all.map(\.name).sorted())
		#expect(FunctionInfo.named("roundup")?.signature == "ROUNDUP(x, n, [type])")
		#expect(FunctionInfo.named("ROUNDUP")?.requiredArguments == ["x", "n"])
		#expect(FunctionInfo.named("PI")?.signature == "PI")
		#expect(FunctionInfo.named("CELLNAME")?.signature == "CELLNAME(category, …)")
		#expect(FunctionInfo.named("SELECTSUM")?.signature == "SELECTSUM(values, search, key, …)")
		#expect(FunctionInfo.named("SUM")?.signature == "SUM(list)")
		#expect(FunctionInfo.named("CHOOSE")?.signature == "CHOOSE(x, list)")
		#expect(FunctionInfo.named("SELECT")?.arity.maximum == nil)
		for info in FunctionInfo.all {
			if let parameters = info.parameters {
				// Only the last parameter repeats; optional ones close the list.
				let repeatsOnlyLast = parameters.dropLast().allSatisfy { !$0.repeats }
				let firstOptional = parameters.firstIndex { $0.isOptional } ?? parameters.count
				let optionalsClose = parameters[firstOptional...].allSatisfy { $0.isOptional }
				#expect(repeatsOnlyLast && optionalsClose, "\(info.name)")
			}
		}
	}

	@Test func argumentCountsAreReportedBySignature() {
		#expect(check("A = ABS(1, 2)", in: sheet) == .wrongArgumentCount(function: "ABS", count: 1))
		#expect(check("A = ROUND(1)", in: sheet) == .wrongArgumentCount(function: "ROUND", count: 2))
		#expect(check("A = ROUNDUP(1)", in: sheet) == .argumentCountRange(function: "ROUNDUP", minimum: 2, maximum: 3))
		#expect(check("A = SUM()", in: sheet) == .tooFewArguments(function: "SUM", minimum: 1))
		#expect(check("A = SELECT(B, B)", in: sheet) == .tooFewArguments(function: "SELECT", minimum: 3))
		#expect(check("A = TRUE(1)", in: sheet) == .takesNoArguments(function: "TRUE"))
		#expect(check("A = RANK(1, 5)", in: sheet) == .needsReference(function: "RANK", position: 2))
		#expect(check("A = RANK(1, B)", in: sheet) == nil)
		#expect(check("A = GROUPSUM(B, B)", in: sheet) == .wrongArgumentCount(function: "GROUPSUM", count: 1))
		#expect(check("A = GROUPSUM(5)", in: sheet) == .needsReference(function: "GROUPSUM", position: 1))
	}

	@Test func optionalArgumentsCanBeLeftOutOnlyFromTheEnd() {
		#expect(check("A = ROUNDUP(1, 2)", in: sheet) == nil)
		#expect(check("A = ROUNDUP(1, , 1)", in: sheet) != nil)
		#expect(check("A = NORMAL(1, , 1)", in: sheet) != nil)
	}

	@Test func wholeNumberArgumentsLoseTheirFraction() {
		expectText("CHAR(66.9)", "B")
		expectNumber("COMBIN(5.9,3.2)", "10")
		expectText("HEX(162.9)", "A2")
		expectText("LEFT(\"Condominium\",2.8)", "Co")
	}

	@Test func errorWinsOverNotAvailable() {
		expectValue("SUM(@NA, @ERR)", .error)
		expectValue("ROUND(@NA, @ERR)", .error)
		expectValue("LEFT(@NA, 1)", .na)
		expectValue("@NA + @ERR", .error)
	}

	@Test func errorWinsOverNotAvailableAcrossArgumentGroups() {
		// NA in one argument and Error in a range read apart give Error.
		let flows: [CellValue?] = [.number(-100), .error, .number(60)]
		expectValue(columnResult(flows, "IRR(@NA, a1 .. a3)"), .error)
		expectValue(columnResult(flows, "NPV(@NA, a1 .. a3)"), .error)
		expectValue(columnResult(flows, "MIRR(a1 .. a3, @NA, .1)"), .error)
		expectValue(columnResult([.error], "WORKDAY(@NA, 1, a1)"), .error)
		expectValue(columnResult([.number(1), .error], "RANK(@NA, a1 .. a2)"), .error)
		expectValue(columnResult(flows, "SKEWNESS(a1 .. a3, @NA)"), .error)
		// NA in the range of RANK is NA, not a cell without a value.
		expectValue(columnResult([.number(1), .na], "RANK(a1, a1 .. a2)"), .na)
	}

	@Test func textAndBlanksInLists() {
		// Text counts as 0; blanks in a range are left out; a blank given
		// as an argument of its own counts as 0.
		let cells: [CellValue?] = [.number(10), .text("x"), nil, .number(20)]
		expectNumber(columnResult(cells, "SUM(a1 .. a4)"), "30", "SUM")
		expectNumber(columnResult(cells, "AVG(a1 .. a4)"), "10", "AVG")
		expectNumber(columnResult(cells, "COUNT(a1 .. a4)"), "3", "COUNT")
		expectNumber(columnResult(cells, "AVG(a1, a3)"), "5", "AVG with a blank argument")
		expectNumber(columnResult([.text("  "), .number(4)], "AVG(a1 .. a2)"), "2", "AVG with spaces")
	}

	@Test func clockAndGeneratorAreInjected() {
		let sheet = makeSheet([("Line", ["Time", "Random"]), ("Column", ["V"])], formulas: ["Time = NOW", "Random = RAND"])
		let first = Calculation()
		first.environment = FormulaEnvironment(clock: FixedClock(year: 2026, month: 6, day: 15, hour: 18), random: SeededRandomSource(seed: 7))
		first.recalculateAll(sheet)
		let second = Calculation()
		second.environment = FormulaEnvironment(clock: FixedClock(year: 2026, month: 6, day: 15, hour: 18), random: SeededRandomSource(seed: 7))
		second.recalculateAll(sheet)
		#expect(number(first.value(at: sheet.cell("Time", "V"), in: sheet)) == 46188.75)
		#expect(first.value(at: sheet.cell("Random", "V"), in: sheet) == second.value(at: sheet.cell("Random", "V"), in: sheet))
	}

	@Test func iterationsWithoutConvergenceGiveError() {
		expectValue(columnResult(numbers(-1, -2, -3), "IRR(0.1, a1 .. a3)"), .error)
		expectValue("IRATE(10,0,1000)", .error)
	}

	@Test func renamingANameUsedInTextGivesError() {
		var sheet = makeSheet([("Staff", ["Ann", "Bob"]), ("Field", ["Count"])], formulas: ["Count = ITEMCOUNT(\"Staff\")"])
		#expect(number(calculated(sheet).value(at: sheet.cell("Ann", "Count"), in: sheet)) == 2)
		sheet.apply(.renameCategory(sheet.named("Staff").id, "People"))
		#expect(calculated(sheet).value(at: sheet.cell("Ann", "Count"), in: sheet) == .error)
	}
}

/// T15: invoices find each customer's discount by a key of two fields.
struct ReceivablesTests {
	@Test func discountIsSelectedByCompanyAndClass() {
		let customers: [(String, String, Double)] = [
			("ABC Inc", "A", 0.02), ("ABC Inc", "B", 0.05), ("Acme Services", "A", 0.02), ("Acme Services", "B", 0.01),
			("Benney's Bicycles", "A", 0.02), ("Crown Beverages", "A", 0.02), ("Pet Supply Depot", "A", 0.02), ("Sundog Sports", "A", 0.02),
		]
		var customer = makeSheet([("T&C", (1...8).map { "T&C\($0)" }), ("Field", ["Company", "Class", "Discount", "Select Key"])], formulas: ["Select Key = Company & Class"])
		customer.name = "Customer"
		var changes: [CellKey: CellValue?] = [:]
		for (index, row) in customers.enumerated() {
			let item = "T&C\(index + 1)"
			changes[customer.cell(item, "Company")] = .text(row.0)
			changes[customer.cell(item, "Class")] = .text(row.1)
			changes[customer.cell(item, "Discount")] = .number(row.2)
		}
		customer.apply(.setCells(changes))
		var invoices = makeSheet([("Invoice", ["Inv1", "Inv2", "Inv3"]), ("Field", ["Company", "Class", "Select Key", "Discount", "Days Open", "Amount", "Under 30 Days", "30 To 60 Days"])], formulas: [
			"Select Key = Company & Class",
			"Discount = SELECT(Customer::Discount:'T&C', Customer::Select Key:'T&C', Select Key)",
			"Under 30 Days = IF(Days Open < 30, Amount, \"\")",
			"'30 To 60 Days' = IF(Days Open >= 30 #AND# Days Open <= 60, Amount, \"\")",
		])
		invoices.name = "Invoices"
		let rows: [(String, String, String, Double, Double)] = [("Inv1", "Acme Services", "A", 25, 100), ("Inv2", "ABC Inc", "B", 45, 200), ("Inv3", "Nobody Ltd", "A", 70, 300)]
		changes = [:]
		for row in rows {
			changes[invoices.cell(row.0, "Company")] = .text(row.1)
			changes[invoices.cell(row.0, "Class")] = .text(row.2)
			changes[invoices.cell(row.0, "Days Open")] = .number(row.3)
			changes[invoices.cell(row.0, "Amount")] = .number(row.4)
		}
		invoices.apply(.setCells(changes))
		let model = Model(worksheets: [customer, invoices])
		let calculation = calculated(model)
		#expect(calculation.checks.values.allSatisfy { $0.status == .checked }, "\(calculation.checks)")
		func shown(_ invoice: String, _ field: String) -> CellValue? {
			calculation.value(at: invoices.cell(invoice, field), in: invoices)
		}
		#expect(shown("Inv1", "Select Key") == .text("Acme ServicesA"))
		#expect([shown("Inv1", "Discount"), shown("Inv2", "Discount"), shown("Inv3", "Discount")] == [.number(0.02), .number(0.05), .error])
		#expect([shown("Inv1", "Under 30 Days"), shown("Inv2", "Under 30 Days"), shown("Inv3", "Under 30 Days")] == [.number(100), .text(""), .text("")])
		#expect([shown("Inv1", "30 To 60 Days"), shown("Inv2", "30 To 60 Days"), shown("Inv3", "30 To 60 Days")] == [.text(""), .number(200), .text("")])
	}
}
