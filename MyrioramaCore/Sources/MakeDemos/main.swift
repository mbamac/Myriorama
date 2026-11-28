// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation
import MyrioramaCore

// Builds the demonstration model of each stage through the same operations
// the program uses, so the files can be made again after a change of the
// file format: `swift run make-demos <directory>`.

enum DemoError: Error, CustomStringConvertible {
	case usage
	case refused(String)

	var description: String {
		switch self {
		case .usage:
			"usage: make-demos <directory> [<sample file>]"
		case .refused(let what):
			"refused: \(what)"
		}
	}
}

/// A worksheet under construction, with lookups by name.
struct Builder {
	var worksheet: Worksheet

	init(worksheet: Worksheet) {
		self.worksheet = worksheet
	}

	init(name: String, rows: (String, [String]), columns: (String, [String])) {
		self.init(name: name, categories: [rows, columns])
	}

	/// Categories in creation order: the first in the rows, the second in
	/// the columns, the rest in the rows inside the first.
	init(name: String, categories: [(String, [String])]) {
		let built = categories.enumerated().map { index, entry in
			let letter = Names.letter(at: index)
			return ItemCategory(name: entry.0, letter: letter, nextNumber: entry.1.count + 1, items: entry.1.map { Item(name: $0) })
		}
		let view = SheetView(name: Names.defaultViewName(number: 1), rows: [built[0].id] + built.dropFirst(2).map(\.id), columns: [built[1].id])
		worksheet = Worksheet(name: name, categories: built, formulas: [Formula(text: "")], views: [view])
	}

	/// Enters a number in the cell named by one item of every category.
	mutating func enterCell(_ names: [String], _ value: Double) {
		let key = CellKey(worksheet.categories.map { category in
			category.items.first { item in names.contains(item.name) }!.id
		})
		worksheet.apply(.setCells([key: .number(value)]))
	}

	/// Enters a text in the cell named by one item of every category.
	mutating func enterText(_ names: [String], _ text: String) {
		let key = CellKey(worksheet.categories.map { category in
			category.items.first { item in names.contains(item.name) }!.id
		})
		worksheet.apply(.setCells([key: .text(text)]))
	}

	func category(_ name: String) -> ItemCategory {
		worksheet.categories.first { $0.name == name }!
	}

	/// A member by its path of names, outermost group first.
	func member(_ path: String, in categoryName: String) -> Member {
		let category = category(categoryName)
		var parent: GroupID?
		var result: Member?
		for name in path.split(separator: ".").map(String.init) {
			if let group = category.groups.first(where: { $0.parent == parent && $0.name == name }) {
				result = .group(group.id)
				parent = group.id
			} else {
				result = .item(category.items.first { $0.group == parent && $0.name == name }!.id)
			}
		}
		return result!
	}

	func group(_ path: String, in categoryName: String) -> GroupID {
		guard case .group(let id) = member(path, in: categoryName) else {
			fatalError("\(path) is not a group")
		}
		return id
	}

	func item(_ path: String, in categoryName: String) -> ItemID {
		guard case .item(let id) = member(path, in: categoryName) else {
			fatalError("\(path) is not an item")
		}
		return id
	}

	mutating func makeGroup(_ paths: [String], in categoryName: String, named name: String) throws {
		var items: [ItemID] = []
		var groups: [GroupID] = []
		for path in paths {
			switch member(path, in: categoryName) {
			case .item(let id):
				items.append(id)
			case .group(let id):
				groups.append(id)
			}
		}
		let categoryID = category(categoryName).id
		let created = try worksheet.createGroup(items: items, groups: groups, in: categoryID)
		worksheet.apply(created.edit)
		guard let rename = try worksheet.renameGroup(created.group, in: categoryID, to: name) else {
			throw DemoError.refused("group name \(name)")
		}
		worksheet.apply(rename)
	}

	mutating func addSummary(_ kind: SummaryKind, to path: String, in categoryName: String) throws {
		let added = try worksheet.addGroupSummary(kind, to: group(path, in: categoryName), in: category(categoryName).id)
		worksheet.apply(added.edit)
	}

	/// Appends a formula before the empty last line.
	mutating func addFormula(_ text: String) {
		let index = worksheet.formulas.count - 1
		worksheet.apply(.setFormulas(worksheet.formulasSettingText(text, at: index)))
	}

	/// Enters numbers in a column, rows named by paths.
	mutating func enter(_ values: [(String, Double)], rows categoryName: String, column: String, of columns: String) {
		let columnID = item(column, in: columns)
		var changes: [CellKey: CellValue?] = [:]
		for (path, value) in values {
			changes[CellKey([item(path, in: categoryName), columnID])] = .number(value)
		}
		worksheet.apply(.setCells(changes))
	}

	mutating func collapse(_ path: String, in categoryName: String, view: Int = 0) throws {
		if let edit = try worksheet.setCollapsed([group(path, in: categoryName)], in: category(categoryName).id, view: worksheet.views[view].id, collapsed: true) {
			worksheet.apply(edit)
		}
	}

	/// Adds a copy of the first view with `name`; returns its index.
	@discardableResult
	mutating func addView(named name: String) throws -> Int {
		let added = try worksheet.addView(copying: worksheet.views[0])
		worksheet.apply(added.edit)
		if let rename = try worksheet.renameView(added.view, to: name) {
			worksheet.apply(rename)
		}
		return worksheet.views.count - 1
	}

	mutating func renameView(_ index: Int, to name: String) throws {
		if let rename = try worksheet.renameView(worksheet.views[index].id, to: name) {
			worksheet.apply(rename)
		}
	}

	/// Hides items, by path, in a view; `within` narrows them to where they
	/// occur with those items of other categories of the area.
	mutating func hide(_ paths: [String], in categoryName: String, view: Int, within: [(String, String)] = []) throws {
		let items = paths.map { item($0, in: categoryName) }
		let refinements = within.map { ItemSelection.Refinement(category: category($0.0).id, items: [item($0.1, in: $0.0)]) }
		let selection = Selection.items(ItemSelection(category: category(categoryName).id, items: items, active: items[0], refinements: refinements))
		worksheet.apply(try worksheet.hiding(selection, in: worksheet.views[view]))
	}

	mutating func change(view: Int, _ change: (inout ViewSettings) -> Void) {
		var settings = worksheet.views[view].settings
		change(&settings)
		worksheet.apply(.setViewSettings(worksheet.views[view].id, settings))
	}

	/// Styles the cells (and names) of items, refined by items of other
	/// categories, in the first view.
	mutating func style(_ paths: [String], in categoryName: String, refinedBy refinements: [(String, [String])] = [], scope: ItemSelection.Scope = .namesAndCells, _ style: Style) {
		let items = paths.map { item($0, in: categoryName) }
		let selection = Selection.items(ItemSelection(
			category: category(categoryName).id, items: items, active: items[0],
			refinements: refinements.map { refinement in ItemSelection.Refinement(category: category(refinement.0).id, items: refinement.1.map { item($0, in: refinement.0) }) },
			scope: scope
		))
		worksheet.apply(worksheet.styling(selection, in: worksheet.views[0], with: style)!)
	}

	mutating func note(_ text: String, view: Int) {
		if let edit = worksheet.settingNote(text, of: worksheet.views[view].id) {
			worksheet.apply(edit)
		}
	}
}

/// Stage 4: groups, summaries, group functions and a collapsed group, on
/// a balance sheet with three levels of groups.
func groupsDemo() throws -> Model {
	let accounts = ["Cash", "Accounts Receivable", "Inventories", "Vendor Deposits Made", "Plant", "Property", "Equipment", "Other", "Depreciation", "Largest Current Asset", "Average Noncurrent Asset"]
	var builder = Builder(name: "Balance", rows: ("Accounts", accounts), columns: ("Period", ["Period1", "Period2"]))
	try builder.makeGroup(Array(accounts[0..<4]), in: "Accounts", named: "Current Assets")
	try builder.addSummary(.total, to: "Current Assets", in: "Accounts")
	try builder.makeGroup(Array(accounts[4..<9]), in: "Accounts", named: "Noncurrent Assets")
	try builder.addSummary(.total, to: "Noncurrent Assets", in: "Accounts")
	try builder.makeGroup(["Current Assets", "Noncurrent Assets"], in: "Accounts", named: "Assets")
	try builder.addSummary(.total, to: "Assets", in: "Accounts")
	try builder.makeGroup(["Assets"], in: "Accounts", named: "Balance Sheet")
	// Group functions leave out the subtotals of the groups inside.
	builder.addFormula("Largest Current Asset = GROUPMAX(Current Assets)")
	builder.addFormula("Average Noncurrent Asset = GROUPAVG(Noncurrent Assets)")
	let zero = ["Current Assets.Accounts Receivable", "Current Assets.Inventories", "Current Assets.Vendor Deposits Made", "Noncurrent Assets.Plant", "Noncurrent Assets.Property", "Noncurrent Assets.Equipment", "Noncurrent Assets.Other", "Noncurrent Assets.Depreciation"]
	builder.enter([("Balance Sheet.Assets.Current Assets.Cash", 200000)] + zero.map { ("Balance Sheet.Assets." + $0, 0) }, rows: "Accounts", column: "Period1", of: "Period")
	builder.enter([
		("Balance Sheet.Assets.Current Assets.Cash", 10326),
		("Balance Sheet.Assets.Current Assets.Accounts Receivable", 60000),
		("Balance Sheet.Assets.Current Assets.Inventories", 27600),
		("Balance Sheet.Assets.Current Assets.Vendor Deposits Made", 10000),
		("Balance Sheet.Assets.Noncurrent Assets.Plant", 250000),
		("Balance Sheet.Assets.Noncurrent Assets.Property", 100000),
		("Balance Sheet.Assets.Noncurrent Assets.Equipment", 75000),
		("Balance Sheet.Assets.Noncurrent Assets.Other", 0),
		("Balance Sheet.Assets.Noncurrent Assets.Depreciation", -40000),
	], rows: "Accounts", column: "Period2", of: "Period")
	try builder.collapse("Balance Sheet.Assets.Noncurrent Assets", in: "Accounts")
	return Model(worksheets: [builder.worksheet])
}

/// Stage 5: formulas over positions, `In`, priorities, an entered value
/// over a result, a cycle computed in passes and formulas reading other
/// worksheets.
func advancedFormulasDemo() throws -> Model {
	var loans = Builder(name: "Loan Table", rows: ("Rates", ["Principal"] + (1...9).map { "Rate\($0)" }), columns: ("Loans", ["Interest"] + (1...5).map { "Amount\($0)" }))
	loans.addFormula("Interest:Rate1 = 8%")
	loans.addFormula("In Interest:Rate2 .. Interest:Rate9, Interest:Rates[THIS] = Interest:Rates[PREV] + 0.25%")
	loans.addFormula("Principal:Amount1 = 200000")
	loans.addFormula("In Principal:Amount2 .. Principal:Amount5, Principal:Loans[THIS] = Principal:Loans[PREV] + 10000")
	loans.addFormula("Rate1:Amount1 .. Rate9:Amount5 = PMT(Principal:Amount1 .. Principal:Amount5, (Interest:Rate1 .. Interest:Rate9) / 12, 30 * 12)")

	var account = Builder(name: "Account", rows: ("XACT", ["1", "2", "3", "4", "5"]), columns: ("Line", ["Deposit", "Withdrawal", "Balance"]))
	account.addFormula("Balance:1 = Deposit:1")
	account.addFormula("Balance:XACT[THIS] = Balance:XACT[PREV] + Deposit:XACT[THIS] - Withdrawal:XACT[THIS]")
	account.enter([("1", 500), ("4", 75)], rows: "XACT", column: "Deposit", of: "Line")
	account.enter([("2", 25), ("3", 45), ("5", 300)], rows: "XACT", column: "Withdrawal", of: "Line")

	var profit = Builder(name: "Profit", rows: ("Line", ["Revenue", "Expenses", "Net", "Net%Rev", "Cost of Goods", "COG%Rev"]), columns: ("Month", ["Jan", "Feb", "Mar", "Q1"]))
	profit.addFormula("Net = Revenue - Expenses")
	profit.addFormula("Net%Rev = Net / Revenue")
	profit.style(["Net%Rev", "COG%Rev"], in: "Line", Style(format: .number(NumberOptions(places: 1, percent: true))))
	profit.addFormula("Q1 = SUM(Jan .. Mar)")
	profit.addFormula("Cost of Goods = Revenue * .75")
	profit.addFormula("COG%Rev = Cost of Goods / Revenue")
	profit.enter([("Revenue", 100), ("Expenses", 100)], rows: "Line", column: "Jan", of: "Month")
	profit.enter([("Revenue", 200), ("Expenses", 100)], rows: "Line", column: "Feb", of: "Month")
	// Cost of Goods for March typed over its result.
	profit.enter([("Revenue", 320), ("Expenses", 100), ("Cost of Goods", 200)], rows: "Line", column: "Mar", of: "Month")

	var commission = Builder(name: "Commission", rows: ("Line", ["Sales", "Cost", "Gross", "Commission", "Net"]), columns: ("Quarter", ["Q1", "Q2"]))
	commission.addFormula("Gross = Sales - Cost")
	commission.addFormula("Commission = .25 * Net")
	commission.addFormula("Net = Gross - Commission")
	commission.enter([("Sales", 10000), ("Cost", 7500)], rows: "Line", column: "Q1", of: "Quarter")
	commission.enter([("Sales", 100000), ("Cost", 80000)], rows: "Line", column: "Q2", of: "Quarter")

	var marketing = Builder(name: "Marketing Sheet", rows: ("Expense", ["Salaries", "Benefits"]), columns: ("Type", ["Actual"]))
	marketing.enter([("Salaries", 88000), ("Benefits", 47000)], rows: "Expense", column: "Actual", of: "Type")
	var sales = Builder(name: "Sales Sheet", rows: ("Expense", ["Salaries", "Benefits"]), columns: ("Type", ["Actual"]))
	sales.enter([("Salaries", 135000), ("Benefits", 57000)], rows: "Expense", column: "Actual", of: "Type")
	var variance = Builder(name: "Variance", categories: [("Expense", ["Salaries", "Benefits"]), ("Type", ["Planned", "Actual", "Variance"]), ("Dept", ["Marketing", "Sales"])])
	variance.addFormula("Planned:Salaries:Marketing = 100000")
	variance.addFormula("Planned:Salaries:Sales = 150000")
	variance.addFormula("Benefits:Planned = Salaries:Planned * .5")
	variance.addFormula("Actual:Marketing = Marketing Sheet::Actual")
	variance.addFormula("Actual:Sales = Sales Sheet::Actual")
	variance.addFormula("Variance = Actual - Planned")

	let worksheets = [loans, account, profit, commission, marketing, sales, variance].map(\.worksheet)
	return Model(worksheets: worksheets, settings: ModelSettings(iterations: 50, overlapInfo: .audit))
}

/// The sample model bundled with the program: travel hours with Travel
/// outer to Country in the rows, Europe with its total, the summary
/// formula before the growth formula, and a second view hiding Canada and
/// Japan.
func tutorialModel() throws -> Model {
	var builder = Builder(name: "Travel", categories: [
		("Travel", ["Planes", "Trains", "Automobiles"]),
		("Hours", ["This Year", "Next Year"]),
		("Country", ["Canada", "Japan", "France", "Germany"]),
	])
	let data: [(String, [Double])] = [("Canada", [740, 140, 640]), ("Japan", [430, 290, 150]), ("France", [320, 460, 210]), ("Germany", [425, 430, 325])]
	for (country, values) in data {
		for (travel, value) in zip(["Planes", "Trains", "Automobiles"], values) {
			builder.enterCell([travel, "This Year", country], value)
		}
	}
	try builder.makeGroup(["France", "Germany"], in: "Country", named: "Europe")
	try builder.addSummary(.total, to: "Europe", in: "Country")
	// The summary's formula comes first, as after the priority change.
	builder.addFormula("Next Year = This Year * 1.2")
	// Planes:Total in bold, as after selecting it and choosing Bold.
	builder.style(["Planes"], in: "Travel", refinedBy: [("Country", ["Europe.Total"])], Style(bold: true))
	try builder.renameView(0, to: "Full Report")
	let second = try builder.addView(named: "View2")
	try builder.hide(["Canada", "Japan"], in: "Country", view: second)
	return Model(worksheets: [builder.worksheet])
}

/// Stage 6: views of one worksheet: hidden items with their markers, an
/// occurrence hidden in one place only, a collapsed group, a data entry
/// view, the outline layout, view settings and notes.
func viewsDemo() throws -> Model {
	var model = try tutorialModel()
	var builder = Builder(worksheet: model.worksheets[0])
	builder.note("All countries and both years.", view: 0)
	builder.note("Europe and its total only: Canada and Japan are hidden. Double-click the marker above France to show them.", view: 1)
	let entry = try builder.addView(named: "Data Entry")
	try builder.hide(["Next Year"], in: "Hours", view: entry)
	try builder.hide(["Europe.Total"], in: "Country", view: entry)
	builder.change(view: entry) { $0.categoryTiles = false }
	builder.note("Only the cells to type into: Next Year and the total are calculated and hidden.", view: entry)
	let outline = try builder.addView(named: "Outline")
	builder.change(view: outline) { $0.rowLayout = .outline }
	try builder.collapse("Europe", in: "Country", view: outline)
	builder.note("Row names in the outline layout, with Europe collapsed.", view: outline)
	let refined = try builder.addView(named: "Without Japanese Planes")
	try builder.hide(["Planes"], in: "Travel", view: refined, within: [("Country", "Japan")])
	builder.note("Planes hidden for Japan only; the marker shows where.", view: refined)
	model.worksheets[0] = builder.worksheet
	return model
}

/// Stage 7: formats of numbers, dates and times, custom formats, styles of
/// cells and names, lines and sizes.
func formatsDemo() throws -> Model {
	var model = try tutorialModel()
	var builder = Builder(name: "Formats", rows: ("Format", ["Currency", "Thousands", "Percent", "Scientific", "Date", "Time", "Custom", "Pounds"]), columns: ("Example", ["First", "Second"]))
	let values: [(String, [Double])] = [
		("Currency", [252.85, -12]), ("Thousands", [2154902, -204]), ("Percent", [0.87, 1.5]), ("Scientific", [0.175, 55555]),
		("Date", [33911, 33992]), ("Time", [0.677512, 0.5]), ("Custom", [5555.42, 3.456]), ("Pounds", [2110, 4]),
	]
	for (row, numbers) in values {
		builder.enterCell([row, "First"], numbers[0])
		builder.enterCell([row, "Second"], numbers[1])
	}
	let formats: [(String, NumberFormat)] = [
		("Currency", .number(NumberOptions(places: 2, currency: true, parentheses: true))),
		("Thousands", .number(NumberOptions(places: 0, thousands: true, parentheses: true))),
		("Percent", .number(NumberOptions(places: 0, percent: true))),
		("Scientific", .number(NumberOptions(places: 2, scientific: true))),
		("Date", .code("Weekday, Month d, yyyy")),
		("Time", .code("h:MMi:SS AMPM")),
		("Custom", .code("9,900.09")),
		("Pounds", .code("99\" pounds, \"99\" ounces\"")),
	]
	for (row, format) in formats {
		builder.style([row], in: "Format", Style(format: format))
	}
	builder.style(["First"], in: "Example", scope: .namesOnly, Style(bold: true, fillColor: .color(StyleColor(red: 0xC8, green: 0xDD, blue: 0xF7))))
	builder.style(["Date", "Time"], in: "Format", Style(italic: true, fillColor: .color(StyleColor(red: 0xFF, green: 0xF5, blue: 0xB0))))
	builder.style(["Custom"], in: "Format", Style(alignment: .center))
	let view = builder.worksheet.views[0]
	let selection = Selection.items(ItemSelection(category: builder.category("Format").id, item: builder.item("Pounds", in: "Format")))
	builder.worksheet.apply(builder.worksheet.settingLine(LineSpec(style: .double), scope: .selectedItem, of: selection, in: view)!)
	builder.worksheet.apply(builder.worksheet.resizing([builder.item("First", in: "Example"), builder.item("Second", in: "Example")], axis: .columns, to: 190, in: view)!)
	builder.note("Each row shows a format; the custom ones are in Format > Number Format > Custom.", view: 0)
	model.worksheets.append(builder.worksheet)
	model.customFormats = ["99\" pounds, \"99\" ounces\"", "9,900.09"]
	return model
}

/// Stage 8: the function library: invoices finding each customer's
/// discount with SELECT, ranks of sales, and one example from each kind of
/// function.
func functionsDemo() throws -> Model {
	let customers: [(String, String, Double)] = [
		("ABC Inc", "A", 0.02), ("ABC Inc", "B", 0.05), ("Acme Services", "A", 0.02), ("Acme Services", "B", 0.01),
		("Benney's Bicycles", "A", 0.02), ("Crown Beverages", "A", 0.02), ("Pet Supply Depot", "A", 0.02), ("Sundog Sports", "A", 0.02),
	]
	var customer = Builder(name: "Customer", rows: ("T&C", (1...8).map { "T&C\($0)" }), columns: ("Field", ["Company", "Class", "Discount", "Select Key"]))
	for (index, row) in customers.enumerated() {
		customer.enterText(["T&C\(index + 1)", "Company"], row.0)
		customer.enterText(["T&C\(index + 1)", "Class"], row.1)
		customer.enterCell(["T&C\(index + 1)", "Discount"], row.2)
	}
	customer.addFormula("Select Key = Company & Class")
	customer.style(["Discount"], in: "Field", Style(format: .number(NumberOptions(places: 0, percent: true))))

	var invoices = Builder(name: "Invoices", rows: ("Invoice", ["Inv1", "Inv2", "Inv3"]), columns: ("Field", ["Company", "Class", "Select Key", "Discount", "Days Open", "Amount", "Under 30 Days", "30 To 60 Days"]))
	for (invoice, company, kind, days, amount) in [("Inv1", "Acme Services", "A", 25.0, 100.0), ("Inv2", "ABC Inc", "B", 45, 200), ("Inv3", "Nobody Ltd", "A", 70, 300)] {
		invoices.enterText([invoice, "Company"], company)
		invoices.enterText([invoice, "Class"], kind)
		invoices.enterCell([invoice, "Days Open"], days)
		invoices.enterCell([invoice, "Amount"], amount)
	}
	invoices.addFormula("Select Key = Company & Class")
	// Nobody Ltd is no customer: its discount is Error.
	invoices.addFormula("Discount = SELECT(Customer::Discount:'T&C', Customer::Select Key:'T&C', Select Key)")
	invoices.addFormula("Under 30 Days = IF(Days Open < 30, Amount, \"\")")
	invoices.addFormula("'30 To 60 Days' = IF(Days Open >= 30 #AND# Days Open <= 60, Amount, \"\")")
	invoices.style(["Discount"], in: "Field", Style(format: .number(NumberOptions(places: 0, percent: true))))

	let countries = ["France", "Germany", "England", "Italy", "Spain"]
	var sales = Builder(name: "Sales", rows: ("Country", countries), columns: ("Field", ["Sales", "Rank", "Share"]))
	sales.enter(zip(countries, [5000.0, 4900, 5150, 4800, 4900]).map { ($0, $1) }, rows: "Country", column: "Sales", of: "Field")
	// Germany and Spain sell the same and share third place.
	sales.addFormula("Rank = RANK(Sales, Sales:France .. Sales:Spain)")
	sales.addFormula("Share = Sales / SUM(Sales:France .. Sales:Spain)")
	sales.style(["Share"], in: "Field", Style(format: .number(NumberOptions(places: 1, percent: true))))

	let examples: [(String, String)] = [
		("Payment", "PAYMT(8000, 0.105/12, 36)"),
		("Interest In Year 3", "IPAYMT(8000, 0.105/12, 36, 25, 36)"),
		("Bond Price", "PRICE(DATE(93,7,1), DATE(98,12,1), 0.055, 0.0561)"),
		("Bond Yield", "YIELD(DATE(93,7,1), DATE(98,12,1), 0.055, 99.5)"),
		("Depreciation", "VDB(5000, 500, 4, 0, 1, 1.5)"),
		("Ten Working Days On", "WORKDAY(TODAY, 10)"),
		("Day Of The Week", "DATEINFO(TODAY, 2)"),
		("Quarter Now", "DATEINFO(TODAY, 10)"),
		("Proper Name", "PROPER(\"RACHEL LEE\")"),
		("Initials", "LEFT(\"Rachel\", 1) & LEFT(\"Lee\", 1)"),
		("Hexadecimal", "HEX(162)"),
		("Chi Square Level", "CHIDIST(12.592, 6)"),
		("Normal Probability", "NORMAL(1.96)"),
		("Dice", "INT(RAND*6)+1"),
		("Program Version", "INFO(\"release\")"),
	]
	var library = Builder(name: "Functions", rows: ("Example", examples.map(\.0)), columns: ("Result", ["Value"]))
	for (name, expression) in examples {
		library.addFormula("'\(name)' = \(expression)")
	}
	library.style(["Ten Working Days On"], in: "Example", Style(format: .code("Weekday, Month d, yyyy")))
	library.style(["Payment", "Interest In Year 3", "Bond Price", "Depreciation"], in: "Example", Style(format: .number(NumberOptions(places: 2))))
	library.note("One example of each kind of function; click a result to see its formula. Help > Functions Reference describes them all.", view: 0)
	return Model(worksheets: [customer, invoices, sales, library].map(\.worksheet))
}

/// Stage 9: material for the clipboard, Paste Special, Data Fill and Sort
/// Items: products to sort, quarters growing from the one before, and an
/// empty schedule to fill.
func bulkEditingDemo() throws -> Model {
	var products = Builder(name: "Products", rows: ("Product", ["107", "102", "110", "108"]), columns: ("Field", ["Last", "First", "Sales"]))
	for (product, last, first, sales) in [("107", "Widzinski", "Wanda", 10500.0), ("102", "Kelly", "Ursula", 13250), ("110", "Fitzgerald", "Benjamin", 12000), ("108", "Kelly", "Aidan", 28000)] {
		products.enterText([product, "Last"], last)
		products.enterText([product, "First"], first)
		products.enterCell([product, "Sales"], sales)
	}
	products.note("Select the product names and choose Worksheet > Sort Items…: by Last and then First, by Sales descending, or by item names.", view: 0)

	var drinks = Builder(name: "Drinks", rows: ("Product", ["Cola", "Rootbeer"]), columns: ("Quarters", ["Q1", "Q2", "Q3", "Q4"]))
	drinks.enterCell(["Cola", "Q1"], 300)
	drinks.enterCell(["Rootbeer", "Q1"], 200)
	drinks.addFormula("Cola:Quarters[THIS] = Cola:Quarters[PREV]*1.1")
	drinks.addFormula("Rootbeer:Quarters[THIS] = Rootbeer:Quarters[PREV]*1.1")
	drinks.note("Copy 400 and 275 (two lines) from another program, select Cola:Q2 and paste: the later quarters grow from the pasted values.", view: 0)

	var schedule = Builder(name: "Schedule", rows: ("Week", (1...7).map { "Week \($0)" }), columns: ("Shift", ["Start", "Hours", "Rate"]))
	schedule.note("Select the week names alone (Edit > Select Item Names) and fill them with dates every two weeks; select the Start cells and fill times every 2 hours.", view: 0)
	return Model(worksheets: [products, drinks, schedule].map(\.worksheet))
}

/// The example of importing text: names in the first row and column,
/// currency values, a row without values.
let importExample = "XXX*Jan*Feb*Mar\nSales*$6,000*$6,500*$7,000\nCosts*$4,000*$4,000*$5,000\nProfits\n"

/// A file from a spreadsheet program: a field with a comma in quotation
/// marks, a quoted number kept as text, a date, an empty corner field.
let budgetExample = ",Code,Jan,Feb,Mar\nRent,\"0042\",\"$1,200\",\"$1,200\",\"$1,250\"\n\"Travel, local\",\"0107\",310,295.5,402\nStarts,,1/15/2026,2/1/2026,3/1/2026\n"

/// Stage 10: the travel example arranged for export (Country in the rows,
/// Hours in the columns, Travel in the page area) and a worksheet imported
/// from the example text.
func importExportDemo() throws -> Model {
	var model = try tutorialModel()
	var builder = Builder(worksheet: model.worksheets[0])
	let export = try builder.addView(named: "Export")
	var worksheet = builder.worksheet
	let travel = worksheet.categories.first { $0.name == "Travel" }!
	let hours = worksheet.categories.first { $0.name == "Hours" }!
	let country = worksheet.categories.first { $0.name == "Country" }!
	worksheet.views[export].arrangement = Arrangement(rows: [country.id], columns: [hours.id], pages: [travel.id])
	worksheet.views[export].hidden = []
	worksheet.views[export].note = "Export this view with File > Export Text…: every page of Travel becomes a block of rows under one header."
	model.worksheets[0] = worksheet
	let recognizer = EntryRecognizer(locale: Locale(identifier: "en_US"))
	let records = TextFile.records(of: importExample, delimiter: .other("*"))
	var imported = TextImport.worksheet(from: records, options: TextImport.suggestedOptions(for: records, recognizer: recognizer), name: model.addedWorksheetName, recognizer: recognizer).worksheet
	imported.views[0].note = "Imported from the example text with the * delimiter and both name options."
	model.worksheets.append(imported)
	return model
}

/// Stage 11: the sample model with a presentation: a title, a framed
/// note with an arrow, a group of shapes, and a hotview of the Europe
/// totals that follows the data.
func presentationDemo() throws -> Model {
	var model = try tutorialModel()
	let sheet = model.worksheets[0]
	let country = sheet.categories.first { $0.name == "Country" }!
	let total = country.items.first { $0.name == "Total" }!
	let added = model.addPresentation()
	model.apply(added.edit)
	var title = ObjectStyle.plain()
	title.font = FontSpec(family: "", size: 24)
	title.bold = true
	var note = ObjectStyle.plain()
	note.line = LineSpec(style: .thin)
	note.fill = .color(StyleColor(red: 255, green: 248, blue: 220))
	note.shadow = .small
	var arrow = ObjectStyle.shape()
	arrow.line = LineSpec(style: .medium, color: StyleColor(red: 180, green: 30, blue: 30))
	arrow.arrows = .end
	var circle = ObjectStyle.shape()
	circle.fill = .color(StyleColor(red: 120, green: 170, blue: 230))
	var square = ObjectStyle.shape()
	square.fill = .color(StyleColor(red: 240, green: 200, blue: 80))
	let hotview = Hotview(worksheet: sheet.id, view: sheet.views[0].id, region: .items(category: country.id, items: [total.id], refinements: []))
	let objects = [
		PresentationObject(kind: .text("Travel hours: Europe"), frame: PageRect(x: 24, y: 24, width: 400, height: 36), style: title),
		PresentationObject(kind: .hotview(hotview), frame: PageRect(x: 24, y: 84, width: 330, height: 110), style: .plain()),
		PresentationObject(kind: .text("Change a value of France or Germany in Full Report: the hotview follows."), frame: PageRect(x: 360, y: 230, width: 160, height: 80), style: note),
		PresentationObject(kind: .line(start: .bottomRight), frame: PageRect(x: 300, y: 170, width: 80, height: 60), style: arrow),
		.group([
			PresentationObject(kind: .oval, frame: PageRect(x: 40, y: 260, width: 60, height: 60), style: circle),
			PresentationObject(kind: .rectangle, frame: PageRect(x: 80, y: 290, width: 70, height: 50), style: square),
		]),
	]
	model.apply(.setObjects(added.presentation, objects))
	model.apply(.setPresentationNote(added.presentation, "Double-click the hotview to go to its view; draw with the tools in the toolbar; Group and Ungroup the oval and the square."))
	return model
}

/// Stage 12: a file for Finder and Quick Look: the views of the sample
/// model, saved while the outline view was active, so its thumbnail shows
/// that view and its preview starts with it.
func previewDemo() throws -> Model {
	var model = try viewsDemo()
	let sheet = model.worksheets[0]
	let outline = sheet.views.first { $0.name == "Outline" }!
	model.activeView = ViewReference(worksheet: sheet.id, view: outline.id)
	return model
}

/// Stage 13: the sample model with charts: the Europe totals as bars
/// (series by travel), the same totals as a pie with a slice out, and
/// eight days of prices as an HLCO chart with the trading volume against
/// the second axis.
func chartsDemo() throws -> Model {
	var model = try tutorialModel()
	let sheet = model.worksheets[0]
	let country = sheet.categories.first { $0.name == "Country" }!
	let total = country.items.first { $0.name == "Total" }!
	let totals = ItemSelection(category: country.id, item: total.id)
	let region = HotviewRegion.items(category: country.id, items: [total.id], refinements: [])
	var bars = Chart(worksheet: sheet.id, view: sheet.views[0].id, region: region)
	let source = sheet.hotviewSource(bars.link, pageItems: [:])!
	bars.settings.series = sheet.chartSeriesAxis(for: .items(totals), source: source)
	bars.settings.title = "Europe: travel hours"
	bars.settings.yTitle = "Hours"
	var pie = bars
	pie.settings = ChartSettings(type: .pie, series: bars.settings.series == .rows ? .columns : .rows, title: "This year by travel")
	let data = sheet.chartData(pie, pageItems: [:], results: [:])
	if let first = data?.positions.first {
		pie.settings.change(first.items) { $0.exploded = true }
	}

	let days = (1...8).map { Item(name: "Day \($0)") }
	let names = ["High", "Low", "Close", "Open", "Trading", "Average Price"]
	let prices = names.map { Item(name: $0) }
	let day = ItemCategory(name: "Day", letter: Names.letter(at: 0), nextNumber: days.count + 1, items: days)
	let price = ItemCategory(name: "Price", letter: Names.letter(at: 1), nextNumber: prices.count + 1, items: prices)
	var market = Worksheet(name: "Market", categories: [day, price], formulas: [Formula(text: "")], views: [SheetView(name: "Prices", rows: [day.id], columns: [price.id])])
	let values: [[Double]] = [
		[37, 38, 39, 44, 46, 52, 56, 58],
		[27, 24, 26, 36, 40, 45, 45, 50],
		[35, 36, 38, 40, 42, 48, 52, 56],
		[29, 35, 36, 38, 40, 47, 48, 52],
		[30000, 28000, 45000, 40000, 42000, 35000, 38000, 48000],
		[32, 31, 32.5, 40, 43, 48.5, 50.5, 54],
	]
	var cells: [CellKey: CellValue?] = [:]
	for (column, series) in values.enumerated() {
		for (row, value) in series.enumerated() {
			cells[CellKey([days[row].id, prices[column].id])] = .number(value)
		}
	}
	market.apply(.setCells(cells))
	model.worksheets.append(market)
	let hlco = Chart(worksheet: market.id, view: market.views[0].id, region: .wholeView, settings: ChartSettings(type: .hlco, series: .columns, title: "Prices", xTitle: "Day", yTitle: "Price", legend: ChartLegend(position: .topLeft)))

	let added = model.addPresentation()
	model.apply(added.edit)
	let objects = [
		PresentationObject(kind: .chart(bars), frame: PageRect(x: 0, y: 0, width: 330, height: 240), style: .plain()),
		PresentationObject(kind: .chart(pie), frame: PageRect(x: 340, y: 0, width: 200, height: 240), style: .plain()),
		PresentationObject(kind: .chart(hlco), frame: PageRect(x: 0, y: 260, width: 540, height: 300), style: .plain()),
	]
	model.apply(.setObjects(added.presentation, objects))
	model.apply(.setPresentationNote(added.presentation, "Select a chart and open the Chart page of the inspector; double-click a title or a legend label to rename it; drag a pie slice out or in."))
	return model
}

/// Stage 14: the sample model set up for printing: `Full Report` with a
/// page break after This Year, a bold model name in the header and page
/// numbers of the total in the footer; `By travel` prints a page set for
/// each travel item, names on the top and left pages only; the second
/// view prints its data and formulas on the same page, fitted to it.
func printingDemo() throws -> Model {
	var model = try tutorialModel()
	var sheet = model.worksheets[0]
	let full = sheet.views[0]
	let layout = ViewLayout(worksheet: sheet, view: full)
	sheet.apply(.setManualBreaks(full.id, [layout.manualBreak(.columns, entry: 0)]))
	sheet.apply(.setPageSetup(full.id, PageSetup(header: "{C}{F B}{M}", footer: "{L}{W} – {V}{R}Page {#} of {P}")))
	let travel = sheet.categories.first { $0.name == "Travel" }!
	let added = try sheet.addView(copying: full)
	sheet.apply(added.edit)
	sheet.apply(.renameView(added.view, "By travel"))
	let copy = sheet.view(added.view)!
	sheet.apply(.setArrangement(added.view, Arrangement(rows: copy.rows.filter { $0 != travel.id }, columns: copy.columns, pages: [travel.id])))
	sheet.apply(.setManualBreaks(added.view, []))
	sheet.apply(.setPageSetup(added.view, PageSetup(itemNames: .topAndLeftPages, centerHorizontally: true, scaling: 150, header: "{C}{V}")))
	var settings = sheet.views[1].settings
	settings.pageBreaks = true
	sheet.apply(.setViewSettings(sheet.views[1].id, settings))
	sheet.apply(.setPageSetup(sheet.views[1].id, PageSetup(bothPanesOnSamePage: true, fitToPage: true, firstPageNumber: 10)))
	settings = sheet.views[0].settings
	settings.pageBreaks = true
	sheet.apply(.setViewSettings(full.id, settings))
	model.worksheets[0] = sheet
	return model
}

/// Text files to import, written next to the demonstration models.
let textFiles: [(file: String, text: String)] = [
	("Stage 10 - Import example.txt", importExample),
	("Stage 10 - Budget.csv", budgetExample),
]

let demos: [(file: String, make: () throws -> Model)] = [
	("Stage 4 - Groups.myriorama", groupsDemo),
	("Stage 5 - Advanced formulas.myriorama", advancedFormulasDemo),
	("Stage 6 - Views.myriorama", viewsDemo),
	("Stage 7 - Formats and styles.myriorama", formatsDemo),
	("Stage 8 - Functions.myriorama", functionsDemo),
	("Stage 9 - Bulk editing.myriorama", bulkEditingDemo),
	("Stage 10 - Import and export.myriorama", importExportDemo),
	("Stage 11 - Presentations.myriorama", presentationDemo),
	("Stage 12 - Preview.myriorama", previewDemo),
	("Stage 13 - Charts.myriorama", chartsDemo),
	("Stage 14 - Printing.myriorama", printingDemo),
]

/// The sample model goes into the program's resources, next to the
/// demonstration files' directory: `make-demos <directory> [<sample file>]`.
let sample: (file: String, make: () throws -> Model) = ("Tutorial.myriorama", tutorialModel)

do {
	guard (2...3).contains(CommandLine.arguments.count) else {
		throw DemoError.usage
	}
	let directory = URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true)
	var files = demos.map { (directory.appending(path: $0.file), $0.make) }
	if CommandLine.arguments.count == 3 {
		files.append((URL(fileURLWithPath: CommandLine.arguments[2]), sample.make))
	}
	for (url, make) in files {
		let model = try make()
		let data = try FileFormat.encode(model)
		// The file must open as the program reads it.
		_ = try FileFormat.decode(data)
		try data.write(to: url)
		print(url.path)
	}
	for (file, text) in textFiles {
		let url = directory.appending(path: file)
		try Data(text.utf8).write(to: url)
		print(url.path)
	}
} catch {
	FileHandle.standardError.write(Data("\(error)\n".utf8))
	exit(1)
}
