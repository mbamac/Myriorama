// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation
import Testing
@testable import MyrioramaCore

/// Shown values of cells along one category, the other items fixed.
func values(_ calculation: Calculation, _ sheet: Worksheet, _ names: [String], at others: String...) -> [Double?] {
	names.map { number(calculation.value(at: sheet.cellKey([$0] + others), in: sheet)) }
}

/// Values rounded to whole numbers, for examples given that way.
func rounded(_ values: [Double?]) -> [Double?] {
	values.map { $0.map { $0.rounded() } }
}

/// Whether values match numbers given rounded to whole numbers, within one
/// unit of the last digit shown.
func matchesRounded(_ values: [Double?], _ expected: [Double]) -> Bool {
	values.count == expected.count && zip(values, expected).allSatisfy { value, expected in
		value.map { abs($0 - expected) <= 1 } ?? false
	}
}

/// Values rounded to `places` decimals.
func rounded(_ values: [Double?], places: Int) -> [Double?] {
	let scale = pow(10, Double(places))
	return values.map { $0.map { ($0 * scale).rounded() / scale } }
}

/// Calculates a model and returns its calculation.
func calculated(_ model: Model) -> Calculation {
	let calculation = Calculation()
	calculation.environment = testEnvironment()
	calculation.recalculateAll(model)
	return calculation
}

/// Checks one formula line of a worksheet of a model.
func check(_ text: String, sheet: Int, in model: Model) -> FormulaProblem.Kind? {
	switch FormulaParser.parse(text, context: FormulaContext(model: model, sheet: sheet, names: ModelNames(model))) {
	case nil, .success:
		nil
	case .failure(let problem):
		problem.kind
	}
}

struct RestrictedAndConstantFormulaTests {
	func discountSheet(withMarch: Bool) -> Worksheet {
		var formulas = ["Total Sales = Video Casettes + Compact Discs", "Discount = 4% //Discount for 1st quarter only", "Total Due = Total Sales - (Total Sales * Discount)"]
		if withMarch {
			formulas.append("In March, Discount = 3%")
		}
		var sheet = makeSheet([("Line", ["Video Casettes", "Compact Discs", "Total Sales", "Discount", "Total Due"]), ("Month", ["January", "February", "March", "April"])], formulas: formulas)
		let months = ["January", "February", "March", "April"]
		for (month, (video, discs)) in zip(months, zip([10.0, 15, 20, 25], [20.0, 30, 40, 45])) {
			sheet.enter(["Video Casettes": video, "Compact Discs": discs], at: month)
		}
		return sheet
	}

	@Test func restrictedFormulaOverridesTheGeneralOneOnlyInItsRegion() {
		let months = ["January", "February", "March", "April"]
		let sheet = discountSheet(withMarch: true)
		let calculation = calculated(sheet)
		#expect(calculation.checks.values.allSatisfy { $0.status == .checked })
		#expect(months.map { number(calculation.value(at: sheet.cell("Total Sales", $0), in: sheet)) } == [30, 45, 60, 70])
		#expect(rounded(months.map { number(calculation.value(at: sheet.cell("Discount", $0), in: sheet)) }, places: 4) == [0.04, 0.04, 0.03, 0.04])
		#expect(rounded(months.map { number(calculation.value(at: sheet.cell("Total Due", $0), in: sheet)) }, places: 2) == [28.80, 43.20, 58.20, 67.20])

		let without = discountSheet(withMarch: false)
		let general = calculated(without)
		#expect(rounded([number(general.value(at: without.cell("Total Due", "March"), in: without))], places: 2) == [57.60])
	}

	@Test func constantFormulaAndPaymentOfALoan() {
		var sheet = makeSheet([("Line", ["Principal", "Interest", "Term", "Payment"]), ("Loan", ["Loan1", "Loan2", "Loan3"])], formulas: ["Principal = 50000", "Payment = PMT(Principal, Interest/12, Term)"])
		for (loan, (interest, term)) in zip(["Loan1", "Loan2", "Loan3"], zip([0.085, 0.0875, 0.09], [30.0, 20, 15])) {
			sheet.enter(["Interest": interest, "Term": term], at: loan)
		}
		let calculation = calculated(sheet)
		#expect(calculation.checks.values.allSatisfy { $0.status == .checked })
		let loans = ["Loan1", "Loan2", "Loan3"]
		#expect(loans.map { number(calculation.value(at: sheet.cell("Principal", $0), in: sheet)) } == [50000, 50000, 50000])
		#expect(rounded(loans.map { number(calculation.value(at: sheet.cell("Payment", $0), in: sheet)) }, places: 2) == [1855.89, 2695.81, 3536.82])
	}

	@Test func paymentFunction() {
		#expect(rounded([number(value(of: "PMT(8000, .14/12, 36)"))], places: 2) == [273.42])
		#expect(value(of: "PMT(1000, 0, 12)") == .error)
		let sheet = makeSheet([("Line", ["A"]), ("Month", ["Jan"])])
		#expect(check("A = PMT(1, 2)", in: sheet) == .wrongArgumentCount(function: "PMT", count: 3))
	}
}

struct RecursiveFormulaTests {
	@Test func balanceCarriesOverFromThePreviousTransaction() {
		let transactions = ["1", "2", "3", "4", "5"]
		var sheet = makeSheet([("Line", ["Deposit", "Withdrawal", "Balance"]), ("XACT", transactions)], formulas: ["Balance:1 = Deposit:1", "Balance:XACT[THIS] = Balance:XACT[PREV] + Deposit:XACT[THIS] - Withdrawal:XACT[THIS]"])
		sheet.enter(["Deposit": 500], at: "1")
		sheet.enter(["Withdrawal": 25], at: "2")
		sheet.enter(["Withdrawal": 45], at: "3")
		sheet.enter(["Deposit": 75], at: "4")
		sheet.enter(["Withdrawal": 300], at: "5")
		let calculation = calculated(sheet)
		#expect(calculation.checks.values.allSatisfy { $0.status == .checked })
		#expect(transactions.map { number(calculation.value(at: sheet.cell("Balance", $0), in: sheet)) } == [500, 475, 430, 505, 205])
		// Positions are not a cycle; changing a deposit recalculates the rest.
		let key = sheet.cell("Deposit", "1")
		sheet.apply(.setCells([key: .number(600)]))
		calculation.recalculate(changed: [key], in: sheet)
		#expect(transactions.map { number(calculation.value(at: sheet.cell("Balance", $0), in: sheet)) } == [600, 575, 530, 605, 305])
		#expect(calculation.cycleWorksheets.isEmpty)
	}

	@Test func movingAverageOfThePreviousTwoYears() {
		let years = ["Y1", "Y2", "Y3", "Y4", "Y5", "Y6"]
		var sheet = makeSheet([("STORES", ["Westfield", "Cranford", "Garwood"]), ("YEARS", years)], formulas: ["STORES:YEARS[THIS] = ((STORES:YEARS[PREV] + STORES:YEARS[PREV - 1])/2)*1.15"])
		let data: [(String, Double, Double)] = [("Westfield", 218000, 235000), ("Cranford", 89000, 107000), ("Garwood", 111000, 153000)]
		for (store, first, second) in data {
			sheet.enter(["Y1": first, "Y2": second], at: store)
		}
		let calculation = calculated(sheet)
		#expect(calculation.checks.values.allSatisfy { $0.status == .checked })
		let expected: [String: [Double]] = [
			"Westfield": [260475, 284898, 313590, 344130],
			"Cranford": [112700, 126328, 137441, 151667],
			"Garwood": [151800, 175260, 188060, 208909],
		]
		for (store, numbers) in expected {
			let found = values(calculation, sheet, Array(years.dropFirst(2)), at: store)
			#expect(matchesRounded(found, numbers), "\(store): \(found)")
		}
	}

	@Test func recursionGoesBackwardFromAnEnteredValue() {
		let years = ["Y1", "Y2", "Y3", "Y4", "Y5"]
		var sheet = makeSheet([("Year", years), ("Measure", ["Population"])], formulas: ["Population:Year[THIS] = Population:Year[NEXT] * 1/1.25"])
		sheet.enter(["Y5": 400], at: "Population")
		let calculation = calculated(sheet)
		#expect(rounded(values(calculation, sheet, ["Y4", "Y3", "Y2", "Y1"], at: "Population"), places: 2) == [320, 256, 204.8, 163.84])
	}

	@Test func longChainOfPositionsIsComputedWithoutDeepRecursion() {
		let count = 20000
		let names = (1...count).map { "P\($0)" }
		var sheet = makeSheet([("Line", ["Value"]), ("Period", names)], formulas: ["Value:Period[THIS] = Value:Period[PREV] + 1"])
		sheet.enter(["P1": 1], at: "Value")
		let calculation = calculated(sheet)
		#expect(number(calculation.value(at: sheet.cell("Value", "P\(count)"), in: sheet)) == Double(count))
	}

	@Test func aPositionWordInBracketsComesBeforeAnItemOfThatName() {
		var sheet = makeSheet([("Line", ["Value", "This"]), ("Period", ["P1", "P2", "P3"])], formulas: ["Value:Period[THIS] = Value:Period[prev] + 1", "This = 5"])
		sheet.enter(["P1": 1], at: "Value")
		let calculation = calculated(sheet)
		#expect(calculation.checks[sheet.formulas[0].id]?.status == .checked)
		#expect(values(calculation, sheet, ["P1", "P2", "P3"], at: "Value") == [1, 2, 3])
		// Outside the brackets the name is the item.
		#expect(values(calculation, sheet, ["P1", "P2", "P3"], at: "This") == [5, 5, 5])
	}

	@Test func aPositionWordInBracketsIsReadWithSpacesOffsetsAndAnyCase() {
		var sheet = makeSheet([("Line", ["Value", "This", "First"]), ("Period", ["P1", "P2", "P3"])], formulas: ["Value:Period[ this ] = Value:Period[Prev - 1] + Value:Period[first+1]"])
		sheet.enter(["P1": 1, "P2": 1, "P3": 1], at: "Value")
		let calculation = calculated(sheet)
		#expect(calculation.checks[sheet.formulas[0].id]?.status == .checked)
	}

	@Test func aLongerWordInBracketsIsNotAPositionWord() {
		let model = Model(worksheets: [makeSheet([("Line", ["Value", "This"]), ("Period", ["P1", "P2"])], formulas: [])])
		#expect(check("Value:Period[THISX] = 1", sheet: 0, in: model) == .cannotUseHere("THISX"))
		#expect(check("Value:Period[THIS] = Value:Period[Previous]", sheet: 0, in: model) == .cannotUseHere("Previous"))
		#expect(check("Value:Period[THIS] = Value:Period[This1]", sheet: 0, in: model) == .cannotUseHere("This1"))
	}

	/// After `[` only a number or a position word may stand.
	@Test func aNameInBracketsIsNotAPosition() {
		let model = Model(worksheets: [makeSheet([("Line", ["Value", "This"]), ("Period", ["P1", "P2"])], formulas: [])])
		#expect(check("Value:Period[THIS] = Value:Period[Value]", sheet: 0, in: model) == .cannotUseHere("Value"))
		#expect(check("Value:Period[THIS] = Value:Period[PREV", sheet: 0, in: model) == .missingClosingBracket)
	}

	@Test func aGroupOrCategoryNamedLikeAPositionWordDoesNotHideIt() throws {
		var sheet = makeSheet([("Line", ["Value"]), ("This", ["P1", "P2", "P3"])], formulas: ["Value:This[THIS] = Value:This[PREV] + 1"])
		sheet.enter(["P1": 1], at: "Value")
		let calculation = calculated(sheet)
		#expect(calculation.checks[sheet.formulas[0].id]?.status == .checked)
		#expect(values(calculation, sheet, ["P1", "P2", "P3"], at: "Value") == [1, 2, 3])
	}

	@Test func renamingAnItemNamedLikeAPositionWordKeepsThePositions() throws {
		var sheet = makeSheet([("Line", ["Value", "This"]), ("Period", ["P1", "P2"])], formulas: ["Value:Period[THIS] = This + Value:Period[PREV]"])
		let line = try #require(sheet.categories.first { $0.name == "Line" })
		let item = try #require(line.items.first { $0.name == "This" })
		sheet.apply(try #require(try sheet.renameItem(item.id, in: line.id, to: "Extra")))
		#expect(sheet.formulas[0].text == "Value:Period[THIS] = Extra + Value:Period[PREV]")
	}

	@Test func positionNumbersAndPositionsOutOfRange() {
		var sheet = makeSheet([("Line", ["A", "B", "C"]), ("Month", ["Jan", "Feb"])], formulas: ["A = B:Month[2]", "C = B:Month[5]", "C:Month[3] = 1"])
		sheet.enter(["B": 7], at: "Feb")
		let calculation = calculated(sheet)
		#expect(values(calculation, sheet, ["Jan", "Feb"], at: "A") == [7, 7])
		#expect(calculation.value(at: sheet.cell("C", "Jan"), in: sheet) == nil)
		#expect(calculation.checks[sheet.formulas[1].id]?.status == .checked)
		#expect(calculation.checks[sheet.formulas[2].id]?.status == .mismatch)
	}

	@Test func positionWordsInAGroupCountItsLeaves() throws {
		var sheet = try makeKellySheet()
		sheet.apply(.setFormulas(sheet.formulasSettingText("Sales:Jan[THIS] = Sales:Jan[PREV] + 1", at: sheet.formulas.count - 1)))
		let calculation = calculated(sheet)
		// Toronto and Edmonton have entered values; the group's summary is
		// its third leaf, computed by the later formula from the second.
		#expect(sheet.shown(calculation, sheet.itemID("Kelly.Jan.Total", in: "Accounts"), sheet.item("Sales")) == 201)
	}

	@Test func ungroupingLeavesPositionsInTheGroupAsAnError() throws {
		var sheet = makeSheet([("Accounts", ["Toronto", "Edmonton", "Ottawa"]), ("Period", ["Sales"])], formulas: ["Sales:Jan[THIS] = 1", "Edmonton = SUM(Jan .. Feb)", "Ottawa = SUM(Feb .. Jan)"])
		_ = try sheet.group(["Toronto", "Edmonton"], in: "Accounts", as: "Jan")
		_ = try sheet.group(["Ottawa"], in: "Accounts", as: "Feb")
		sheet.apply(try sheet.ungroup([sheet.groupID("Jan", in: "Accounts")], in: sheet.named("Accounts").id))
		#expect(sheet.formulaTexts == ["Sales:Jan[THIS] = 1", "Edmonton = SUM(Toronto .. Feb)", "Ottawa = SUM(Feb .. Edmonton)"])
		let calculation = calculated(sheet)
		let line = try #require(sheet.formulas.first { $0.text == "Sales:Jan[THIS] = 1" })
		#expect(calculation.checks[line.id]?.status == .error)
	}
}

struct PositionWordRuleTests {
	let model: Model = {
		let first = makeSheet([("Line", ["A", "B"]), ("Region", ["East", "West"]), ("Month", ["Jan", "Feb"])])
		var second = makeSheet([("Line", ["X"]), ("Month", ["Jan", "Feb"])])
		second.name = "Sheet2"
		return Model(worksheets: [first, second])
	}()

	@Test func refusedPositionWordsHaveMessages() {
		#expect(check("In Month[THIS], A = 1", sheet: 0, in: model) == .positionAfterIn)
		#expect(check("A:Month[THIS] = B:Region[PREV]", sheet: 0, in: model) == .positionCategories)
		#expect(check("A:Month[PREV] = 1", sheet: 0, in: model) == .positionOnLeft)
		#expect(check("A = Sheet2::X:Month[PREV]", sheet: 0, in: model) == .positionWithOtherWorksheet)
		#expect(check("A = Jan[1]", sheet: 0, in: model) == .cannotUseHere("["))
		#expect(check("A = B:Month[PREV] .. B:Month[THIS]", sheet: 0, in: model) == .cannotUseHere("PREV"))
		#expect(check("A:Month[THIS] = B:Month[PREV] + B:Month[NEXT]", sheet: 0, in: model) == .previousAndNext)
		#expect(check("In Month[2], A = 1", sheet: 0, in: model) == nil)
		#expect(check("A:Month[1] = B:Month[LAST]", sheet: 0, in: model) == nil)
	}
}

struct OverlapTests {
	func netSheet() -> Worksheet {
		var sheet = makeSheet([("Line", ["Revenue", "Expenses", "Net", "Net%Rev"]), ("Month", ["Jan", "Feb", "Mar", "Q1"])], formulas: ["Net = Revenue - Expenses", "Net%Rev = Net / Revenue", "Q1 = SUM(Jan .. Mar)"])
		sheet.enter(["Jan": 100, "Feb": 200, "Mar": 320], at: "Revenue")
		sheet.enter(["Jan": 100, "Feb": 100, "Mar": 100], at: "Expenses")
		return sheet
	}

	@Test func higherNumberDecidesAndMovingAFormulaChangesTheResult() throws {
		var sheet = netSheet()
		var calculation = calculated(sheet)
		#expect(rounded(values(calculation, sheet, ["Jan", "Feb", "Mar"], at: "Net%Rev"), places: 4) == [0, 0.5, 0.6875])
		#expect(values(calculation, sheet, ["Revenue", "Expenses", "Net"], at: "Q1") == [620, 300, 320])
		#expect(rounded([number(calculation.value(at: sheet.cell("Net%Rev", "Q1"), in: sheet))], places: 3) == [1.188])
		let ids = sheet.formulas.map(\.id)
		#expect(calculation.overlaps[ids[2]] == FormulaOverlap(overlaps: [ids[0], ids[1]], overlappedBy: []))
		#expect(calculation.overlaps[ids[1]] == FormulaOverlap(overlaps: [], overlappedBy: [ids[2]]))

		sheet.apply(.setFormulas(try #require(sheet.formulasMoving(ids[1], to: 2))))
		#expect(sheet.formulaTexts == ["Net = Revenue - Expenses", "Q1 = SUM(Jan .. Mar)", "Net%Rev = Net / Revenue"])
		#expect(sheet.formulas.last?.text == "")
		calculation = calculated(sheet)
		#expect(rounded([number(calculation.value(at: sheet.cell("Net%Rev", "Q1"), in: sheet))], places: 3) == [0.516])
	}

	@Test func enteredValueCoversAResultAndClearingBringsItBack() throws {
		var sheet = makeSheet([("Line", ["Revenue", "Cost of Goods", "COG%Rev"]), ("Month", ["Jan", "Feb", "Mar"])], formulas: ["Cost of Goods = Revenue * .75", "COG%Rev = Cost of Goods / Revenue"])
		sheet.enter(["Jan": 100, "Feb": 200, "Mar": 320], at: "Revenue")
		let calculation = calculated(sheet)
		#expect(values(calculation, sheet, ["Jan", "Feb", "Mar"], at: "Cost of Goods") == [75, 150, 240])
		let key = sheet.cell("Cost of Goods", "Mar")
		sheet.apply(.setCells([key: .number(200)]))
		calculation.recalculate(changed: [key], in: sheet)
		#expect(values(calculation, sheet, ["Mar"], at: "COG%Rev") == [0.625])
		#expect(calculation.enteredOverResults(of: sheet.formulas[0].id, in: sheet) == [key])
		#expect(calculation.mark(of: key, in: sheet, for: sheet.formulas[0].id) == .covered)
		#expect(calculation.mark(of: sheet.cell("Cost of Goods", "Jan"), in: sheet, for: sheet.formulas[0].id) == .computes)
		#expect(calculation.mark(of: sheet.cell("Revenue", "Jan"), in: sheet, for: sheet.formulas[0].id) == nil)

		let calculated: (CellKey) -> Bool = { calculation.formula(computing: $0, in: sheet) != nil || sheet.cells[$0] != nil }
		let cleared = try #require(sheet.clear([key], mode: .dataOnly, calculated: calculated))
		sheet.apply(cleared)
		calculation.recalculate(changed: [key], in: sheet)
		#expect(values(calculation, sheet, ["Mar"], at: "Cost of Goods") == [240])

		let overlaid = try #require(sheet.clear([key, sheet.cell("Revenue", "Jan")], mode: .dataAndCalculatedValues) { calculation.formula(computing: $0, in: sheet) != nil })
		sheet.apply(overlaid)
		calculation.recalculate(changed: [key, sheet.cell("Revenue", "Jan")], in: sheet)
		#expect(calculation.value(at: key, in: sheet) == .blank)
		#expect(calculation.value(at: sheet.cell("Revenue", "Jan"), in: sheet) == nil)
		#expect(calculation.value(at: sheet.cell("COG%Rev", "Mar"), in: sheet) == .number(0))
	}
}

struct PriorityTests {
	/// The travel example after grouping France and Germany as Europe with
	/// a total; formula 1 `Next Year`, formula 2 the total.
	func europeSheet() throws -> Worksheet {
		var worksheet = try makeCountryModel().worksheets[0]
		worksheet.apply(.setFormulas(worksheet.formulasSettingText("Next Year = This Year * 1.2", at: 0)))
		_ = try worksheet.group(["France", "Germany"], in: "Country", as: "Europe")
		_ = try worksheet.addSummary(.total, to: "Europe", in: "Country")
		return worksheet
	}

	@Test func movingTheTotalFirstKeepsValuesAndHandsTheCellsToNextYear() throws {
		var sheet = try europeSheet()
		let total = sheet.itemID("Europe.Total", in: "Country")
		let ids = sheet.formulas.map(\.id)
		var calculation = calculated(sheet)
		#expect(calculation.overlaps[ids[1]] == FormulaOverlap(overlaps: [ids[0]], overlappedBy: []))
		let cell = { (travel: String) in CellKey([sheet.item(travel), sheet.item("Next Year"), total]) }
		#expect(calculation.formula(computing: cell("Planes"), in: sheet) == ids[1])

		sheet.apply(.setFormulas(try #require(sheet.formulasMoving(ids[1], to: 0))))
		#expect(sheet.formulaTexts == ["Europe.Total = GROUPSUM(Europe)", "Next Year = This Year * 1.2"])
		calculation = calculated(sheet)
		for (travel, expected) in [("Planes", 894.0), ("Trains", 1068), ("Automobiles", 642)] {
			#expect(rounded([number(calculation.value(at: cell(travel), in: sheet))], places: 6) == [expected], "\(travel)")
			#expect(calculation.mark(of: cell(travel), in: sheet, for: ids[1]) == .covered)
			#expect(calculation.formula(computing: cell(travel), in: sheet) == ids[0])
		}
	}

	@Test func enteredValueTellsWhichFormulaWins() throws {
		var sheet = try europeSheet()
		let total = sheet.itemID("Europe.Total", in: "Country")
		let ids = sheet.formulas.map(\.id)
		sheet.apply(.setCells([CellKey([sheet.item("Planes"), sheet.item("Next Year"), sheet.item("France")]): .number(1000)]))
		let target = CellKey([sheet.item("Planes"), sheet.item("Next Year"), total])
		#expect(number(calculated(sheet).value(at: target, in: sheet)) == 1510)
		sheet.apply(.setFormulas(try #require(sheet.formulasMoving(ids[1], to: 0))))
		#expect(rounded([number(calculated(sheet).value(at: target, in: sheet))], places: 6) == [894])
	}
}

struct CycleTests {
	func commissionSheet() -> Worksheet {
		var sheet = makeSheet([("Line", ["Sales", "Cost", "Gross", "Commission", "Net"]), ("Quarter", ["Q1", "Q2"])], formulas: ["Gross = Sales - Cost", "Commission = .25 * Net", "Net = Gross - Commission"])
		sheet.enter(["Sales": 10000, "Cost": 7500], at: "Q1")
		sheet.enter(["Sales": 100000, "Cost": 80000], at: "Q2")
		return sheet
	}

	@Test func iterationsConvergeOnTheCommission() {
		let sheet = commissionSheet()
		let calculation = calculated(Model(worksheets: [sheet], settings: ModelSettings(iterations: 50)))
		#expect(rounded(values(calculation, sheet, ["Q1", "Q2"], at: "Commission"), places: 2) == [500, 4000])
		#expect(rounded(values(calculation, sheet, ["Q1", "Q2"], at: "Net"), places: 2) == [2000, 16000])
		#expect(values(calculation, sheet, ["Q1", "Q2"], at: "Gross") == [2500, 20000])
		#expect(calculation.checks[sheet.formulas[1].id]?.status == .circular)
		#expect(calculation.checks[sheet.formulas[2].id]?.status == .circular)
		#expect(calculation.checks[sheet.formulas[0].id]?.status == .checked)
		#expect(calculation.cycleWorksheets == [sheet.id])
	}

	@Test func eachRecalculationMakesTheGivenNumberOfPasses() {
		let sheet = commissionSheet()
		let model = Model(worksheets: [sheet])
		let calculation = calculated(model)
		// One pass from blank cells.
		#expect(values(calculation, sheet, ["Q1"], at: "Commission") == [0])
		#expect(values(calculation, sheet, ["Q1"], at: "Net") == [2500])
		// The next recalculation goes on from the previous results.
		calculation.recalculateAll(model)
		#expect(values(calculation, sheet, ["Q1"], at: "Commission") == [625])
		#expect(values(calculation, sheet, ["Q1"], at: "Net") == [2500])
	}

	@Test func cellsDependingOnACycleSeeItsLastPass() {
		var sheet = makeSheet([("Line", ["A", "B", "C"]), ("Month", ["Jan"])], formulas: ["A = B + 1", "B = A + 1", "C = A * 10"])
		sheet.enter([:], at: "Jan")
		let calculation = calculated(Model(worksheets: [sheet], settings: ModelSettings(iterations: 3)))
		// Passes from blank: (1, 1), (2, 2), (3, 3).
		#expect(values(calculation, sheet, ["A", "B", "C"], at: "Jan") == [3, 3, 30])
		#expect(calculation.checks[sheet.formulas[2].id]?.status == .checked)
	}

	@Test func cycleAcrossWorksheetsIsIteratedWhole() {
		var first = makeSheet([("Line", ["A"]), ("Month", ["Jan"])], formulas: ["A = Second::B + 1"])
		first.name = "First"
		var second = makeSheet([("Line", ["B"]), ("Month", ["Jan"])], formulas: ["B = First::A + 1"])
		second.name = "Second"
		let model = Model(worksheets: [first, second], settings: ModelSettings(iterations: 2))
		let calculation = calculated(model)
		#expect(values(calculation, first, ["A"], at: "Jan") == [2])
		#expect(values(calculation, second, ["B"], at: "Jan") == [2])
		#expect(calculation.cycleWorksheets == [first.id, second.id])
	}
}

struct IntersheetTests {
	func model() -> Model {
		var marketing = makeSheet([("Expense", ["Salaries", "Benefits"]), ("Type", ["Actual"])])
		marketing.name = "Marketing Sheet"
		marketing.enter(["Salaries": 88000, "Benefits": 47000], at: "Actual")
		var sales = makeSheet([("Expense", ["Salaries", "Benefits"]), ("Type", ["Actual"])])
		sales.name = "Sales Sheet"
		sales.enter(["Salaries": 135000, "Benefits": 57000], at: "Actual")
		var variance = makeSheet([("Expense", ["Salaries", "Benefits"]), ("Type", ["Planned", "Actual", "Variance"]), ("Dept", ["Marketing", "Sales"])], formulas: [
			"Planned:Salaries:Marketing = 100000",
			"Planned:Salaries:Sales = 150000",
			"Benefits:Planned = Salaries:Planned * .5",
			"Actual:Marketing = Marketing Sheet::Actual",
			"Actual:Sales = Sales Sheet::Actual",
			"Variance = Actual - Planned",
		])
		variance.name = "Variance"
		return Model(worksheets: [marketing, sales, variance])
	}

	@Test func categoriesOfAnotherWorksheetMatchByName() {
		let model = model()
		let variance = model.worksheets[2]
		let calculation = calculated(model)
		#expect(variance.formulas.dropLast().allSatisfy { calculation.checks[$0.id]?.status == .checked })
		#expect(values(calculation, variance, ["Salaries", "Benefits"], at: "Variance", "Marketing") == [-12000, -3000])
		#expect(values(calculation, variance, ["Salaries", "Benefits"], at: "Variance", "Sales") == [-15000, -18000])
	}

	@Test func categoryWithoutCounterpartGivesItsFirstItemAndMismatch() throws {
		var model = model()
		let marketing = model.worksheets[0]
		model.apply(.worksheet(marketing.id, try #require(try marketing.renameCategory(marketing.named("Expense").id, to: "Lines"))))
		let variance = model.worksheets[2]
		#expect(variance.formulas[3].text == "Actual:Marketing = Marketing Sheet::Actual")
		let calculation = calculated(model)
		#expect(calculation.checks[variance.formulas[3].id]?.status == .mismatch)
		#expect(calculation.checks[variance.formulas[4].id]?.status == .checked)
		#expect(values(calculation, variance, ["Salaries", "Benefits"], at: "Actual", "Marketing") == [88000, 88000])
	}

	@Test func renamesRewriteReferencesThroughWorksheets() throws {
		var model = model()
		let marketing = model.worksheets[0]
		// The own `Actual` of Variance stays; the one after `::` changes.
		model.apply(.worksheet(marketing.id, try #require(try marketing.renameItem(marketing.item("Actual"), in: marketing.named("Type").id, to: "Real"))))
		#expect(model.worksheets[2].formulas[3].text == "Actual:Marketing = Marketing Sheet::Real")
		#expect(model.worksheets[2].formulas[4].text == "Actual:Sales = Sales Sheet::Actual")
		let inverse = model.apply(try #require(try model.renameWorksheet(marketing.id, to: "Ad Costs")))
		#expect(model.worksheets[2].formulas[3].text == "Actual:Marketing = Ad Costs::Real")
		model.apply(inverse)
		#expect(model.worksheets[2].formulas[3].text == "Actual:Marketing = Marketing Sheet::Real")
		#expect(throws: NameError.inUse("sales sheet")) {
			try model.renameWorksheet(marketing.id, to: "sales sheet")
		}
		let calculation = calculated(model)
		#expect(values(calculation, model.worksheets[2], ["Salaries"], at: "Variance", "Marketing") == [-12000])
	}

	@Test func aHyphenatedWorksheetNameIsReadBackBare() throws {
		var model = model()
		let marketing = model.worksheets[0]
		model.apply(try #require(try model.renameWorksheet(marketing.id, to: "Ad-Costs")))
		#expect(model.worksheets[2].formulas[3].text == "Actual:Marketing = Ad-Costs::Actual")
		let calculation = calculated(model)
		#expect(calculation.checks[model.worksheets[2].formulas[3].id]?.status == .checked)
		#expect(values(calculation, model.worksheets[2], ["Salaries"], at: "Variance", "Marketing") == [-12000])
	}

	@Test func deletedWorksheetLeavesAnError() {
		var model = model()
		model.apply(.removeWorksheet(model.worksheets[0].id))
		let variance = model.worksheets[1]
		let calculation = calculated(model)
		#expect(calculation.checks[variance.formulas[3].id]?.problem?.kind == .unknownName("Marketing Sheet", suggestion: nil))
	}

	@Test func dataChangeInAnotherWorksheetRecalculatesDependents() {
		var model = model()
		let calculation = calculated(model)
		let marketing = model.worksheets[0]
		let key = marketing.cell("Salaries", "Actual")
		model.apply(.worksheet(marketing.id, .setCells([key: .number(90000)])))
		calculation.recalculate(changed: [marketing.id: [key]], in: model)
		#expect(values(calculation, model.worksheets[2], ["Salaries"], at: "Variance", "Marketing") == [-10000])
	}

	@Test func newWorksheetTakesTheNextFreeName() {
		var model = Model.makeNew()
		let added = model.addWorksheet()
		model.apply(added.edit)
		#expect(model.worksheets.map(\.name) == ["Worksheet1", "Worksheet2"])
		#expect(model.worksheet(added.worksheet)?.categories.count == 2)
	}
}

struct LoanTableTests {
	@Test func paymentTableMatchesEveryCell() {
		let rates = ["Principal"] + (1...9).map { "Rate\($0)" }
		let amounts = (1...5).map { "Amount\($0)" }
		let sheet = makeSheet([("Rates", rates), ("Loans", ["Interest"] + amounts)], formulas: [
			"Interest:Rate1 = 8%",
			"In Interest:Rate2 .. Interest:Rate9, Interest:Rates[THIS] = Interest:Rates[PREV] + 0.25%",
			"Principal:Amount1 = 200000",
			"In Principal:Amount2 .. Principal:Amount5, Principal:Loans[THIS] = Principal:Loans[PREV] + 10000",
			"Rate1:Amount1 .. Rate9:Amount5 = PMT(Principal:Amount1 .. Principal:Amount5, (Interest:Rate1 .. Interest:Rate9) / 12, 30 * 12)",
		])
		let calculation = calculated(sheet)
		#expect(sheet.formulas.dropLast().allSatisfy { calculation.checks[$0.id]?.status == .checked })
		let expected: [[Double]] = [
			[1468, 1541, 1614, 1688, 1761],
			[1503, 1578, 1653, 1728, 1803],
			[1538, 1615, 1692, 1769, 1845],
			[1573, 1652, 1731, 1809, 1888],
			[1609, 1690, 1770, 1851, 1931],
			[1645, 1728, 1810, 1892, 1974],
			[1682, 1766, 1850, 1934, 2018],
			[1718, 1804, 1890, 1976, 2062],
			[1755, 1843, 1931, 2018, 2106],
		]
		for (row, numbers) in expected.enumerated() {
			#expect(rounded(values(calculation, sheet, amounts, at: "Rate\(row + 1)")) == numbers, "Rate\(row + 1)")
		}
	}
}

struct GrammarAcceptanceTests {
	let model: Model = {
		var first = makeSheet([("Line", ["Bill's Bikes", "Total", "1993", "1994", "1995", "Net%Rev", "Net", "Revenue", "Discount", "x", "a", "b", "c", "Balance"]), ("Month", ["March", "June"]), ("XACT", ["T1", "T2"])])
		first.name = "Sheet1"
		var second = makeSheet([("Line", ["B"]), ("Month", ["March", "June"])])
		second.name = "Sheet2"
		return Model(worksheets: [first, second])
	}()

	@Test(arguments: [
		"'Bill''s Bikes' = 1",
		"Total = SUM(:1993 .. :1995)",
		"Total = SUM('1993' .. '1995')",
		"Net%Rev = Net / Revenue",
		"Discount = 4%",
		"x = @SUM(a, b; c)",
		"In March, Discount = 3%",
		"Balance:XACT[THIS] = Balance:XACT[PREV] + 1",
		"x = Sheet2::B",
		"x = Total-Sheet2::B",
		"x = Total // comment",
	])
	func acceptedLines(_ text: String) {
		#expect(check(text, sheet: 0, in: model) == nil, "\(text)")
	}

	@Test func refusedLines() {
		#expect(check("x = (Total", sheet: 0, in: model) == .missingClosingParenthesis)
		#expect(check("x = FOO(1)", sheet: 0, in: model) == .unknownFunction("FOO"))
		#expect(check("x = March:June", sheet: 0, in: model) == .sameCategory("March", "June", category: "Month"))
		#expect(check("Balance:XACT[THIS] = (Balance:XACT[PREV] + Balance:XACT[NEXT])/2", sheet: 0, in: model) == .previousAndNext)
		#expect(check("x = Retail::SUM(Total)", sheet: 0, in: model) == .functionAfterWorksheet)
		#expect(check("x = Sheet3::B", sheet: 0, in: model) == .unknownName("Sheet3", suggestion: nil))
		#expect(check("Sheet2::B = 1", sheet: 0, in: model) == .leftSideNotReference)
	}

	@Test func otherWorksheetValueIsRead() {
		var model = model
		model.worksheets[1].enter(["March": 5, "June": 6], at: "B")
		model.worksheets[0].apply(.setFormulas(model.worksheets[0].formulasSettingText("x = Sheet2::B", at: 0)))
		let calculation = calculated(model)
		#expect(values(calculation, model.worksheets[0], ["March", "June"], at: "x", "T1") == [5, 6])
	}
}

struct UncheckedFormulaTests {
	@Test func uncheckedFormulaIsNotCalculatedUntilChecked() throws {
		var sheet = makeSheet([("Line", ["A", "B"]), ("Month", ["Jan"])])
		sheet.enter(["A": 2], at: "Jan")
		sheet.apply(.setFormulas([Formula(text: "B = A * 2", isUnchecked: true), Formula(text: "")]))
		var calculation = calculated(sheet)
		#expect(calculation.checks[sheet.formulas[0].id]?.status == .unchecked)
		#expect(calculation.value(at: sheet.cell("B", "Jan"), in: sheet) == nil)
		sheet.apply(.setFormulas(try #require(sheet.formulasChecking([]))))
		calculation = calculated(sheet)
		#expect(values(calculation, sheet, ["B"], at: "Jan") == [4])
		#expect(sheet.formulasChecking([]) == nil)
	}

	@Test func recheckKeepsResultsUntilRecalculated() {
		var sheet = makeSheet([("Line", ["A", "B", "C"]), ("Month", ["Jan"])], formulas: ["B = A * 2"])
		sheet.enter(["A": 2], at: "Jan")
		let calculation = calculated(sheet)
		sheet.apply(.setFormulas(sheet.formulasSettingText("C = A + 1", at: 1)))
		sheet.apply(.setCells([sheet.cell("A", "Jan"): .number(5)]))
		let model = Model(worksheets: [sheet])
		calculation.recheck(model)
		#expect(values(calculation, sheet, ["A", "B"], at: "Jan") == [5, 4])
		#expect(calculation.value(at: sheet.cell("C", "Jan"), in: sheet) == nil)
		#expect(calculation.checks[sheet.formulas[1].id]?.status == .checked)
		calculation.recalculateAll(model)
		#expect(values(calculation, sheet, ["B", "C"], at: "Jan") == [10, 6])
	}
}

struct ModelSettingsFileTests {
	@Test func settingsAndWorksheetsSurviveTheFile() throws {
		var model = Model.makeNew(settings: ModelSettings(recalculation: .manual, iterations: 50, autoCheckFormulas: false, inlineFormulaErrors: false, overlapInfo: .audit, autoMarkCalculatedCells: false))
		model.apply(model.addWorksheet().edit)
		model.worksheets[0].formulas[0].isUnchecked = true
		model.worksheets[0].formulas[0].text = "Item A1 = 1"
		model.worksheets[1].cells[CellKey([model.worksheets[1].categories[0].items[0].id, model.worksheets[1].categories[1].items[0].id])] = .blank
		let read = try FileFormat.decode(try FileFormat.encode(model))
		#expect(read == model)
	}

	@Test func fileWithoutSettingsGetsDefaults() throws {
		let data = try FileFormat.encode(Model.makeNew())
		var json = try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
		json["settings"] = nil
		let read = try FileFormat.decode(try JSONSerialization.data(withJSONObject: json))
		#expect(read.settings == ModelSettings())
	}
}
