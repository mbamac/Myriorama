// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation
import Testing
@testable import MyrioramaCore

/// A worksheet built directly from category and item names, categories in
/// creation order.
func makeSheet(_ categories: [(String, [String])], formulas: [String] = []) -> Worksheet {
	let built = categories.enumerated().map { index, entry in
		ItemCategory(name: entry.0, letter: Names.letter(at: index), nextNumber: entry.1.count + 1, items: entry.1.map { Item(name: $0) })
	}
	let view = SheetView(name: "View1", rows: [built[0].id], columns: built.count > 1 ? [built[1].id] : [], pages: built.dropFirst(2).map(\.id))
	return Worksheet(name: "Worksheet1", categories: built, formulas: formulas.map { Formula(text: $0) } + [Formula(text: "")], views: [view])
}

extension Worksheet {
	/// Key of the cell with the named items, one per category in any order.
	func cell(_ names: String...) -> CellKey {
		CellKey(categories.map { category in
			category.items.first { item in names.contains { Names.same($0, item.name) } }!.id
		})
	}

	mutating func enter(_ values: [String: Double], at others: String...) {
		var changes: [CellKey: CellValue?] = [:]
		for (name, value) in values {
			changes[cellKey([name] + others)] = .number(value)
		}
		apply(.setCells(changes))
	}

	func cellKey(_ names: [String]) -> CellKey {
		CellKey(categories.map { category in
			category.items.first { item in names.contains { Names.same($0, item.name) } }!.id
		})
	}
}

/// Calculates `sheet` and returns its calculation.
func calculated(_ sheet: Worksheet) -> Calculation {
	let calculation = Calculation()
	calculation.environment = testEnvironment()
	calculation.recalculateAll(sheet)
	return calculation
}

func number(_ value: CellValue?) -> Double? {
	if case .number(let number) = value {
		return number
	}
	return nil
}

/// Checks one formula line in `sheet`.
func check(_ text: String, in sheet: Worksheet) -> FormulaProblem.Kind? {
	switch FormulaParser.parse(text, in: sheet, names: NameTable(sheet)) {
	case nil, .success:
		nil
	case .failure(let problem):
		problem.kind
	}
}

func value(of expression: String) -> CellValue? {
	let sheet = makeSheet([("Rows", ["Result"]), ("Columns", ["Value"])], formulas: ["Result = " + expression])
	let calculation = calculated(sheet)
	#expect(calculation.checks.values.first?.status == .checked, "\(expression): \(String(describing: calculation.checks.values.first))")
	return calculation.value(at: sheet.cell("Result", "Value"), in: sheet)
}

struct FormulaGrammarTests {
	let sheet = makeSheet([
		("Line", ["Bill's Bikes", "Total", "1993", "1994", "1995", "Net%Rev", "Net", "Revenue", "Discount", "x", "a", "b", "c", "Costs", "Cost of Goods + Salaries", "T&C"]),
		("Region", ["East", "West"]),
		("Month", ["March", "June"]),
	])

	@Test func acceptsNamesInApostrophesDigitsAndLongestMatch() {
		for text in [
			"'Bill''s Bikes' = 1",
			"Total = SUM(:1993 .. :1995)",
			"Total = SUM('1993' .. '1995')",
			"Net%Rev = Net / Revenue",
			"Discount = 4%",
			"x = @SUM(a, b; c)",
			"A = B // comment",
			"'Cost of Goods + Salaries' = 'T&C' * 2",
			"total = net",
		] {
			#expect(check(text, in: sheet) == nil, "\(text)")
		}
	}

	@Test func digitsAndQuotedDigitsNameTheSameItems() throws {
		let first = try FormulaParser.parse("Total = SUM(:1993 .. :1995)", in: sheet, names: NameTable(sheet))!.get()
		let second = try FormulaParser.parse("Total = SUM('1993' .. '1995')", in: sheet, names: NameTable(sheet))!.get()
		#expect(first == second)
		guard case .call(.sum, let arguments) = first.expression, case .reference(let reference) = arguments[0] else {
			Issue.record("not a sum of a reference")
			return
		}
		#expect(reference.restrictions[0]?.count == 3)
	}

	@Test func commentAndEmptyLinesAreNotFormulas() {
		#expect(FormulaParser.parse("// only a comment", in: sheet, names: NameTable(sheet)) == nil)
		#expect(FormulaParser.parse("   ", in: sheet, names: NameTable(sheet)) == nil)
	}

	@Test func operatorPrecedence() {
		#expect(number(value(of: "-2^2")) == -4)
		#expect(number(value(of: "2^-1")) == 0.5)
		#expect(number(value(of: "2^3^2")) == 64)
		#expect(number(value(of: "1 + 2 * 3")) == 7)
		#expect(number(value(of: "(1 + 2) * 3")) == 9)
		#expect(number(value(of: "1 < 2 #AND# 2 < 1")) == 0)
		#expect(number(value(of: "#NOT# 0")) == 1)
		#expect(number(value(of: "1 + 1 <= 2")) == 1)
		#expect(value(of: "1 + 1 & \"x\"") == .text("2x"))
		#expect(number(value(of: "5%")) == 0.05)
		#expect(number(value(of: ".25")) == 0.25)
		#expect(number(value(of: "1.5E3")) == 1500)
	}

	@Test func doubledQuoteInText() {
		#expect(value(of: "\"a\"\"b\"") == .text("a\"b"))
	}

	@Test func rejectsWithMessages() {
		#expect(check("A = (B", in: sheet) == .missingClosingParenthesis)
		#expect(check("A = FOO(1)", in: sheet) == .unknownFunction("FOO"))
		#expect(check("A = East:West", in: sheet) == .sameCategory("East", "West", category: "Region"))
		#expect(check("Costs[THIS] = (Costs[PREV] + Costs[NEXT])/2", in: sheet) == .previousAndNext)
		#expect(check("A = Retail::SUM(B)", in: sheet) == .functionAfterWorksheet)
		#expect(check("A = B +", in: sheet) == .missingAfter("+"))
		#expect(check("A =", in: sheet) == .missingAfter("="))
		#expect(check("A B", in: sheet) == .needsEquals)
		#expect(check("A = ROUND(1)", in: sheet) == .wrongArgumentCount(function: "ROUND", count: 2))
		#expect(check("A = SUM()", in: sheet) == .tooFewArguments(function: "SUM", minimum: 1))
		#expect(check("A = Cost", in: sheet) == .unknownName("Cost", suggestion: "Costs"))
		#expect(check("A = Nothing here", in: sheet) == .unknownName("Nothing here", suggestion: nil))
		#expect(check("A = B)", in: sheet) == .extraClosingParenthesis)
		#expect(check("A = \"open", in: sheet) == .missingClosingQuote)
		#expect(check("A = 'open", in: sheet) == .missingClosingApostrophe)
		#expect(check("2 = A", in: sheet) == .leftSideNotReference)
		#expect(check("A + B = 1", in: sheet) == .leftSideNotReference)
		#expect(check("SUM(A) = 1", in: sheet) == .leftSideNotReference)
	}

	@Test func prefixThatIsNoGroupOfTheItemIsUnknown() {
		#expect(check("A = Total.East", in: sheet) == .unknownName("Total.East", suggestion: nil))
	}

	@Test func errorPlaceIsTheTokenWhereReadingStopped() throws {
		let result = FormulaParser.parse("A = FOO(1)", in: sheet, names: NameTable(sheet))
		guard case .failure(let problem) = result else {
			Issue.record("accepted")
			return
		}
		#expect(problem.range == 4..<7)
	}

	@Test func somethingMissingAtTheEndIsShownOnTheLastToken() {
		// `A = (B`: the last token is `B`, at 5..<6.
		guard case .failure(let problem) = FormulaParser.parse("A = (B", in: sheet, names: NameTable(sheet)) else {
			Issue.record("accepted")
			return
		}
		#expect(problem.range == 5..<6)
	}

	@Test func constantWithoutAtGivesWayToAnItemOfThatName() {
		let named = makeSheet([("Rows", ["Result", "PI"]), ("Columns", ["Value"])], formulas: ["Result = PI * 2"])
		var sheet = named
		sheet.enter(["PI": 3], at: "Value")
		let calculation = calculated(sheet)
		#expect(number(calculation.value(at: sheet.cell("Result", "Value"), in: sheet)) == 6)
	}
}

struct FormulaCalculationTests {
	@Test func cellFormulaAndGeneralFormula() {
		var sheet = makeSheet([("Line", ["Revenue", "Expenses", "Profits"]), ("Quarter", ["Q1", "Q2", "Q3", "Q4"])], formulas: ["Profits = Revenue - Expenses", "Profits:Q1 = 1"])
		for (quarter, revenue, expenses) in [("Q1", 500.0, 400.0), ("Q2", 600, 425), ("Q3", 700, 450), ("Q4", 800, 500)] {
			sheet.enter(["Revenue": revenue, "Expenses": expenses], at: quarter)
		}
		sheet.formulas[1].text = ""
		let calculation = calculated(sheet)
		#expect(["Q1", "Q2", "Q3", "Q4"].map { number(calculation.value(at: sheet.cell("Profits", $0), in: sheet)) } == [100, 175, 250, 300])
	}

	@Test func higherNumberWinsWhereFormulasOverlap() {
		var sheet = makeSheet([("Line", ["Revenue", "Profits"]), ("Quarter", ["Q1", "Q2"])], formulas: ["Profits = Revenue * 2", "Profits:Q1 = 1"])
		sheet.enter(["Revenue": 10], at: "Q1")
		sheet.enter(["Revenue": 20], at: "Q2")
		let calculation = calculated(sheet)
		#expect(number(calculation.value(at: sheet.cell("Profits", "Q1"), in: sheet)) == 1)
		#expect(number(calculation.value(at: sheet.cell("Profits", "Q2"), in: sheet)) == 40)
	}

	@Test func travelNextYear() throws {
		var worksheet = try makeCountryModel().worksheets[0]
		worksheet.apply(.setFormulas(worksheet.formulasSettingText("Next Year = This Year * 1.2", at: 0)))
		let calculation = calculated(worksheet)
		let expected: [(String, [Double])] = [("Canada", [888, 168, 768]), ("Japan", [516, 348, 180]), ("France", [384, 552, 252]), ("Germany", [510, 516, 390])]
		for (country, values) in expected {
			let shown = ["Planes", "Trains", "Automobiles"].map { travel in
				calculation.value(at: worksheet.cellKey([country, travel, "Next Year"]), in: worksheet).map { CellEntry.displayText(for: $0, locale: Locale(identifier: "en_US")) }
			}
			#expect(shown == values.map { CellEntry.displayText(for: .number($0), locale: Locale(identifier: "en_US")) }, "\(country)")
		}
		#expect(calculation.checks[worksheet.formulas[0].id]?.status == .checked)
	}

	@Test func listContextSumsTheRowOfTheTarget() {
		var sheet = makeSheet([("Line", ["Revenue", "Expenses", "Net"]), ("Month", ["Jan", "Feb", "Mar", "Q1"])], formulas: ["Net = Revenue - Expenses", "Q1 = SUM(Jan .. Mar)"])
		for (month, revenue) in [("Jan", 100.0), ("Feb", 200), ("Mar", 320)] {
			sheet.enter(["Revenue": revenue, "Expenses": 100], at: month)
		}
		let calculation = calculated(sheet)
		#expect(number(calculation.value(at: sheet.cell("Revenue", "Q1"), in: sheet)) == 620)
		#expect(number(calculation.value(at: sheet.cell("Expenses", "Q1"), in: sheet)) == 300)
		#expect(number(calculation.value(at: sheet.cell("Net", "Q1"), in: sheet)) == 320)
	}

	/// Product1 = 5, 10, 15, 20 over East, West, North, South.
	func mismatchSheet(_ formula: String) -> (Worksheet, Calculation) {
		var sheet = makeSheet([("A", ["Product1", "Product2"]), ("B", ["East", "West", "North", "South"])], formulas: [formula])
		for (region, value) in [("East", 5.0), ("West", 10), ("North", 15), ("South", 20)] {
			sheet.enter(["Product1": value], at: region)
		}
		return (sheet, calculated(sheet))
	}

	func product2(_ sheet: Worksheet, _ calculation: Calculation) -> [CellValue?] {
		["East", "West", "North", "South"].map { calculation.value(at: sheet.cell("Product2", $0), in: sheet) }
	}

	@Test func mismatchExamples() {
		var (sheet, calculation) = mismatchSheet("Product2 = Product1")
		#expect(product2(sheet, calculation) == [.number(5), .number(10), .number(15), .number(20)])
		#expect(calculation.checks[sheet.formulas[0].id]?.status == .checked)

		(sheet, calculation) = mismatchSheet("Product2 = Product1:East")
		#expect(product2(sheet, calculation) == [.number(5), .number(5), .number(5), .number(5)])
		#expect(calculation.checks[sheet.formulas[0].id]?.status == .checked)

		(sheet, calculation) = mismatchSheet("Product2 = Product1:East .. Product1:West")
		#expect(product2(sheet, calculation) == [.number(5), .number(10), .error, .error])
		#expect(calculation.checks[sheet.formulas[0].id]?.status == .mismatch)

		(sheet, calculation) = mismatchSheet("East:Product2 .. West:Product2 = Product1")
		#expect(product2(sheet, calculation) == [.number(5), .number(10), nil, nil])
		#expect(calculation.checks[sheet.formulas[0].id]?.status == .mismatch)
	}

	@Test func listArgumentsDoNotMismatch() {
		var (sheet, calculation) = mismatchSheet("Product2:East = SUM(Product1:B)")
		#expect(calculation.checks[sheet.formulas[0].id]?.status == .checked)
		#expect(number(calculation.value(at: sheet.cell("Product2", "East"), in: sheet)) == 50)
		// A category the argument does not name follows the computed cell.
		(sheet, calculation) = mismatchSheet("Product2 = SUM(Product1)")
		#expect(product2(sheet, calculation) == [.number(5), .number(10), .number(15), .number(20)])
	}

	@Test func coercionsAndPropagation() {
		var sheet = makeSheet([("Line", ["Payment", "Result", "Other", "Blank"]), ("Month", ["April"])], formulas: [])
		sheet.apply(.setCells([sheet.cell("Payment", "April"): .text("Error"), sheet.cell("Other", "April"): .na]))
		func result(_ formula: String) -> CellValue? {
			var copy = sheet
			copy.formulas = [Formula(text: "Result = " + formula)]
			return calculated(copy).value(at: copy.cell("Result", "April"), in: copy)
		}
		#expect(result("Payment:April + 34") == .number(34))
		#expect(result("Blank + 1") == .number(1))
		#expect(result("Other + 1") == .na)
		#expect(result("@ERR + 1") == .error)
		#expect(result("@NA + @ERR") == .error)
		#expect(result("1 / 0") == .error)
		#expect(result("1 / Blank") == .error)
		#expect(result("10 ^ 400") == .error)
		#expect(result("Blank & \"x\"") == .text("x"))
		#expect(result("\"A\" = \"a\"") == .number(1))
		#expect(result("Blank = 0") == .number(1))
		#expect(result("Blank = \"\"") == .number(1))
		#expect(result("1 < \"a\"") == .number(1))
		#expect(result("Blank") == nil)
	}

	@Test func enteredValueCoversCalculatedOne() {
		var sheet = makeSheet([("Line", ["A", "B", "C"]), ("Month", ["Jan"])], formulas: ["B = A * 2", "C = B + 1"])
		sheet.enter(["A": 1, "B": 10], at: "Jan")
		let calculation = calculated(sheet)
		#expect(number(calculation.value(at: sheet.cell("B", "Jan"), in: sheet)) == 10)
		#expect(number(calculation.value(at: sheet.cell("C", "Jan"), in: sheet)) == 11)
	}

	@Test func cyclesAreCircular() {
		var sheet = makeSheet([("Line", ["A", "B", "C", "D"]), ("Month", ["Jan"])], formulas: ["A = B + 1", "B = A + 1", "D = C + 1"])
		sheet.enter(["C": 1], at: "Jan")
		let calculation = calculated(sheet)
		// One pass from blank cells.
		#expect(calculation.value(at: sheet.cell("A", "Jan"), in: sheet) == .number(1))
		#expect(calculation.value(at: sheet.cell("B", "Jan"), in: sheet) == .number(1))
		#expect(calculation.checks[sheet.formulas[0].id]?.status == .circular)
		#expect(calculation.checks[sheet.formulas[1].id]?.status == .circular)
		#expect(calculation.checks[sheet.formulas[2].id]?.status == .checked)
	}

	@Test func aggregateLeavesOutTheCellItComputes() {
		var sheet = makeSheet([("Line", ["A", "B", "Total"]), ("Month", ["Jan"])], formulas: ["Total = SUM(Line)"])
		sheet.enter(["A": 1, "B": 2], at: "Jan")
		let calculation = calculated(sheet)
		#expect(number(calculation.value(at: sheet.cell("Total", "Jan"), in: sheet)) == 3)
		#expect(calculation.checks[sheet.formulas[0].id]?.status == .checked)
	}

	@Test func generalFormulaCoversItemsAddedLater() {
		var sheet = makeSheet([("Line", ["A", "B"]), ("Month", ["Jan"])], formulas: ["B = A * 2"])
		let added = sheet.addItem(in: sheet.categories[1].id, next: sheet.categories[1].items[0].id, before: false)
		sheet.apply(added.edit)
		sheet.apply(.setCells([CellKey([sheet.categories[0].items[0].id, added.item]): .number(4)]))
		let calculation = calculated(sheet)
		#expect(number(calculation.value(at: CellKey([sheet.categories[0].items[1].id, added.item]), in: sheet)) == 8)
	}
}

struct RecalculationTests {
	@Test func dataChangeRecalculatesOnlyDependentCells() {
		var sheet = makeSheet([("Line", ["A", "B", "C", "D"]), ("Month", ["Jan", "Feb"])], formulas: ["B = A * 2", "C = B + 1", "D = 7"])
		sheet.enter(["A": 1], at: "Jan")
		sheet.enter(["A": 2], at: "Feb")
		let calculation = calculated(sheet)
		#expect(calculation.evaluationCount == 6)

		let key = sheet.cell("A", "Jan")
		sheet.apply(.setCells([key: .number(5)]))
		calculation.recalculate(changed: [key], in: sheet)
		#expect(calculation.evaluationCount == 2)
		#expect(number(calculation.value(at: sheet.cell("C", "Jan"), in: sheet)) == 11)
		#expect(number(calculation.value(at: sheet.cell("C", "Feb"), in: sheet)) == 5)
	}

	@Test func dependencyOrderNotFormulaOrder() {
		var sheet = makeSheet([("Line", ["A", "B", "C"]), ("Month", ["Jan"])], formulas: ["C = B + 1", "B = A * 2"])
		sheet.enter(["A": 3], at: "Jan")
		let calculation = calculated(sheet)
		#expect(number(calculation.value(at: sheet.cell("C", "Jan"), in: sheet)) == 7)
		let key = sheet.cell("A", "Jan")
		sheet.apply(.setCells([key: .number(4)]))
		calculation.recalculate(changed: [key], in: sheet)
		#expect(number(calculation.value(at: sheet.cell("C", "Jan"), in: sheet)) == 9)
	}

	@Test func enteringOverACalculatedCellAndClearingIt() {
		var sheet = makeSheet([("Line", ["A", "B", "C"]), ("Month", ["Jan"])], formulas: ["B = A * 2", "C = B + 1"])
		sheet.enter(["A": 3], at: "Jan")
		let calculation = calculated(sheet)
		let key = sheet.cell("B", "Jan")
		sheet.apply(.setCells([key: .number(100)]))
		calculation.recalculate(changed: [key], in: sheet)
		#expect(number(calculation.value(at: sheet.cell("C", "Jan"), in: sheet)) == 101)
		sheet.apply(.setCells([key: nil]))
		calculation.recalculate(changed: [key], in: sheet)
		#expect(number(calculation.value(at: key, in: sheet)) == 6)
		#expect(number(calculation.value(at: sheet.cell("C", "Jan"), in: sheet)) == 7)
	}

	@Test func dataChangeDoesNotChangeStatus() {
		var sheet = makeSheet([("Line", ["A", "B"]), ("Month", ["Jan"])], formulas: ["B = 1 / A"])
		let calculation = calculated(sheet)
		#expect(calculation.checks[sheet.formulas[0].id]?.status == .checked)
		let key = sheet.cell("A", "Jan")
		sheet.apply(.setCells([key: .number(0)]))
		calculation.recalculate(changed: [key], in: sheet)
		#expect(calculation.checks[sheet.formulas[0].id]?.status == .checked)
		#expect(calculation.value(at: sheet.cell("B", "Jan"), in: sheet) == .error)
	}
}

struct FormulaTextTests {
	@Test func renamingAnItemRewritesOnlyItsName() throws {
		var sheet = makeSheet([("Line", ["Revenue", "Profit"]), ("Month", ["Jan"])], formulas: ["Profit = revenue * 1.20 // keep"])
		let revenue = sheet.categories[0].items[0].id
		let inverse = sheet.apply(.renameItem(sheet.categories[0].id, revenue, "Sales & Fees"))
		#expect(sheet.formulas[0].text == "Profit = 'Sales & Fees' * 1.20 // keep")
		sheet.apply(inverse)
		#expect(sheet.formulas[0].text == "Profit = Revenue * 1.20 // keep")
	}

	@Test func renamingACategoryRewritesItsName() {
		var sheet = makeSheet([("Line", ["Total"]), ("Month", ["Jan", "Feb"])], formulas: ["Total = SUM(Month)"])
		sheet.apply(.renameCategory(sheet.categories[1].id, "Period"))
		#expect(sheet.formulas[0].text == "Total = SUM(Period)")
	}

	@Test func deletedItemLeavesTheNameAndAnError() {
		var sheet = makeSheet([("Line", ["A", "B", "Costs"]), ("Month", ["Jan"])], formulas: ["B = Costs * 2"])
		sheet.apply(.removeItem(sheet.categories[0].id, sheet.categories[0].items[2].id))
		#expect(sheet.formulas[0].text == "B = Costs * 2")
		let calculation = calculated(sheet)
		#expect(calculation.checks[sheet.formulas[0].id]?.problem?.kind == .unknownName("Costs", suggestion: nil))
		#expect(calculation.value(at: sheet.cell("B", "Jan"), in: sheet) == nil)
	}

	@Test func spellingQuotesWhenNeeded() {
		#expect(Names.formulaSpelling("This Year") == "This Year")
		#expect(Names.formulaSpelling("Bill's Bikes") == "Bill's Bikes".replacingOccurrences(of: "'", with: "''").withApostrophes)
		#expect(Names.formulaSpelling("1993") == "'1993'")
		#expect(Names.formulaSpelling("T&C") == "'T&C'")
		#expect(Names.formulaSpelling("Payment(monthly)") == "'Payment(monthly)'")
		#expect(Names.formulaSpelling("Year-End") == "Year-End")
	}

	@Test func referenceTextOfSelections() throws {
		var worksheet = try makeCountryModel().worksheets[0]
		let travel = worksheet.named("Travel")
		let hours = worksheet.named("Hours")
		let planes = worksheet.item("Planes")
		#expect(worksheet.referenceText(for: .items(ItemSelection(category: hours.id, item: worksheet.item("Next Year")))) == "Next Year")
		#expect(worksheet.referenceText(for: .category(travel.id)) == "Travel")
		#expect(worksheet.referenceText(for: .cell(worksheet.cellKey(["Canada", "Planes", "This Year"]))) == "Canada:This Year:Planes")
		let range = ItemSelection(category: travel.id, items: [worksheet.item("Automobiles"), planes], active: planes)
		#expect(worksheet.referenceText(for: .items(range)) == "Planes .. Automobiles")
		var refined = ItemSelection(category: travel.id, item: planes)
		refined.refinements = [.init(category: hours.id, items: [worksheet.item("This Year")])]
		#expect(worksheet.referenceText(for: .items(refined)) == "This Year:Planes")
		let rectangle = Selection.cells(active: worksheet.cellKey(["Japan", "Trains", "Next Year"]), corner: worksheet.cellKey(["Canada", "Planes", "This Year"]))
		#expect(worksheet.referenceText(for: rectangle) == "Canada:This Year:Planes .. Japan:Next Year:Trains")
		worksheet.formulas = [Formula(text: "Next Year = " + worksheet.referenceText(for: rectangle)!)]
		#expect(check(worksheet.formulas[0].text, in: worksheet) == nil)
	}

	@Test func formulaListKeepsAnEmptyLastLine() {
		let sheet = makeSheet([("Line", ["A"]), ("Month", ["Jan"])])
		let list = sheet.formulasSettingText("A = 1", at: 0)
		#expect(list.map(\.text) == ["A = 1", ""])
	}
}

private extension String {
	var withApostrophes: String {
		"'" + self + "'"
	}
}
