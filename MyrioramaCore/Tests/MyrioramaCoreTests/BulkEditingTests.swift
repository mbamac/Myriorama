// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation
import Testing
@testable import MyrioramaCore

private let english = Locale(identifier: "en_US")
private let recognizer = EntryRecognizer(locale: english, currentYear: 2026)

private extension Worksheet {
	func names(of category: Int) -> [String] {
		categories[category].items.map(\.name)
	}

	func itemID(_ name: String) -> ItemID {
		categories.lazy.flatMap(\.items).first { $0.name == name }!.id
	}

	var firstView: SheetView {
		views[0]
	}

	var layout: ViewLayout {
		ViewLayout(worksheet: self, view: views[0])
	}

	mutating func put(_ value: CellValue, at names: String...) {
		apply(.setCells([cellKey(names): value]))
	}
}

private func block(_ rows: [[Double?]]) -> CellBlock {
	CellBlock(values: rows.map { $0.map { $0.map { ClipValue(.number($0)) } } })
}

// MARK: Clipboard of cells

struct CellClipboardTests {
	/// Values pasted over calculated cells cover their results, and the
	/// formulas computing from them follow.
	@Test func pastingOverCalculatedCellsCreatesDataOverlapAndRecalculatesFollowers() throws {
		var sheet = makeSheet([("Product", ["Cola", "Rootbeer"]), ("Quarters", ["Q1", "Q2", "Q3", "Q4"])], formulas: [
			"Cola:Quarters[THIS] = Cola:Quarters[PREV]*1.1",
			"Rootbeer:Quarters[THIS] = Rootbeer:Quarters[PREV]*1.1",
		])
		sheet.enter(["Cola": 300, "Rootbeer": 200], at: "Q1")
		let quarters = ["Q1", "Q2", "Q3", "Q4"]
		var calculation = calculated(sheet)
		#expect(rounded(values(calculation, sheet, quarters, at: "Cola"), places: 4) == [300, 330, 363, 399.3])
		#expect(rounded(values(calculation, sheet, quarters, at: "Rootbeer"), places: 4) == [200, 220, 242, 266.2])

		let pasted = sheet.pasting(block([[400], [275]]), at: sheet.cell("Cola", "Q2"), layout: sheet.layout, view: sheet.firstView, options: PasteOptions()) { calculation.value(at: $0, in: sheet) }
		#expect(!pasted.truncated)
		sheet.apply(try #require(pasted.edit))
		calculation = calculated(sheet)
		#expect(rounded(values(calculation, sheet, quarters, at: "Cola"), places: 4) == [300, 400, 440, 484])
		#expect(rounded(values(calculation, sheet, quarters, at: "Rootbeer"), places: 4) == [200, 275, 302.5, 332.75])
	}

	@Test func copiedBlockHoldsShownValuesAndStyles() {
		var sheet = makeSheet([("Row", ["A", "B"]), ("Column", ["X", "Y"])], formulas: ["Y = X * 2"])
		sheet.enter(["A": 1, "B": 2], at: "X")
		sheet.apply(sheet.styling(cells: [sheet.cell("A", "X")], in: sheet.firstView, with: Style(bold: true))!)
		let calculation = calculated(sheet)
		let copied = sheet.cellBlock(rows: [0, 1], columns: [0, 1], pages: [], layout: sheet.layout, view: sheet.firstView) { calculation.value(at: $0, in: sheet) }
		#expect(copied.values.map { $0.map { number($0?.value) } } == [[1, 2], [2, 4]])
		#expect(copied.styles?[0][0].bold == true)
		#expect(copied.styles?[1][1].bold == false)
	}

	@Test func pasteIsCutToTheGrid() {
		let sheet = makeSheet([("Row", ["A", "B"]), ("Column", ["X", "Y"])])
		let pasted = sheet.pasting(block([[1, 2, 3], [4, 5, 6], [7, 8, 9]]), at: sheet.cell("B", "Y"), layout: sheet.layout, view: sheet.firstView, options: PasteOptions()) { sheet.cells[$0] }
		#expect(pasted.truncated)
		#expect(pasted.keys == [sheet.cell("B", "Y")])
		var result = sheet
		result.apply(pasted.edit!)
		#expect(result.cells[sheet.cell("B", "Y")] == .number(1))
		#expect(result.cells.count == 1)
	}

	/// Each `Paste values` mode, text and empty cells counting as 0 for
	/// adding and subtracting.
	@Test func pasteSpecialValueModes() {
		var sheet = makeSheet([("Row", ["A", "B"]), ("Column", ["X", "Y"])])
		sheet.put(.number(10), at: "A", "X")
		sheet.put(.text("ten"), at: "A", "Y")
		sheet.put(.number(10), at: "B", "X")
		let source = block([[1, 2], [3, nil]])
		func paste(_ operation: PasteOperation) -> [CellValue?] {
			let pasted = sheet.pasting(source, at: sheet.cell("A", "X"), layout: sheet.layout, view: sheet.firstView, options: PasteOptions(styles: false, operation: operation)) { sheet.cells[$0] }
			var result = sheet
			if let edit = pasted.edit {
				result.apply(edit)
			}
			return [result.cells[sheet.cell("A", "X")], result.cells[sheet.cell("A", "Y")], result.cells[sheet.cell("B", "X")], result.cells[sheet.cell("B", "Y")]]
		}
		#expect(paste(.replace) == [.number(1), .number(2), .number(3), nil])
		#expect(paste(.add) == [.number(11), .number(2), .number(13), .number(0)])
		#expect(paste(.subtract) == [.number(9), .number(-2), .number(7), .number(0)])
		#expect(paste(.emptyCellsOnly) == [.number(10), .text("ten"), .number(10), nil])
	}

	@Test func pasteSpecialIntoEmptyCellsFillsOnlyEmptyOnes() {
		var sheet = makeSheet([("Row", ["A", "B"]), ("Column", ["X", "Y"])])
		sheet.put(.number(10), at: "A", "X")
		let pasted = sheet.pasting(block([[1, 2], [3, 4]]), at: sheet.cell("A", "X"), layout: sheet.layout, view: sheet.firstView, options: PasteOptions(operation: .emptyCellsOnly)) { sheet.cells[$0] }
		var result = sheet
		result.apply(pasted.edit!)
		#expect(result.cells[sheet.cell("A", "X")] == .number(10))
		#expect(result.cells[sheet.cell("B", "Y")] == .number(4))
	}

	@Test func pasteSpecialTransposesRowsAndColumns() {
		let sheet = makeSheet([("Row", ["A", "B"]), ("Column", ["X", "Y"])])
		let pasted = sheet.pasting(block([[1, 2]]), at: sheet.cell("A", "X"), layout: sheet.layout, view: sheet.firstView, options: PasteOptions(transpose: true)) { sheet.cells[$0] }
		var result = sheet
		result.apply(pasted.edit!)
		#expect(result.cells[sheet.cell("A", "X")] == .number(1))
		#expect(result.cells[sheet.cell("B", "X")] == .number(2))
		#expect(result.cells[sheet.cell("A", "Y")] == nil)

		// Transposed and added, cut at the bottom edge.
		var filled = sheet
		filled.put(.number(5), at: "B", "X")
		let added = filled.pasting(block([[1, 2, 3]]), at: filled.cell("A", "X"), layout: filled.layout, view: filled.firstView, options: PasteOptions(operation: .add, transpose: true)) { filled.cells[$0] }
		#expect(added.truncated)
		filled.apply(added.edit!)
		#expect(filled.cells[filled.cell("B", "X")] == .number(7))
	}

	/// Styles alone change no value; values alone keep the target's style.
	@Test func pasteSpecialStylesAndValuesSeparately() {
		var sheet = makeSheet([("Row", ["A", "B"]), ("Column", ["X", "Y"])])
		sheet.put(.number(5), at: "B", "Y")
		var bold = Style.defaults(font: .standard)
		bold.bold = true
		let source = CellBlock(values: [[ClipValue(.number(1))]], styles: [[bold]])
		let stylesOnly = sheet.pasting(source, at: sheet.cell("B", "Y"), layout: sheet.layout, view: sheet.firstView, options: PasteOptions(values: false, styles: true)) { sheet.cells[$0] }
		var styled = sheet
		styled.apply(stylesOnly.edit!)
		#expect(styled.cells[sheet.cell("B", "Y")] == .number(5))
		#expect(StyleResolver(set: styled.styles, worksheet: styled).style(for: sheet.cell("B", "Y")).bold == true)

		let valuesOnly = sheet.pasting(source, at: sheet.cell("B", "Y"), layout: sheet.layout, view: sheet.firstView, options: PasteOptions(values: true, styles: false)) { sheet.cells[$0] }
		var valued = sheet
		valued.apply(valuesOnly.edit!)
		#expect(valued.cells[sheet.cell("B", "Y")] == .number(1))
		#expect(valued.styles == sheet.styles)

		// The default look pasted onto default cells adds no rule.
		let plain = CellBlock(values: [[nil]], styles: [[Style.defaults(font: .standard)]])
		#expect(sheet.pasting(plain, at: sheet.cell("A", "X"), layout: sheet.layout, view: sheet.firstView, options: PasteOptions(values: false)) { sheet.cells[$0] }.edit == nil)
	}
}

// MARK: Text for other programs

struct TabSeparatedTextTests {
	@Test func blockBecomesTabSeparatedText() {
		let block = CellBlock(values: [
			[ClipValue(.number(1.5)), ClipValue(.text("a\tb")), nil],
			[ClipValue(.text("say \"hi\"")), ClipValue(.na), ClipValue(.blank)],
		])
		#expect(Clipboard.text(of: block, locale: english) == "1.5\t\"a\tb\"\t\n\"say \"\"hi\"\"\"\tNA\t")
	}

	@Test func textThatLooksLikeANumberStaysText() {
		let block = CellBlock(values: [[ClipValue(.text("123")), ClipValue(.number(-0.25))]])
		#expect(Clipboard.text(of: block, locale: english) == "123\t-0.25")
	}

	@Test func fieldsOfTextWithQuotesAndLineBreaks() {
		#expect(Clipboard.fields(of: "a\tb\r\nc\t\"d\ne\"\n") == [["a", "b"], ["c", "d\ne"]])
		#expect(Clipboard.fields(of: "\"x\"\"y\"\t1\n2") == [["x\"y", "1"], ["2", ""]])
		#expect(Clipboard.fields(of: "") == [])
	}

	@Test func textFromOtherProgramsIsReadAsTyped() throws {
		let block = try #require(Clipboard.block(fromText: "1,234.5\tSales\n\t3/1/93", recognizer: recognizer))
		#expect(block.values[0][0]?.value == .number(1234.5))
		#expect(block.values[0][1]?.value == .text("Sales"))
		#expect(block.values[1][0] == nil)
		#expect(number(block.values[1][1]?.value) == Double(DateSerial.serial(year: 1993, month: 3, day: 1)!))
	}

	@Test func clipContentRoundTrips() throws {
		let content = ClipContent.cells(CellBlock(values: [[ClipValue(.number(2)), ClipValue(.error), nil]], styles: [[Style(bold: true), Style(), Style(format: .code("0.00"))]]))
		#expect(Clipboard.decode(try Clipboard.encode(content)) == content)
		let names = ClipContent.formulas(["A = B", ""])
		#expect(Clipboard.decode(try Clipboard.encode(names)) == names)
	}
}

// MARK: Clipboard of items

struct ItemClipboardTests {
	func productSheet() -> Worksheet {
		var sheet = makeSheet([("Product", ["A", "B", "C"]), ("Quarter", ["Q1", "Q2"])], formulas: ["C = A + B"])
		sheet.enter(["A": 1, "B": 2, "C": 3], at: "Q1")
		sheet.enter(["A": 10, "B": 20, "C": 30], at: "Q2")
		return sheet
	}

	/// Cut and paste in the same worksheet moves the item: the same
	/// identity, the same cells, and formulas find it again.
	@Test func cutAndPasteWithinWorksheetKeepsItemIdentity() throws {
		var sheet = productSheet()
		let product = sheet.categories[0].id
		let b = sheet.itemID("B")
		let clip = sheet.itemClip([b], in: product, cut: true)
		sheet.apply(try sheet.deleteItems([b], in: product).edit)
		#expect(sheet.names(of: 0) == ["A", "C"])
		// Cut and not pasted, the formula's name is unknown.
		#expect(check("C = A + B", in: sheet) != nil)
		let pasted = sheet.pastingItems(clip, after: sheet.itemID("C"), in: product)
		sheet.apply(pasted.edit)
		#expect(pasted.items == [b])
		#expect(!pasted.partial)
		#expect(sheet.names(of: 0) == ["A", "C", "B"])
		#expect(sheet.cells[sheet.cell("B", "Q2")] == .number(20))
		#expect(check("C = A + B", in: sheet) == nil)
	}

	@Test func copyAndPasteMakesNewItemsWithCopiedCells() {
		var sheet = productSheet()
		let product = sheet.categories[0].id
		let a = sheet.itemID("A")
		sheet.apply(sheet.styling(cells: [sheet.cell("A", "Q1")], in: sheet.firstView, with: Style(italic: true))!)
		let clip = sheet.itemClip([a], in: product, cut: false)
		let pasted = sheet.pastingItems(clip, after: sheet.itemID("C"), in: product)
		sheet.apply(pasted.edit)
		#expect(sheet.names(of: 0) == ["A", "B", "C", "A 2"])
		#expect(pasted.items[0] != a)
		#expect(sheet.cells[sheet.cell("A 2", "Q1")] == .number(1))
		#expect(sheet.cells[sheet.cell("A 2", "Q2")] == .number(10))
		// The copy takes its original's styles.
		#expect(StyleResolver(set: sheet.styles, worksheet: sheet).style(for: sheet.cell("A 2", "Q1")).italic == true)

		// Pasted again: the next free suffix.
		sheet.apply(sheet.pastingItems(clip, after: sheet.itemID("C"), in: product).edit)
		#expect(sheet.names(of: 0) == ["A", "B", "C", "A 3", "A 2"])
	}

	/// Pasted into another category, cells follow the other categories by
	/// position.
	@Test func pastingIntoAnotherCategoryPlacesCellsByPosition() {
		var sheet = makeSheet([("Product", ["A", "B"]), ("Quarter", ["Q1", "Q2"])])
		sheet.enter(["A": 1], at: "Q1")
		sheet.enter(["A": 2], at: "Q2")
		let clip = sheet.itemClip([sheet.itemID("A")], in: sheet.categories[0].id, cut: false)
		let pasted = sheet.pastingItems(clip, after: sheet.itemID("Q2"), in: sheet.categories[1].id)
		sheet.apply(pasted.edit)
		#expect(!pasted.partial)
		let new = pasted.items[0]
		#expect(sheet.cells[CellKey([sheet.itemID("A"), new])] == .number(1))
		#expect(sheet.cells[CellKey([sheet.itemID("B"), new])] == .number(2))
	}

	@Test func pastingIntoAnotherCategoryOfOtherSizeIsPartial() {
		var sheet = makeSheet([("Product", ["A", "B", "C"]), ("Quarter", ["Q1", "Q2"])])
		sheet.enter(["A": 1], at: "Q1")
		sheet.enter(["A": 2], at: "Q2")
		let clip = sheet.itemClip([sheet.itemID("A")], in: sheet.categories[0].id, cut: false)
		let pasted = sheet.pastingItems(clip, after: sheet.itemID("Q2"), in: sheet.categories[1].id)
		#expect(pasted.partial)
		sheet.apply(pasted.edit)
		#expect(sheet.cells[CellKey([sheet.itemID("B"), pasted.items[0]])] == .number(2))
	}

	/// Pasted into another worksheet, items bring the styles of their names,
	/// their sizes and the look of their cells.
	@Test func itemsPastedElsewhereBringTheirStyles() throws {
		var source = productSheet()
		let a = source.itemID("A")
		let product = source.categories[0].id
		source.apply(source.styling(cells: [source.cell("A", "Q1")], in: source.firstView, with: Style(italic: true))!)
		var set = source.styles
		set.names[NameKey(item: a, area: .rows)] = Style(bold: true)
		set.rowHeights[a] = 30
		source.apply(.setStyles(nil, set))
		let clip = source.itemClip([a], in: product, cut: false)

		var target = makeSheet([("Drink", ["Tea"]), ("Quarter", ["Q1", "Q2"])])
		let pasted = target.pastingItems(clip, after: target.itemID("Tea"), in: target.categories[0].id)
		target.apply(pasted.edit)
		let copy = pasted.items[0]
		let resolver = StyleResolver(set: target.styles, worksheet: target)
		#expect(resolver.style(for: target.cell("A", "Q1")).italic == true)
		#expect(resolver.style(for: target.cell("A", "Q2")).italic == false)
		#expect(target.styles.names[NameKey(item: copy, area: .rows)]?.bold == true)
		#expect(target.styles.rowHeights[copy] == 30)
		#expect(target.cells[target.cell("A", "Q2")] == .number(10))
	}

	/// A copied item pasted after its original was deleted brings the
	/// styles it was copied with.
	@Test func copiedItemPastedAfterItsOriginalWasDeletedKeepsItsStyles() throws {
		var sheet = productSheet()
		let product = sheet.categories[0].id
		let b = sheet.itemID("B")
		sheet.apply(sheet.styling(cells: [sheet.cell("B", "Q1")], in: sheet.firstView, with: Style(bold: true))!)
		let clip = sheet.itemClip([b], in: product, cut: false)
		sheet.apply(try sheet.deleteItems([b], in: product).edit)
		let pasted = sheet.pastingItems(clip, after: sheet.itemID("C"), in: product)
		sheet.apply(pasted.edit)
		#expect(pasted.items[0] != b)
		#expect(StyleResolver(set: sheet.styles, worksheet: sheet).style(for: sheet.cell("B", "Q1")).bold == true)
		#expect(StyleResolver(set: sheet.styles, worksheet: sheet).style(for: sheet.cell("B", "Q2")).bold == false)
	}

	@Test func pastedNamesReplaceSelectedNamesUntilOneIsTaken() {
		let sheet = makeSheet([("Product", ["A", "B", "C"]), ("Quarter", ["Q1"])])
		let product = sheet.categories[0].id
		let ids = sheet.categories[0].items.map(\.id)
		let all = sheet.renamingItems(ids, in: product, to: ["X", "Y", "Z"])
		var renamed = sheet
		renamed.apply(all.edit!)
		#expect(renamed.names(of: 0) == ["X", "Y", "Z"])
		#expect(all.refused == nil)

		let stopped = sheet.renamingItems(ids, in: product, to: ["X", "C", "Z"])
		#expect(stopped.refused == .inUse("C"))
		var partly = sheet
		partly.apply(stopped.edit!)
		#expect(partly.names(of: 0) == ["X", "B", "C"])
	}

	/// Moving with Option: the items keep identity and cells; a group left
	/// empty goes.
	@Test func movingItemsKeepsIdentityAndDropsEmptiedGroups() throws {
		var sheet = makeSheet([("Product", ["A", "B", "C", "D"]), ("Quarter", ["Q1"])])
		let product = sheet.categories[0].id
		let (a, b) = (sheet.itemID("A"), sheet.itemID("B"))
		sheet.put(.number(7), at: "A", "Q1")
		sheet.apply(try sheet.createGroup(items: [a, b], groups: [], in: product).edit)
		sheet.apply(try #require(try sheet.movingItems([a], in: product, to: sheet.itemID("C"), before: false)))
		#expect(sheet.names(of: 0) == ["B", "C", "A", "D"])
		#expect(sheet.categories[0].groups.count == 1)
		#expect(sheet.categories[0].item(a)?.group == nil)
		#expect(sheet.cells[sheet.cell("A", "Q1")] == .number(7))
		sheet.apply(try #require(try sheet.movingItems([b], in: product, to: sheet.itemID("D"), before: true)))
		#expect(sheet.names(of: 0) == ["C", "A", "B", "D"])
		#expect(sheet.categories[0].groups.isEmpty)
		#expect(try sheet.movingItems([b], in: product, to: b, before: true) == nil)
	}

	@Test func aGroupSummaryCannotBeMoved() throws {
		var sheet = makeSheet([("Product", ["A", "B", "C"]), ("Quarter", ["Q1"])])
		let product = sheet.categories[0].id
		let group = try sheet.createGroup(items: [sheet.itemID("A"), sheet.itemID("B")], groups: [], in: product)
		sheet.apply(group.edit)
		let summary = try sheet.addGroupSummary(.total, to: group.group, in: product)
		sheet.apply(summary.edit)
		let summaryItem = sheet.categories[0].items.first { sheet.categories[0].isSummary($0.id) }!.id
		#expect(throws: OperationError.summaryInGroup) {
			try sheet.movingItems([summaryItem], in: product, to: sheet.itemID("C"), before: false)
		}
	}
}

// MARK: Sorting

struct SortItemsTests {
	/// Products with their last and first names and sales; with a third
	/// category, sales per region.
	func products(regions: Bool) -> Worksheet {
		var categories: [(String, [String])] = [("Product", ["107", "102", "110", "108"]), ("Field", ["Last", "First", "Sales"])]
		if regions {
			categories.append(("Region", ["West Coast", "East Coast"]))
		}
		var sheet = makeSheet(categories)
		let rows: [(String, String, String, Double, Double)] = [
			("107", "Widzinski", "Wanda", 10500, 23000), ("102", "Kelly", "Ursula", 13250, 9500),
			("110", "Fitzgerald", "Benjamin", 12000, 11000), ("108", "Kelly", "Aidan", 28000, 8500),
		]
		let region = regions ? ["East Coast"] : []
		for (product, last, first, sales, west) in rows {
			sheet.apply(.setCells([
				sheet.cellKey([product, "Last"] + region): .text(last),
				sheet.cellKey([product, "First"] + region): .text(first),
				sheet.cellKey([product, "Sales"] + region): .number(sales),
			]))
			if regions {
				sheet.apply(.setCells([sheet.cellKey([product, "Sales", "West Coast"]): .number(west)]))
			}
		}
		return sheet
	}

	func sorted(_ sheet: Worksheet, _ order: ItemSortOrder, options: SortOptions = SortOptions()) -> [String] {
		var sheet = sheet
		let product = sheet.categories[0]
		if let edit = sheet.sortingItems(product.items.map(\.id), in: product.id, by: order, options: options, value: { sheet.cells[$0] }) {
			sheet.apply(edit)
		}
		return sheet.names(of: 0)
	}

	func key(_ sheet: Worksheet, _ names: String..., ascending: Bool = true) -> SortKey {
		var items: [CategoryID: ItemID] = [:]
		for category in sheet.categories.dropFirst() {
			if let item = category.items.first(where: { names.contains($0.name) }) {
				items[category.id] = item.id
			}
		}
		return SortKey(items: items, ascending: ascending)
	}

	@Test func sortingByTwoKeysResolvesTiesWithTheSecondKey() {
		let sheet = products(regions: false)
		#expect(sorted(sheet, .cells([key(sheet, "Last"), key(sheet, "First")])) == ["110", "108", "102", "107"])
	}

	@Test func sortingByCellContentsDescending() {
		let sheet = products(regions: false)
		#expect(sorted(sheet, .cells([key(sheet, "Sales", ascending: false)])) == ["108", "102", "110", "107"])
	}

	@Test func sortingByItemNamesAscending() {
		#expect(sorted(products(regions: false), .names(ascending: true)) == ["102", "107", "108", "110"])
		#expect(sorted(products(regions: false), .names(ascending: false)) == ["110", "108", "107", "102"])
	}

	@Test func sortingByRefinedItemKey() {
		let sheet = products(regions: true)
		#expect(sorted(sheet, .cells([key(sheet, "Sales", "West Coast")])) == ["108", "102", "110", "107"])
	}

	/// Equal values keep their order; empty values go last in both
	/// directions; numbers before texts unless the setting says otherwise;
	/// case ignored or not.
	@Test func sortingIsStableWithEmptiesLastAndNumbersFirst() {
		var sheet = makeSheet([("Item", ["a", "b", "c", "d", "e", "f"]), ("Field", ["Value"])])
		let values: [String: CellValue] = ["a": .text("pear"), "b": .number(2), "c": .text("Apple"), "d": .number(2), "f": .text("apple")]
		for (name, value) in values {
			sheet.put(value, at: name, "Value")
		}
		let byValue = key(sheet, "Value")
		#expect(sorted(sheet, .cells([byValue])) == ["b", "d", "c", "f", "a", "e"])
		#expect(sorted(sheet, .cells([key(sheet, "Value", ascending: false)])) == ["a", "c", "f", "b", "d", "e"])
		#expect(sorted(sheet, .cells([byValue]), options: SortOptions(numbersFirst: false)) == ["c", "f", "a", "b", "d", "e"])
		#expect(sorted(sheet, .cells([byValue]), options: SortOptions(ignoreCase: false)) == ["b", "d", "f", "c", "a", "e"])
	}

	/// Items sort within their group; the summary stays last.
	@Test func sortingStaysWithinGroupsAndKeepsSummariesLast() throws {
		var sheet = makeSheet([("Item", ["c", "b", "z", "y", "x"]), ("Field", ["Value"])])
		let category = sheet.categories[0].id
		let group = try sheet.createGroup(items: ["z", "y", "x"].map(sheet.itemID), groups: [], in: category)
		sheet.apply(group.edit)
		sheet.apply(try sheet.addGroupSummary(.total, to: group.group, in: category).edit)
		let all = sheet.categories[0].items.map(\.id)
		sheet.apply(try #require(sheet.sortingItems(all, in: category, by: .names(ascending: true), options: SortOptions(), value: { sheet.cells[$0] })))
		let names = sheet.names(of: 0)
		#expect(Array(names.prefix(2)) == ["b", "c"])
		#expect(Array(names.dropFirst(2).prefix(3)) == ["x", "y", "z"])
		#expect(sheet.categories[0].isSummary(sheet.categories[0].items.last!.id))
	}
}

// MARK: Data Fill

struct DataFillTests {
	let today = DateSerial.serial(year: 2026, month: 6, day: 15)!

	func fill(_ request: DataFillRequest, count: Int = 20) throws -> DataFillSeries {
		try DataFill.series(request, count: count, recognizer: recognizer, today: today)
	}

	func dates(_ series: DataFillSeries) -> [String] {
		series.values.map { value in
			let date = DateSerial.date(serial: Int(value))
			return "\(date.month)/\(date.day)/\(date.year)"
		}
	}

	@Test func linearFillDefaultsToOneStepOne() throws {
		#expect(try fill(DataFillRequest(), count: 5).values == [1, 2, 3, 4, 5])
		#expect(try fill(DataFillRequest(start: "10", step: "5", end: "30")).values == [10, 15, 20, 25, 30])
	}

	@Test func geometricFillDefaultsToStepTwo() throws {
		#expect(try fill(DataFillRequest(stepType: .geometric), count: 4).values == [1, 2, 4, 8])
		#expect(try fill(DataFillRequest(start: "3", step: "10", end: "3000", stepType: .geometric)).values == [3, 30, 300, 3000])
	}

	@Test func descendingFillStopsAtEnd() throws {
		#expect(try fill(DataFillRequest(start: "10", step: "-3", end: "1")).values == [10, 7, 4, 1])
		#expect(try fill(DataFillRequest(start: "10", step: "-3", end: "2")).values == [10, 7, 4])
		// A step leading away from End gives Start alone.
		#expect(try fill(DataFillRequest(start: "1", step: "-1", end: "5")).values == [1])
	}

	@Test func fillingByWeeksFromStartToEnd() throws {
		let series = try fill(DataFillRequest(start: "1/31/93", step: "2", end: "4/30/93", stepType: .weeks))
		#expect(dates(series) == ["1/31/1993", "2/14/1993", "2/28/1993", "3/14/1993", "3/28/1993", "4/11/1993", "4/25/1993"])
		#expect(series.kind == .date)
		#expect(series.format?.isDateTime == true)
	}

	@Test func monthFillClampsToLastDayOfMonth() throws {
		#expect(dates(try fill(DataFillRequest(start: "1/31/96", stepType: .months), count: 3)) == ["1/31/1996", "2/29/1996", "3/31/1996"])
		#expect(dates(try fill(DataFillRequest(start: "1/31/95", stepType: .months), count: 2)) == ["1/31/1995", "2/28/1995"])
		#expect(dates(try fill(DataFillRequest(start: "2/29/96", stepType: .years), count: 2)) == ["2/29/1996", "2/28/1997"])
	}

	@Test func dateFillWithoutStartBeginsTodayOrAtTheStartOfTheMonthOrYear() throws {
		#expect(dates(try fill(DataFillRequest(stepType: .days), count: 2)) == ["6/15/2026", "6/16/2026"])
		#expect(dates(try fill(DataFillRequest(stepType: .weeks), count: 2)) == ["6/15/2026", "6/22/2026"])
		#expect(dates(try fill(DataFillRequest(stepType: .months), count: 2)) == ["6/1/2026", "7/1/2026"])
		#expect(dates(try fill(DataFillRequest(stepType: .years), count: 2)) == ["1/1/2026", "1/1/2027"])
		// A plain number is a date number.
		#expect(dates(try fill(DataFillRequest(start: "34000", stepType: .days), count: 1)) == ["1/31/1993"])
	}

	@Test func dateStepLeadingAwayFromEndGivesStartAlone() throws {
		#expect(dates(try fill(DataFillRequest(start: "1/31/93", step: "-1", end: "4/30/93", stepType: .days))) == ["1/31/1993"])
	}

	@Test func timeFillAdvancesByTheStep() throws {
		let series = try fill(DataFillRequest(start: "12:00 AM", step: "2:00", end: "12:00 PM"))
		#expect(series.kind == .time)
		#expect(series.values.map { ($0 * 24).rounded() } == [0, 2, 4, 6, 8, 10, 12])
		// Without Start from midnight.
		#expect(try fill(DataFillRequest(step: "0:30"), count: 3).values.map { ($0 * 48).rounded() } == [0, 1, 2])
	}

	@Test func timesNeedATimeStepAndStayOutOfNames() throws {
		#expect(throws: DataFillError.timeNeedsTimeStep) {
			try fill(DataFillRequest(start: "1:00", step: "2"))
		}
		#expect(throws: DataFillError.notANumber(.step)) {
			try fill(DataFillRequest(step: "abc"))
		}
		let sheet = makeSheet([("Item", ["a", "b"]), ("Field", ["Value"])])
		let series = try fill(DataFillRequest(step: "1:00"), count: 2)
		#expect(throws: DataFillError.timesInNames) {
			try sheet.fillingNames(sheet.categories[0].items.map(\.id), in: sheet.categories[0].id, with: series, locale: english)
		}
	}

	/// Names take the text of the values in Start's format; a taken name
	/// stops the fill.
	@Test func fillingNamesUsesStartsFormatAndStopsAtATakenName() throws {
		var sheet = makeSheet([("Item", ["a", "b", "c", "1/14/93"]), ("Field", ["Value"])])
		let ids = sheet.categories[0].items.prefix(3).map(\.id)
		let series = try fill(DataFillRequest(start: "12/31/92", step: "2", stepType: .weeks), count: 3)
		let filled = try sheet.fillingNames(ids, in: sheet.categories[0].id, with: series, locale: english)
		#expect(filled.refused == .inUse("1/14/93"))
		sheet.apply(try #require(filled.edit))
		#expect(sheet.names(of: 0) == ["12/31/92", "b", "c", "1/14/93"])

		var numbers = makeSheet([("Item", ["a", "b"]), ("Field", ["Value"])])
		numbers.apply(try #require(try numbers.fillingNames(numbers.categories[0].items.map(\.id), in: numbers.categories[0].id, with: fill(DataFillRequest(start: "5")), locale: english).edit))
		#expect(numbers.names(of: 0) == ["5", "6"])
	}

	/// Cells get numbers; a General cell takes the date format.
	@Test func fillingCellsSetsNumbersAndDateFormat() throws {
		let sheet = makeSheet([("Item", ["a", "b"]), ("Field", ["Value"])])
		let keys = [sheet.cell("a", "Value"), sheet.cell("b", "Value")]
		let series = try fill(DataFillRequest(start: "1/31/93", stepType: .days), count: 2)
		var filled = sheet
		filled.apply(try #require(filled.filling(keys, with: series, in: filled.firstView)))
		#expect(number(filled.cells[keys[1]]) == series.values[1])
		#expect(StyleResolver(set: filled.styles, worksheet: filled).style(for: keys[1]).format == series.format)
	}
}
