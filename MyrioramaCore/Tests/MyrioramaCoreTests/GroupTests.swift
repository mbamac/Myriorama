// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation
import Testing
@testable import MyrioramaCore

extension Worksheet {
	/// A member by its path of names, outermost group first (`Jan.Total`).
	func member(_ path: String, in categoryName: String) -> Member {
		let category = named(categoryName)
		var parent: GroupID?
		var result: Member?
		for name in path.split(separator: ".").map(String.init) {
			if let group = category.groups.first(where: { $0.parent == parent && $0.name == name }) {
				result = .group(group.id)
				parent = group.id
			} else {
				guard let item = category.items.first(where: { $0.group == parent && $0.name == name }) else {
					fatalError("No member \(path) in \(categoryName)")
				}
				result = .item(item.id)
			}
		}
		return result!
	}

	func itemID(_ path: String, in categoryName: String) -> ItemID {
		guard case .item(let id) = member(path, in: categoryName) else {
			fatalError("\(path) is not an item")
		}
		return id
	}

	func groupID(_ path: String, in categoryName: String) -> GroupID {
		guard case .group(let id) = member(path, in: categoryName) else {
			fatalError("\(path) is not a group")
		}
		return id
	}

	/// Groups items and groups of a category and names the new group.
	mutating func group(_ paths: [String], in categoryName: String, as name: String) throws -> GroupID {
		let category = named(categoryName)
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
		let created = try createGroup(items: items, groups: groups, in: category.id)
		apply(created.edit)
		apply(try #require(try renameGroup(created.group, in: category.id, to: name)))
		return created.group
	}

	mutating func addSummary(_ kind: SummaryKind, to path: String, in categoryName: String) throws -> ItemID {
		let added = try addGroupSummary(kind, to: groupID(path, in: categoryName), in: named(categoryName).id)
		apply(added.edit)
		return added.item
	}

	/// Shown value of the cell with the given items, one per category in
	/// creation order.
	func shown(_ calculation: Calculation, _ items: ItemID...) -> Double? {
		number(calculation.value(at: CellKey(items), in: self))
	}

	var formulaTexts: [String] {
		formulas.map(\.text).filter { !$0.isEmpty }
	}
}

/// The example of sales by month for one salesperson: Kelly ▸ {Jan ▸
/// {Toronto, Edmonton, Total}, Feb ▸ {Ottawa, Total}, Total}, every summary
/// a group sum.
func makeKellySheet() throws -> Worksheet {
	var sheet = makeSheet([("Accounts", ["Toronto", "Edmonton", "Ottawa"]), ("Period", ["Sales"])])
	_ = try sheet.group(["Toronto", "Edmonton"], in: "Accounts", as: "Jan")
	_ = try sheet.addSummary(.total, to: "Jan", in: "Accounts")
	_ = try sheet.group(["Ottawa"], in: "Accounts", as: "Feb")
	_ = try sheet.addSummary(.total, to: "Feb", in: "Accounts")
	_ = try sheet.group(["Jan", "Feb"], in: "Accounts", as: "Kelly")
	_ = try sheet.addSummary(.total, to: "Kelly", in: "Accounts")
	sheet.enter(["Toronto": 100, "Edmonton": 200, "Ottawa": 50], at: "Sales")
	return sheet
}

struct GroupStructureTests {
	@Test func groupingTwoCountriesGivesADefaultNameFromTheCounter() throws {
		var worksheet = try makeCountryModel().worksheets[0]
		let country = worksheet.named("Country")
		let created = try worksheet.createGroup(items: [worksheet.item("France"), worksheet.item("Germany")], groups: [], in: country.id)
		worksheet.apply(created.edit)
		let category = worksheet.named("Country")
		#expect(category.group(created.group)?.name == "Group C5")
		#expect(category.nextNumber == country.nextNumber + 1)
		#expect(category.children(of: nil) == [.item(worksheet.item("Canada")), .item(worksheet.item("Japan")), .group(created.group)])
		#expect(category.leaves(of: created.group) == [worksheet.item("France"), worksheet.item("Germany")])
	}

	@Test func groupingIsUndone() throws {
		var worksheet = try makeCountryModel().worksheets[0]
		let before = worksheet
		let created = try worksheet.createGroup(items: [worksheet.item("Japan")], groups: [], in: worksheet.named("Country").id)
		let inverse = worksheet.apply(created.edit)
		#expect(worksheet.named("Country").groups.count == 1)
		worksheet.apply(inverse)
		#expect(worksheet == before)
	}

	@Test func membersMustBeNeighboursOfOneParent() throws {
		var worksheet = try makeCountryModel().worksheets[0]
		let country = worksheet.named("Country").id
		#expect(throws: OperationError.notNeighbours) {
			try worksheet.createGroup(items: [worksheet.item("Canada"), worksheet.item("France")], groups: [], in: country)
		}
		let europe = try worksheet.group(["France", "Germany"], in: "Country", as: "Europe")
		#expect(throws: OperationError.notNeighbours) {
			try worksheet.createGroup(items: [worksheet.item("Japan"), worksheet.item("France")], groups: [], in: country)
		}
		// All leaves of a group stand for the group.
		let created = try worksheet.createGroup(items: [worksheet.item("Japan"), worksheet.item("France"), worksheet.item("Germany")], groups: [], in: country)
		worksheet.apply(created.edit)
		#expect(worksheet.named("Country").children(of: created.group) == [.item(worksheet.item("Japan")), .group(europe)])
	}

	@Test func aSummaryStaysInItsGroup() throws {
		var worksheet = try makeCountryModel().worksheets[0]
		_ = try worksheet.group(["France", "Germany"], in: "Country", as: "Europe")
		let total = try worksheet.addSummary(.total, to: "Europe", in: "Country")
		#expect(throws: OperationError.summaryInGroup) {
			try worksheet.createGroup(items: [total], groups: [], in: worksheet.named("Country").id)
		}
	}

	@Test func groupsNestEightLevels() throws {
		var sheet = makeSheet([("Line", ["A", "B"]), ("Column", ["C"])])
		var inner = try sheet.group(["A"], in: "Line", as: "G1")
		for level in 2...8 {
			let created = try sheet.createGroup(items: [], groups: [inner], in: sheet.named("Line").id)
			sheet.apply(created.edit)
			inner = created.group
			#expect(sheet.named("Line").groupDepth == level)
		}
		#expect(throws: OperationError.groupDepth) {
			try sheet.createGroup(items: [], groups: [inner], in: sheet.named("Line").id)
		}
	}

	@Test func membersOfDifferentGroupsMayShareANameButNotOfOneGroup() throws {
		let sheet = try makeKellySheet()
		let accounts = sheet.named("Accounts")
		#expect(accounts.items.filter { $0.name == "Total" }.count == 3)
		let jan = sheet.groupID("Kelly.Jan", in: "Accounts")
		#expect(!sheet.isMemberNameFree("Toronto", in: accounts.id, parent: jan))
		#expect(sheet.isMemberNameFree("Toronto", in: accounts.id, parent: sheet.groupID("Kelly.Feb", in: "Accounts")))
		#expect(!sheet.isMemberNameFree("Period", in: accounts.id, parent: jan))
		#expect(!sheet.isMemberNameFree("Sales", in: accounts.id, parent: jan))
		#expect(throws: NameError.inUse("total")) {
			try sheet.renameItem(sheet.itemID("Kelly.Jan.Toronto", in: "Accounts"), in: accounts.id, to: "total")
		}
	}

	@Test func anItemAddedAfterASummaryFollowsItsGroup() throws {
		var worksheet = try makeCountryModel().worksheets[0]
		let europe = try worksheet.group(["France", "Germany"], in: "Country", as: "Europe")
		let total = try worksheet.addSummary(.total, to: "Europe", in: "Country")
		let country = worksheet.named("Country").id
		let after = worksheet.addItem(in: country, next: total, before: false)
		worksheet.apply(after.edit)
		#expect(worksheet.named("Country").item(after.item)?.group == nil)
		#expect(worksheet.named("Country").items.last?.id == after.item)
		let before = worksheet.addItem(in: country, next: total, before: true)
		worksheet.apply(before.edit)
		#expect(worksheet.named("Country").item(before.item)?.group == europe)
		#expect(worksheet.named("Country").leaves(of: europe).last == total)
	}

	@Test func anItemAddedNextToAGroupNameStandsBesideTheGroup() throws {
		var worksheet = try makeCountryModel().worksheets[0]
		let europe = try worksheet.group(["Japan", "France"], in: "Country", as: "Europe")
		let country = worksheet.named("Country").id
		let first = worksheet.named("Country").leaves(of: europe)[0]
		let after = worksheet.addItem(in: country, next: first, group: europe, before: false)
		worksheet.apply(after.edit)
		let before = worksheet.addItem(in: country, next: first, group: europe, before: true)
		worksheet.apply(before.edit)
		let category = worksheet.named("Country")
		#expect(category.item(after.item)?.group == nil)
		#expect(category.item(before.item)?.group == nil)
		#expect(category.items.map(\.id) == [worksheet.item("Canada"), before.item, worksheet.item("Japan"), worksheet.item("France"), after.item, worksheet.item("Germany")])
	}

	@Test func deletingAGroupsItemsDeletesTheGroupAndUndoBringsItBack() throws {
		var worksheet = try makeCountryModel().worksheets[0]
		let europe = try worksheet.group(["France", "Germany"], in: "Country", as: "Europe")
		_ = try worksheet.addSummary(.total, to: "Europe", in: "Country")
		let before = worksheet
		let country = worksheet.named("Country")
		let deleted = try worksheet.deleteItems(Set(country.leaves(of: europe)), in: country.id)
		#expect(deleted.dataCellCount == 6)
		let inverse = worksheet.apply(deleted.edit)
		#expect(worksheet.named("Country").groups.isEmpty)
		#expect(worksheet.itemNames(worksheet.named("Country")) == ["Canada", "Japan"])
		worksheet.apply(inverse)
		#expect(worksheet == before)
	}

	@Test func deletingTheSummaryKeepsTheGroup() throws {
		var worksheet = try makeCountryModel().worksheets[0]
		let europe = try worksheet.group(["France", "Germany"], in: "Country", as: "Europe")
		let total = try worksheet.addSummary(.total, to: "Europe", in: "Country")
		worksheet.apply(try worksheet.deleteItems([total], in: worksheet.named("Country").id).edit)
		#expect(worksheet.named("Country").group(europe)?.summary == nil)
		#expect(worksheet.named("Country").hasConsistentGroups())
	}

	@Test func aGroupWithASummaryRefusesASecond() throws {
		var worksheet = try makeCountryModel().worksheets[0]
		_ = try worksheet.group(["France", "Germany"], in: "Country", as: "Europe")
		_ = try worksheet.addSummary(.total, to: "Europe", in: "Country")
		#expect(throws: OperationError.hasSummary) {
			try worksheet.addGroupSummary(.average, to: worksheet.groupID("Europe", in: "Country"), in: worksheet.named("Country").id)
		}
	}

	@Test func fileKeepsGroupsAndCollapsedGroups() throws {
		var model = try makeCountryModel()
		var worksheet = model.worksheets[0]
		let europe = try worksheet.group(["France", "Germany"], in: "Country", as: "Europe")
		_ = try worksheet.addSummary(.total, to: "Europe", in: "Country")
		worksheet.apply(try #require(try worksheet.setCollapsed([europe], in: worksheet.named("Country").id, view: worksheet.views[0].id, collapsed: true)))
		model.worksheets[0] = worksheet
		let read = try FileFormat.decode(try FileFormat.encode(model))
		#expect(read == model)
	}

	@Test func fileWithBrokenGroupsIsRefused() throws {
		var model = try makeCountryModel()
		model.worksheets[0].categories[2].items[0].group = GroupID()
		#expect(throws: FileFormatError.unreadable) {
			try FileFormat.decode(try FileFormat.encode(model))
		}
	}
}

struct GroupSummaryTests {
	/// T6: France and Germany grouped as Europe with a Total.
	@Test func europeTotal() throws {
		var worksheet = try makeCountryModel().worksheets[0]
		worksheet.apply(.setFormulas(worksheet.formulasSettingText("Next Year = This Year * 1.2", at: 0)))
		let country = worksheet.named("Country").id
		let created = try worksheet.createGroup(items: [worksheet.item("France"), worksheet.item("Germany")], groups: [], in: country)
		worksheet.apply(created.edit)
		#expect(worksheet.named("Country").group(created.group)?.name == "Group C5")
		worksheet.apply(try #require(try worksheet.renameGroup(created.group, in: country, to: "Europe")))
		let total = try worksheet.addSummary(.total, to: "Europe", in: "Country")
		let category = worksheet.named("Country")
		#expect(category.leaves(of: created.group).last == total)
		#expect(category.group(created.group)?.summary == total)
		#expect(worksheet.formulaTexts == ["Next Year = This Year * 1.2", "Europe.Total = GROUPSUM(Europe)"])
		#expect(worksheet.formulas.last?.text == "")
		let calculation = calculated(worksheet)
		#expect(calculation.checks.values.allSatisfy { $0.status == .checked })
		let expected: [(String, Double, Double)] = [("Planes", 745, 894), ("Trains", 890, 1068), ("Automobiles", 535, 642)]
		for (travel, thisYear, nextYear) in expected {
			#expect(worksheet.shown(calculation, worksheet.item(travel), worksheet.item("This Year"), total) == thisYear, "\(travel)")
			#expect(worksheet.shown(calculation, worksheet.item(travel), worksheet.item("Next Year"), total) == nextYear, "\(travel)")
		}
	}

	/// T12: group sums leave out the totals of the subgroups.
	@Test func groupSumDoesNotCountSubtotalsTwice() throws {
		let sheet = try makeKellySheet()
		#expect(sheet.formulaTexts == ["Jan.Total = GROUPSUM(Jan)", "Feb.Total = GROUPSUM(Feb)", "Kelly.Total = GROUPSUM(Kelly)"])
		let calculation = calculated(sheet)
		let sales = sheet.item("Sales")
		#expect(sheet.shown(calculation, sheet.itemID("Kelly.Jan.Total", in: "Accounts"), sales) == 300)
		#expect(sheet.shown(calculation, sheet.itemID("Kelly.Feb.Total", in: "Accounts"), sales) == 50)
		#expect(sheet.shown(calculation, sheet.itemID("Kelly.Total", in: "Accounts"), sales) == 350)
		var summed = sheet
		summed.apply(.setFormulas(sheet.formulasSettingText("Kelly.Total = SUM(Kelly)", at: 2)))
		let sum = calculated(summed)
		#expect(summed.shown(sum, summed.itemID("Kelly.Total", in: "Accounts"), sales) == 700)
	}

	@Test func aValueEnteredOverASubtotalCountsAsData() throws {
		var sheet = try makeKellySheet()
		sheet.apply(.setCells([CellKey([sheet.itemID("Kelly.Feb.Total", in: "Accounts"), sheet.item("Sales")]): .number(1000)]))
		let calculation = calculated(sheet)
		// 100 + 200 + 50 + 1000; Jan.Total is still left out.
		#expect(sheet.shown(calculation, sheet.itemID("Kelly.Total", in: "Accounts"), sheet.item("Sales")) == 1350)
		// Taking the entry away again recalculates the total incrementally.
		let key = CellKey([sheet.itemID("Kelly.Feb.Total", in: "Accounts"), sheet.item("Sales")])
		sheet.apply(.setCells([key: nil]))
		calculation.recalculate(changed: [key], in: sheet)
		#expect(sheet.shown(calculation, sheet.itemID("Kelly.Total", in: "Accounts"), sheet.item("Sales")) == 350)
	}

	/// T12: a custom summary with a formula of its own.
	@Test func customSummary() throws {
		var sheet = makeSheet([("Line", ["Rent", "Wages", "Budget"]), ("Period", ["Q1"])])
		_ = try sheet.group(["Rent", "Wages"], in: "Line", as: "Expenses")
		_ = try sheet.addSummary(.total, to: "Expenses", in: "Line")
		_ = try sheet.group(["Expenses", "Budget"], in: "Line", as: "Actual to Plan")
		let custom = try sheet.addSummary(.custom, to: "Actual to Plan", in: "Line")
		#expect(sheet.named("Line").item(custom)?.name == "Custom")
		#expect(sheet.formulaTexts == ["Expenses.Total = GROUPSUM(Expenses)"])
		sheet.apply(try #require(try sheet.renameItem(custom, in: sheet.named("Line").id, to: "Variance")))
		sheet.apply(.setFormulas(sheet.formulasSettingText("Variance = Budget - Expenses.Total", at: 1)))
		sheet.enter(["Rent": 100, "Wages": 200, "Budget": 250], at: "Q1")
		let calculation = calculated(sheet)
		#expect(sheet.shown(calculation, sheet.itemID("Actual to Plan.Expenses.Total", in: "Line"), sheet.item("Q1")) == 300)
		#expect(sheet.shown(calculation, custom, sheet.item("Q1")) == -50)
	}

	@Test(arguments: [
		(SummaryKind.total, "GROUPSUM"), (.average, "GROUPAVG"), (.minimum, "GROUPMIN"),
		(.maximum, "GROUPMAX"), (.count, "GROUPCOUNT"), (.standardDeviation, "GROUPSTD"),
	])
	func summaryFormulaPerKind(kind: SummaryKind, function: String) throws {
		var sheet = makeSheet([("Line", ["A", "B"]), ("Column", ["C"])])
		_ = try sheet.group(["A", "B"], in: "Line", as: "G")
		_ = try sheet.addSummary(kind, to: "G", in: "Line")
		let name = Names.formulaSpelling(kind.itemName)
		#expect(sheet.formulaTexts == ["G.\(name) = \(function)(G)"])
		#expect(calculated(sheet).checks.values.allSatisfy { $0.status == .checked })
	}

	/// T14: the balance sheet with nested group sums.
	@Test func balanceSheet() throws {
		let accounts = ["Cash", "Accounts Receivable", "Inventories", "Vendor Deposits Made", "Plant", "Property", "Equipment", "Other", "Depreciation"]
		var sheet = makeSheet([("Accounts", accounts), ("Period", ["Period1", "Period2"])])
		_ = try sheet.group(Array(accounts[0..<4]), in: "Accounts", as: "Current Assets")
		_ = try sheet.addSummary(.total, to: "Current Assets", in: "Accounts")
		_ = try sheet.group(Array(accounts[4...]), in: "Accounts", as: "Noncurrent Assets")
		_ = try sheet.addSummary(.total, to: "Noncurrent Assets", in: "Accounts")
		_ = try sheet.group(["Current Assets", "Noncurrent Assets"], in: "Accounts", as: "Assets")
		_ = try sheet.addSummary(.total, to: "Assets", in: "Accounts")
		_ = try sheet.group(["Assets"], in: "Accounts", as: "Balance Sheet")
		sheet.enter(["Cash": 200000], at: "Period1")
		sheet.enter(["Cash": 10326, "Accounts Receivable": 60000, "Inventories": 27600, "Vendor Deposits Made": 10000, "Plant": 250000, "Property": 100000, "Equipment": 75000, "Other": 0, "Depreciation": -40000], at: "Period2")
		#expect(sheet.formulaTexts == ["Current Assets.Total = GROUPSUM(Current Assets)", "Noncurrent Assets.Total = GROUPSUM(Noncurrent Assets)", "Assets.Total = GROUPSUM(Assets)"])
		let calculation = calculated(sheet)
		let expected: [(String, Double, Double)] = [
			("Balance Sheet.Assets.Current Assets.Total", 200000, 107926),
			("Balance Sheet.Assets.Noncurrent Assets.Total", 0, 385000),
			("Balance Sheet.Assets.Total", 200000, 492926),
		]
		for (path, first, second) in expected {
			let item = sheet.itemID(path, in: "Accounts")
			#expect(sheet.shown(calculation, item, sheet.item("Period1")) == first, "\(path)")
			#expect(sheet.shown(calculation, item, sheet.item("Period2")) == second, "\(path)")
		}
	}

	@Test func groupStatistics() throws {
		var sheet = makeSheet([("Line", ["A", "B", "C", "D", "Avg", "Count", "Max", "Min"]), ("Column", ["V"])], formulas: [
			"Avg = GROUPAVG(G)", "Count = GROUPCOUNT(G)", "Max = GROUPMAX(G)", "Min = GROUPMIN(G)",
		])
		_ = try sheet.group(["A", "B", "C", "D"], in: "Line", as: "G")
		sheet.enter(["A": 10, "D": 20], at: "V")
		sheet.apply(.setCells([sheet.cell("B", "V"): .text("x")]))
		let calculation = calculated(sheet)
		#expect(number(calculation.value(at: sheet.cell("Avg", "V"), in: sheet)) == 10)
		#expect(number(calculation.value(at: sheet.cell("Count", "V"), in: sheet)) == 3)
		#expect(number(calculation.value(at: sheet.cell("Max", "V"), in: sheet)) == 20)
		#expect(number(calculation.value(at: sheet.cell("Min", "V"), in: sheet)) == 0)
	}

	@Test func groupFunctionsTakeACategoryAndSkipItsSubtotals() throws {
		var sheet = try makeKellySheet()
		let totals = sheet.formulas.filter { !$0.text.isEmpty }
		sheet.apply(.setFormulas(sheet.formulasSettingText("Sales:Kelly.Total = GROUPSUM(Accounts)", at: totals.count - 1)))
		let calculation = calculated(sheet)
		#expect(sheet.shown(calculation, sheet.itemID("Kelly.Total", in: "Accounts"), sheet.item("Sales")) == 350)
	}

	@Test func statisticsWithoutEnoughValues() throws {
		var sheet = makeSheet([("Line", ["A", "B", "Avg", "Std", "Var", "Stds", "Vars", "Max", "Min"]), ("Column", ["V"])], formulas: [
			"Avg = GROUPAVG(G)", "Std = GROUPSTD(G)", "Var = GROUPVAR(G)", "Stds = GROUPSTDS(G)", "Vars = GROUPVARS(G)", "Max = GROUPMAX(G)", "Min = GROUPMIN(G)",
		])
		_ = try sheet.group(["A", "B"], in: "Line", as: "G")
		let empty = calculated(sheet)
		for name in ["Avg", "Std", "Var", "Stds", "Vars"] {
			#expect(empty.value(at: sheet.cell(name, "V"), in: sheet) == .error, "\(name)")
		}
		#expect(number(empty.value(at: sheet.cell("Max", "V"), in: sheet)) == 0)
		#expect(number(empty.value(at: sheet.cell("Min", "V"), in: sheet)) == 0)
		sheet.enter(["A": 3], at: "V")
		let one = calculated(sheet)
		#expect(number(one.value(at: sheet.cell("Std", "V"), in: sheet)) == 0)
		#expect(one.value(at: sheet.cell("Stds", "V"), in: sheet) == .error)
		#expect(one.value(at: sheet.cell("Vars", "V"), in: sheet) == .error)
	}

	@Test func groupDeviationAndVariance() throws {
		let values: [Double] = [2, 4, 4, 4, 5, 5, 7, 9]
		let names = values.indices.map { "N\($0)" }
		var sheet = makeSheet([("Line", names + ["Std", "Stds", "Var", "Vars"]), ("Column", ["V"])], formulas: [
			"Std = GROUPSTD(G)", "Stds = GROUPSTDS(G)", "Var = GROUPVAR(G)", "Vars = GROUPVARS(G)",
		])
		_ = try sheet.group(names, in: "Line", as: "G")
		sheet.enter(Dictionary(uniqueKeysWithValues: zip(names, values)), at: "V")
		let calculation = calculated(sheet)
		func shown(_ name: String) -> Double {
			number(calculation.value(at: sheet.cell(name, "V"), in: sheet)) ?? .nan
		}
		#expect(shown("Std") == 2)
		#expect(abs(shown("Stds") - 2.138090) < 0.0000005)
		#expect(shown("Var") == 4)
		#expect(abs(shown("Vars") - 4.571429) < 0.0000005)
	}
}

struct GroupFormulaTests {
	@Test func aNameSharedByMembersOfSeveralGroupsNeedsItsGroup() throws {
		var sheet = try makeKellySheet()
		// Kelly's own Total is less nested than those of Jan and Feb.
		#expect(check("Total = 1", in: sheet) == nil)
		_ = try sheet.apply(sheet.ungroup([sheet.groupID("Kelly", in: "Accounts")], in: sheet.named("Accounts").id))
		_ = sheet.apply(try sheet.deleteItems([sheet.itemID("Total", in: "Accounts")], in: sheet.named("Accounts").id).edit)
		#expect(check("Total = 1", in: sheet) == .ambiguousName("Total", example: "Jan.Total"))
		#expect(check("Feb.Total = 1", in: sheet) == nil)
		#expect(check("Mar.Total = 1", in: sheet) == .unknownName("Mar", suggestion: nil))
	}

	@Test func renamingAGroupRewritesItsNames() throws {
		var worksheet = try makeCountryModel().worksheets[0]
		let europe = try worksheet.group(["France", "Germany"], in: "Country", as: "Europe")
		_ = try worksheet.addSummary(.total, to: "Europe", in: "Country")
		worksheet.apply(try #require(try worksheet.renameGroup(europe, in: worksheet.named("Country").id, to: "EU West")))
		#expect(worksheet.formulaTexts == ["EU West.Total = GROUPSUM(EU West)"])
	}

	@Test func renamingASubtotalRewritesOnlyItsOwnName() throws {
		var sheet = try makeKellySheet()
		sheet.apply(try #require(try sheet.renameItem(sheet.itemID("Kelly.Jan.Total", in: "Accounts"), in: sheet.named("Accounts").id, to: "Sum")))
		#expect(sheet.formulaTexts == ["Jan.Sum = GROUPSUM(Jan)", "Feb.Total = GROUPSUM(Feb)", "Kelly.Total = GROUPSUM(Kelly)"])
	}

	/// T12: ungrouping rewrites a group's name as the range of its members.
	@Test func ungroupRewritesTheGroupAsARange() throws {
		var sheet = try makeKellySheet()
		let kelly = sheet.groupID("Kelly", in: "Accounts")
		let before = sheet
		let inverse = sheet.apply(try sheet.ungroup([kelly], in: sheet.named("Accounts").id))
		#expect(sheet.formulaTexts == ["Jan.Total = GROUPSUM(Jan)", "Feb.Total = GROUPSUM(Feb)", "Total = GROUPSUM(Jan .. Feb)"])
		let accounts = sheet.named("Accounts")
		#expect(accounts.groups.count == 2)
		let total = sheet.itemID("Total", in: "Accounts")
		#expect(!accounts.isSummary(total))
		let calculation = calculated(sheet)
		#expect(calculation.checks.values.allSatisfy { $0.status == .checked })
		#expect(sheet.shown(calculation, total, sheet.item("Sales")) == 350)
		sheet.apply(inverse)
		#expect(sheet == before)
	}

	@Test func ungroupRefusesTwoMembersWithOneName() throws {
		var sheet = makeSheet([("Line", ["A", "B"]), ("Column", ["C"])])
		_ = try sheet.group(["A"], in: "Line", as: "G")
		_ = try sheet.addSummary(.total, to: "G", in: "Line")
		_ = try sheet.group(["B"], in: "Line", as: "H")
		_ = try sheet.addSummary(.total, to: "H", in: "Line")
		#expect(throws: OperationError.name(.inUse("Total"))) {
			try sheet.ungroup([sheet.groupID("G", in: "Line"), sheet.groupID("H", in: "Line")], in: sheet.named("Line").id)
		}
	}

	@Test func pointingAtGroupsWritesTheShortestPath() throws {
		let sheet = try makeKellySheet()
		let accounts = sheet.named("Accounts")
		let jan = sheet.groupID("Kelly.Jan", in: "Accounts")
		#expect(sheet.referenceText(for: .items(ItemSelection(category: accounts, group: jan))) == "Jan")
		let janTotal = sheet.itemID("Kelly.Jan.Total", in: "Accounts")
		#expect(sheet.referenceText(for: .items(ItemSelection(category: accounts.id, item: janTotal))) == "Jan.Total")
		#expect(sheet.referenceText(for: .items(ItemSelection(category: accounts.id, item: sheet.itemID("Kelly.Total", in: "Accounts")))) == "Total")
		#expect(sheet.referenceText(for: .cell(CellKey([janTotal, sheet.item("Sales")]))) == "Sales:Jan.Total")
	}

	@Test func aGroupOnTheLeftCoversAllItsLeaves() throws {
		var sheet = makeSheet([("Line", ["A", "B", "C"]), ("Column", ["V"])], formulas: ["G = 5"])
		_ = try sheet.group(["A", "B"], in: "Line", as: "G")
		let calculation = calculated(sheet)
		#expect(number(calculation.value(at: sheet.cell("A", "V"), in: sheet)) == 5)
		#expect(number(calculation.value(at: sheet.cell("B", "V"), in: sheet)) == 5)
		#expect(calculation.value(at: sheet.cell("C", "V"), in: sheet) == nil)
	}
}

struct GroupLayoutTests {
	/// T6 arrangement: Country outer in the rows with Travel inside.
	func europeSheet() throws -> Worksheet {
		var worksheet = try makeCountryModel().worksheets[0]
		_ = try worksheet.group(["France", "Germany"], in: "Country", as: "Europe")
		_ = try worksheet.addSummary(.total, to: "Europe", in: "Country")
		return worksheet
	}

	@Test func groupNamesHaveABandOfTheirOwn() throws {
		let worksheet = try europeSheet()
		let layout = ViewLayout(worksheet: worksheet, view: worksheet.views[0])
		#expect(layout.bandCount(.rows) == 3)
		#expect(layout.rows.count == 15)
		let europe = worksheet.groupID("Europe", in: "Country")
		let names = layout.headerNames(.rows, entries: 0..<15)
		let group = try #require(names.first { $0.member == .group(europe) })
		#expect(group.start == 6 && group.count == 9 && group.bands == 0...0)
		let canada = try #require(names.first { $0.member == .item(worksheet.item("Canada")) })
		#expect(canada.bands == 0...1)
		let france = try #require(names.first { $0.member == .item(worksheet.item("France")) })
		#expect(france.bands == 1...1)
		#expect(layout.headerName(.rows, band: 0, entry: 7)?.member == .group(europe))
		#expect(layout.headerName(.rows, band: 0, entry: 1)?.member == .item(worksheet.item("Canada")))
		#expect(layout.headerName(.rows, band: 2, entry: 7)?.member == .item(worksheet.item("Trains")))
	}

	@Test func aCollapsedGroupShowsOnlyItsSummary() throws {
		var worksheet = try europeSheet()
		let europe = worksheet.groupID("Europe", in: "Country")
		let country = worksheet.named("Country").id
		worksheet.apply(try #require(try worksheet.setCollapsed([europe], in: country, view: worksheet.views[0].id, collapsed: true)))
		let layout = ViewLayout(worksheet: worksheet, view: worksheet.views[0])
		#expect(layout.rows.count == 9)
		#expect(!layout.isShown(worksheet.item("France"), in: country))
		#expect(layout.isShown(worksheet.itemID("Europe.Total", in: "Country"), in: country))
		#expect(layout.collapsed == [europe])
	}

	@Test func onlyAGroupWithASummaryCollapses() throws {
		var worksheet = try makeCountryModel().worksheets[0]
		let europe = try worksheet.group(["France", "Germany"], in: "Country", as: "Europe")
		#expect(throws: OperationError.noSummary) {
			try worksheet.setCollapsed([europe], in: worksheet.named("Country").id, view: worksheet.views[0].id, collapsed: true)
		}
	}

	@Test func selectingAGroupMarksItsNameAndLeaves() throws {
		let worksheet = try europeSheet()
		let europe = worksheet.groupID("Europe", in: "Country")
		let layout = ViewLayout(worksheet: worksheet, view: worksheet.views[0])
		let selection = Selection.items(ItemSelection(category: worksheet.named("Country"), group: europe, occurrence: 6))
		let coverage = SelectionCoverage(selection: selection, layout: layout, worksheet: worksheet)
		let names = layout.headerNames(.rows, entries: 0..<15)
		#expect(coverage.mark(.rows, name: names.first { $0.member == .group(europe) }!) == .selected)
		#expect(coverage.mark(.rows, name: names.first { $0.member == .item(worksheet.item("France")) }!) == .selected)
		#expect(coverage.mark(.rows, name: names.first { $0.member == .item(worksheet.item("Japan")) }!) == HeaderMark.none)
		#expect(worksheet.selectionName(selection) == "Europe")
	}
}
