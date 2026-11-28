// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation
import Testing
@testable import MyrioramaCore

/// Page setup, headers and footers, page breaks and pagination.
struct PrintingTests {
	private let letter = PageSize(width: 612, height: 792)

	private func tutorial() throws -> Model {
		let url = URL(fileURLWithPath: #filePath)
			.deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
			.appending(path: "Myriorama/Resources/Tutorial.myriorama")
		return try FileFormat.decode(try Data(contentsOf: url))
	}

	private func context(page: Int = 1, pages: Int = 3) -> HeaderFooter.Context {
		HeaderFooter.Context(
			pageNumber: page, pageCount: pages, date: Date(timeIntervalSince1970: 1_780_000_000), viewName: "Full Report", partName: "Travel",
			modelName: "Travel Plans", filePath: "/Users/someone/Travel Plans.myriorama", locale: Locale(identifier: "en_US"), timeZone: TimeZone(identifier: "UTC")!
		)
	}

	private func texts(_ text: String, page: Int = 1) -> [[String]] {
		HeaderFooter.lines(text, context: context(page: page)).map { [$0.text.left, $0.text.center, $0.text.right] }
	}

	// MARK: Page setup

	@Test func pageSetupDefaults() {
		let setup = PageSetup()
		#expect(setup.dataPane && setup.formulaPane && !setup.bothPanesOnSamePage)
		#expect(setup.itemNames == .allPages)
		#expect(setup.pageOrder == .leftToRight)
		#expect(setup.margins == PageMargins(top: 72, bottom: 72, left: 36, right: 36))
		#expect(!setup.centerHorizontally && !setup.centerVertically)
		#expect(setup.scaling == 100 && !setup.fitToPage)
		#expect(setup.firstPageNumber == 1)
		#expect(setup.header == "{C}{M}" && setup.footer == "{C}Page {#}")
		#expect(PageSetup.presentation.margins == PageMargins(top: 36, bottom: 36, left: 36, right: 36))
	}

	@Test func scalingAndFirstPageNumberStayInTheirRanges() {
		#expect(PageSetup(scaling: 5).scaling == 10)
		#expect(PageSetup(scaling: 2000).scaling == 1000)
		#expect(PageSetup(firstPageNumber: 0).firstPageNumber == 1)
	}

	@Test func landscapeTurnsThePaperAndTheMarginsLeaveThePrintableArea() {
		let setup = PageSetup(landscape: true)
		#expect(setup.paperSize(fallback: letter) == (792, 612))
		#expect(setup.printableSize(fallback: letter) == (720, 468))
	}

	@Test func aViewKeepsItsPageSetupAndBreaksInTheFile() throws {
		var model = try tutorial()
		let sheet = model.worksheets[0]
		let setup = PageSetup(paper: PageSize(width: 595, height: 842), landscape: true, bothPanesOnSamePage: true, itemNames: .topAndLeftPages, pageOrder: .topToBottom, margins: PageMargins(top: 10, bottom: 20, left: 30, right: 40), centerHorizontally: true, scaling: 80, fitToPage: true, firstPageNumber: 5, header: "{L}{W}", footer: "")
		let layout = ViewLayout(worksheet: sheet, view: sheet.views[0])
		let breaks = [layout.manualBreak(.columns, entry: 0)]
		model.worksheets[0].apply(.sequence([.setPageSetup(sheet.views[0].id, setup), .setManualBreaks(sheet.views[0].id, breaks)]))
		let read = try FileFormat.decode(try FileFormat.encode(model))
		#expect(read.worksheets[0].views[0].pageSetup == setup)
		#expect(read.worksheets[0].views[0].manualBreaks == breaks)
		#expect(read.worksheets[0].views[1].pageSetup == PageSetup())
	}

	@Test func defaultSettingsAreLeftOutOfTheFile() throws {
		let model = try tutorial()
		let text = String(decoding: try FileFormat.encode(model), as: UTF8.self)
		#expect(!text.contains("\"manualBreaks\""))
		#expect(!text.contains("\"firstPageNumber\""))
	}

	@Test func aPresentationFromAnEarlierFileGetsPaperAroundItsPage() throws {
		var settings = PresentationSettings(paper: PageSize(width: 595, height: 842))
		var data = try JSONEncoder().encode(settings)
		var object = try JSONSerialization.jsonObject(with: data) as! [String: Any]
		object.removeValue(forKey: "pageSetup")
		data = try JSONSerialization.data(withJSONObject: object)
		let read = try JSONDecoder().decode(PresentationSettings.self, from: data)
		#expect(read.pageSetup.paper == PageSize(width: 595, height: 842))
		#expect(read.pageSetup.margins == .presentation)
		#expect(read.pageWidth == 523)
		settings.setPageSetup(PageSetup(paper: letter, landscape: true, margins: .view), fallback: letter)
		#expect(settings.pageWidth == 720 && settings.pageHeight == 468)
		let again = try JSONDecoder().decode(PresentationSettings.self, from: try JSONEncoder().encode(settings))
		#expect(again == settings)
	}

	@Test func changingThePageSetupIsUndone() throws {
		var sheet = try tutorial().worksheets[0]
		let view = sheet.views[0].id
		let inverse = sheet.apply(.setPageSetup(view, PageSetup(scaling: 50)))
		#expect(sheet.views[0].pageSetup.scaling == 50)
		sheet.apply(inverse)
		#expect(sheet.views[0].pageSetup == PageSetup())
	}

	// MARK: Header and footer

	@Test func theDefaultHeaderNamesTheModelAndTheFooterThePage() {
		#expect(texts(PageSetup.defaultHeader) == [["", "Travel Plans", ""]])
		#expect(texts(PageSetup.defaultFooter, page: 2) == [["", "Page 2", ""]])
	}

	@Test(arguments: [
		("{#}", "4"), ("{P}", "3"), ("{V}", "Full Report"), ("{W}", "Travel"), ("{M}", "Travel Plans"),
		("{N}", "/Users/someone/Travel Plans.myriorama"), ("{#} of {P}", "4 of 3"), ("a{{b", "a{b"),
		("{X}", "{X}"), ("a}b", "a}b"), ("{open", "{open"), ("{F \"Times\" 200}x", "{F \"Times\" 200}x"),
	])
	func headerCodesExpand(text: String, expected: String) {
		#expect(texts(text, page: 4) == [[expected, "", ""]])
	}

	@Test func dateAndTimeFollowTheRegion() {
		let date = Date(timeIntervalSince1970: 1_780_000_000)
		let us = texts("{D} {T}")
		let expected = date.formatted(Date.FormatStyle(date: .numeric, time: .omitted, locale: Locale(identifier: "en_US"), timeZone: TimeZone(identifier: "UTC")!))
			+ " " + date.formatted(Date.FormatStyle(date: .omitted, time: .shortened, locale: Locale(identifier: "en_US"), timeZone: TimeZone(identifier: "UTC")!))
		#expect(us == [[expected, "", ""]])
		var polish = context()
		polish.locale = Locale(identifier: "pl_PL")
		let line = HeaderFooter.lines("{D}", context: polish)
		#expect(line.first?.text.left == date.formatted(Date.FormatStyle(date: .numeric, time: .omitted, locale: Locale(identifier: "pl_PL"), timeZone: TimeZone(identifier: "UTC")!)))
	}

	@Test func alignmentCodesSendTheTextToThreeParts() {
		#expect(texts("A{C}B{R}C{L}D") == [["AD", "B", "C"]])
		// Alignment goes on to the next line.
		#expect(texts("{R}one\ntwo{C}three") == [["", "", "one"], ["", "three", "two"]])
	}

	@Test func fontCodesChangeTheTextAfterThem() {
		let lines = HeaderFooter.lines("a{F \"Times\" 14 B}b{FI}c\nd{F}e", context: context())
		#expect(lines.count == 2)
		#expect(lines[0].left.map(\.text) == ["a", "b", "c"])
		#expect(lines[0].left[0].font == .standard)
		#expect(lines[0].left[1].font == HeaderFooter.Font(family: "Times", size: 14, bold: true))
		#expect(lines[0].left[2].font == HeaderFooter.Font(family: "Times", size: 14, bold: true, italic: true))
		#expect(lines[1].left.map(\.text) == ["d", "e"])
		#expect(lines[1].left[0].font.italic)
		#expect(lines[1].left[1].font == .standard)
		#expect(lines[0].size == 14)
	}

	@Test func emptyHeaderPrintsNothing() {
		#expect(HeaderFooter.lines("", context: context()).isEmpty)
		#expect(HeaderFooter.lines("{C}{F B}", context: context()).isEmpty)
		#expect(HeaderFooter.lines("a\n", context: context()).count == 2)
	}

	// MARK: Pagination

	private func table(columns: Int, lines: Int, columnBreaks: Set<Int> = [], lineBreaks: Set<Int> = []) -> PrintTable {
		PrintTable(
			columnWidths: Array(repeating: 100, count: columns), lineHeights: Array(repeating: 20, count: lines),
			rowNamesWidth: 50, columnNamesHeight: 20, topTilesHeight: 0, bottomTilesHeight: 0, columnBreaks: columnBreaks, lineBreaks: lineBreaks
		)
	}

	private let area = (width: 540.0, height: 648.0)

	@Test func pagesTakeWholeColumnsAndLines() {
		// 490 points for columns beside the names: 4 of 100; 628 for lines: 31 of 20.
		let pages = Pagination.pages(tables: [table(columns: 10, lines: 40)], formulaHeights: [], setup: PageSetup(), printable: area)
		#expect(pages.compactMap(\.data).map(\.columns) == [0..<4, 4..<8, 8..<10, 0..<4, 4..<8, 8..<10])
		#expect(pages.compactMap(\.data).map(\.lines) == [0..<31, 0..<31, 0..<31, 31..<40, 31..<40, 31..<40])
		#expect(pages.map(\.number) == Array(1...6))
		#expect(pages.allSatisfy { $0.data!.showsRowNames && $0.data!.showsColumnNames })
	}

	@Test func topToBottomNumbersColumnsOfPagesFirst() {
		let pages = Pagination.pages(tables: [table(columns: 10, lines: 40)], formulaHeights: [], setup: PageSetup(pageOrder: .topToBottom), printable: area)
		#expect(pages.compactMap(\.data).map(\.columns) == [0..<4, 0..<4, 4..<8, 4..<8, 8..<10, 8..<10])
		#expect(pages.compactMap(\.data).map(\.lines) == [0..<31, 31..<40, 0..<31, 31..<40, 0..<31, 31..<40])
	}

	@Test func topAndLeftPagesLeaveNamesOutElsewhere() {
		let pages = Pagination.pages(tables: [table(columns: 10, lines: 40)], formulaHeights: [], setup: PageSetup(itemNames: .topAndLeftPages), printable: area)
		let data = pages.compactMap(\.data)
		// Pages without row names take one more column: 540 of 100 = 5.
		#expect(data.map(\.columns) == [0..<4, 4..<9, 9..<10, 0..<4, 4..<9, 9..<10])
		#expect(data.map(\.lines) == [0..<31, 0..<31, 0..<31, 31..<40, 31..<40, 31..<40])
		#expect(data.map(\.showsRowNames) == [true, false, false, true, false, false])
		#expect(data.map(\.showsColumnNames) == [true, true, true, false, false, false])
	}

	@Test func aBreakSetByHandStartsANewPage() {
		let pages = Pagination.pages(tables: [table(columns: 3, lines: 10, columnBreaks: [0], lineBreaks: [4])], formulaHeights: [], setup: PageSetup(), printable: area)
		#expect(pages.compactMap(\.data).map(\.columns) == [0..<1, 1..<3, 0..<1, 1..<3])
		#expect(pages.compactMap(\.data).map(\.lines) == [0..<5, 0..<5, 5..<10, 5..<10])
	}

	@Test func aColumnWiderThanThePageStandsAlone() {
		var wide = table(columns: 3, lines: 1)
		wide.columnWidths = [100, 900, 100]
		let pages = Pagination.pages(tables: [wide], formulaHeights: [], setup: PageSetup(), printable: area)
		#expect(pages.compactMap(\.data).map(\.columns) == [0..<1, 1..<2, 2..<3])
		#expect(pages[1].data!.width == 540)
	}

	@Test func fitToPageShrinksTheTableOntoOnePageButNeverEnlargesIt() {
		let large = table(columns: 10, lines: 40)
		let pages = Pagination.pages(tables: [large], formulaHeights: [], setup: PageSetup(fitToPage: true), printable: area)
		#expect(pages.count == 1)
		#expect(abs(pages[0].data!.scale - 540.0 / 1050) < 1e-9)
		let small = Pagination.pages(tables: [table(columns: 2, lines: 2)], formulaHeights: [], setup: PageSetup(scaling: 50, fitToPage: true), printable: area)
		#expect(small[0].data!.scale == 1)
		let huge = table(columns: 1000, lines: 1)
		#expect(Pagination.scale(of: huge, setup: PageSetup(fitToPage: true), printable: area) == 0.1)
	}

	@Test func scalingChangesHowMuchFitsOnAPage() {
		let pages = Pagination.pages(tables: [table(columns: 10, lines: 40)], formulaHeights: [], setup: PageSetup(scaling: 50), printable: area)
		// 1080 points beside 50 of names: 10 columns; 1276 for lines: 40.
		#expect(pages.count == 1)
		#expect(pages[0].data!.width == 525)
	}

	@Test func eachPageOfThePageAreaStartsNewPages() {
		let pages = Pagination.pages(tables: [table(columns: 5, lines: 2), table(columns: 2, lines: 2)], formulaHeights: [], setup: PageSetup(), printable: area)
		#expect(pages.compactMap(\.data).map(\.set) == [0, 0, 1])
	}

	@Test func formulasFollowOnPagesOfTheirOwn() {
		let heights = Array(repeating: 100.0, count: 8)
		let pages = Pagination.pages(tables: [table(columns: 2, lines: 2)], formulaHeights: heights, setup: PageSetup(firstPageNumber: 7), printable: area)
		#expect(pages.count == 3)
		#expect(pages.map(\.number) == [7, 8, 9])
		#expect(pages[1].data == nil)
		#expect(pages[1].formulas.map(\.index) == [0, 1, 2, 3, 4, 5])
		#expect(pages[1].formulas.map(\.top) == [0, 100, 200, 300, 400, 500])
		#expect(pages[2].formulas.map(\.index) == [6, 7])
	}

	@Test func bothPanesShareThePageWhenTheFirstFormulaFits() {
		let pages = Pagination.pages(tables: [table(columns: 2, lines: 2)], formulaHeights: [12, 12], setup: PageSetup(bothPanesOnSamePage: true), printable: area)
		#expect(pages.count == 1)
		#expect(pages[0].formulas.map(\.top) == [60 + Pagination.formulaGap, 72 + Pagination.formulaGap])
		let full = Pagination.pages(tables: [table(columns: 2, lines: 31)], formulaHeights: [12], setup: PageSetup(bothPanesOnSamePage: true), printable: area)
		#expect(full.count == 2)
	}

	@Test func onlyThePanesChosenArePrinted() {
		let only = Pagination.pages(tables: [table(columns: 2, lines: 2)], formulaHeights: [12], setup: PageSetup(formulaPane: false), printable: area)
		#expect(only.count == 1 && only[0].formulas.isEmpty)
		let formulas = Pagination.pages(tables: [table(columns: 2, lines: 2)], formulaHeights: [12], setup: PageSetup(dataPane: false), printable: area)
		#expect(formulas.count == 1 && formulas[0].data == nil)
		let none = Pagination.pages(tables: [table(columns: 2, lines: 2)], formulaHeights: [], setup: PageSetup(), printable: area)
		#expect(none.count == 1)
	}

	@Test func aFormulaTallerThanAPageStandsAlone() {
		let pages = Pagination.pages(tables: [], formulaHeights: [12, 2000, 12], setup: PageSetup(), printable: area)
		#expect(pages.map { $0.formulas.map(\.index) } == [[0], [1], [2]])
	}

	// MARK: Page breaks

	@Test func addPageBreakAfterTheSelectedColumnAndUnderTheSelectedRow() throws {
		var sheet = try tutorial().worksheets[0]
		let view = sheet.views[0]
		let layout = ViewLayout(worksheet: sheet, view: view)
		// This Year of Planes, Canada: the first row and column.
		sheet.views[0].selection = .cell(layout.cellKey(row: 0, column: 0))
		let edit = try #require(sheet.addingPageBreak(in: sheet.views[0], layout: layout))
		sheet.apply(edit)
		let indices = layout.breakIndices(sheet.views[0].manualBreaks)
		#expect(indices.rows == [0])
		#expect(indices.columns == [0])
		// Nothing new comes a second time.
		#expect(sheet.addingPageBreak(in: sheet.views[0], layout: layout) == nil)
		let clear = try #require(sheet.clearingPageBreak(in: sheet.views[0], layout: layout))
		sheet.apply(clear)
		#expect(sheet.views[0].manualBreaks.isEmpty)
		#expect(sheet.clearingPageBreak(in: sheet.views[0], layout: layout) == nil)
	}

	@Test func itemsOfOneAreaBreakOnlyThatArea() throws {
		var sheet = try tutorial().worksheets[0]
		let layout = ViewLayout(worksheet: sheet, view: sheet.views[0])
		let hours = sheet.categories.first { $0.name == "Hours" }!
		sheet.views[0].selection = .items(ItemSelection(category: hours.id, item: hours.items[0].id))
		sheet.apply(try #require(sheet.addingPageBreak(in: sheet.views[0], layout: layout)))
		#expect(layout.breakIndices(sheet.views[0].manualBreaks) == (rows: [], columns: [0]))
		// The last column takes no break.
		sheet.views[0].selection = .items(ItemSelection(category: hours.id, item: hours.items[1].id))
		#expect(sheet.addingPageBreak(in: sheet.views[0], layout: layout) == nil)
	}

	@Test func aBreakOfAnotherArrangementIsKeptButDoesNothing() throws {
		var sheet = try tutorial().worksheets[0]
		var layout = ViewLayout(worksheet: sheet, view: sheet.views[0])
		sheet.views[0].manualBreaks = [layout.manualBreak(.columns, entry: 0)]
		let view = sheet.views[0]
		sheet.apply(.setArrangement(view.id, Arrangement(rows: view.columns, columns: view.rows)))
		layout = ViewLayout(worksheet: sheet, view: sheet.views[0])
		#expect(layout.breakIndices(sheet.views[0].manualBreaks) == (rows: [], columns: []))
		#expect(sheet.views[0].manualBreaks.count == 1)
	}

	@Test func aCopiedViewKeepsItsPageSetupAndBreaks() throws {
		var sheet = try tutorial().worksheets[0]
		let layout = ViewLayout(worksheet: sheet, view: sheet.views[0])
		sheet.views[0].pageSetup = PageSetup(scaling: 75)
		sheet.views[0].manualBreaks = [layout.manualBreak(.rows, entry: 2)]
		let added = try sheet.addView(copying: sheet.views[0])
		sheet.apply(added.edit)
		#expect(sheet.views.last!.pageSetup.scaling == 75)
		#expect(sheet.views.last!.manualBreaks == sheet.views[0].manualBreaks)
		let copy = sheet.copyWithNewIdentifiers(name: "Copy")
		let copied = ViewLayout(worksheet: copy, view: copy.views[0])
		#expect(copied.breakIndices(copy.views[0].manualBreaks).rows == [2])
	}
}
