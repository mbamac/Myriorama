// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import CoreGraphics
import Foundation
@testable import MyrioramaCore
@testable import MyrioramaDrawing
import PDFKit
import Testing

/// Printed pages of a view.
@MainActor
struct ViewPrintTests {
	private let letter = PageSize(width: 612, height: 792)

	/// The travel model after the views were made: `Full Report` shows
	/// fifteen rows of countries within travel and the two years.
	private func tutorial() throws -> Model {
		let url = URL(fileURLWithPath: #filePath)
			.deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
			.appending(path: "Myriorama/Resources/Tutorial.myriorama")
		return try FileFormat.decode(try Data(contentsOf: url))
	}

	private var info: PrintInfo {
		PrintInfo(modelName: "Tutorial", filePath: "", date: Date(timeIntervalSince1970: 1_780_000_000), locale: Locale(identifier: "en_US"))
	}

	private func fullReport(_ change: (inout SheetView, ViewLayout) -> Void = { _, _ in }) throws -> (Worksheet, SheetView, [CellKey: CellValue]) {
		let model = try tutorial()
		let content = FilePreview.content(of: model)
		var sheet = model.worksheets[0]
		let layout = ViewLayout(worksheet: sheet, view: sheet.views[0])
		change(&sheet.views[0], layout)
		return (sheet, sheet.views[0], content.results[sheet.id] ?? [:])
	}

	private func pdf(_ print: ViewPrint) throws -> PDFDocument {
		let data = try #require(print.pdf())
		return try #require(PDFDocument(data: data))
	}

	@Test func fitToPageGivesOneDataPageAndOneFormulaPage() throws {
		let (sheet, view, results) = try fullReport { view, _ in
			view.pageSetup.fitToPage = true
		}
		let print = ViewPrint(worksheet: sheet, view: view, results: results, fallbackPaper: letter, info: info)
		#expect(print.pages.count == 2)
		#expect(print.pages[0].data != nil && print.pages[0].formulas.isEmpty)
		#expect(print.pages[1].data == nil && print.pages[1].formulas.count == 2)
		#expect(print.pages[0].data!.scale == 1)
		#expect(try pdf(print).pageCount == 2)
	}

	@Test func aBreakAfterThisYearPrintsEachYearOnItsOwnPage() throws {
		let (sheet, view, results) = try fullReport { view, layout in
			view.manualBreaks = [layout.manualBreak(.columns, entry: 0)]
		}
		let print = ViewPrint(worksheet: sheet, view: view, results: results, fallbackPaper: letter, info: info)
		let data = print.pages.compactMap(\.data)
		#expect(data.map(\.columns) == [0..<1, 1..<2])
		#expect(data.map(\.lines) == [0..<15, 0..<15])
		#expect(data.allSatisfy { $0.showsRowNames && $0.showsColumnNames })
		#expect(print.pages.count == 3)
		let document = try pdf(print)
		#expect(document.pageCount == print.pages.count)
		let bounds = try #require(document.page(at: 0)).bounds(for: .mediaBox)
		#expect(bounds.size == CGSize(width: 612, height: 792))
	}

	@Test func everyPageCarriesTheModelNameAndItsNumber() throws {
		let (sheet, view, results) = try fullReport { view, layout in
			view.manualBreaks = [layout.manualBreak(.columns, entry: 0)]
		}
		let print = ViewPrint(worksheet: sheet, view: view, results: results, fallbackPaper: letter, info: info)
		let document = try pdf(print)
		for index in 0..<document.pageCount {
			let text = document.page(at: index)?.string ?? ""
			#expect(text.contains("Tutorial"))
			#expect(text.contains("Page \(index + 1)"))
		}
		#expect(document.page(at: 2)?.string?.contains("Next Year = This Year * 1.2") == true)
		// Canada, Planes: 740 this year, 888 next year.
		#expect(document.page(at: 0)?.string?.contains("740") == true)
		#expect(document.page(at: 0)?.string?.contains("888") == false)
		#expect(document.page(at: 1)?.string?.contains("888") == true)
	}

	@Test func pagesAreNumberedFromTheFirstPageNumber() throws {
		let (sheet, view, results) = try fullReport { view, _ in
			view.pageSetup.firstPageNumber = 5
			view.pageSetup.footer = "{C}Page {#} of {P}"
		}
		let print = ViewPrint(worksheet: sheet, view: view, results: results, fallbackPaper: letter, info: info)
		#expect(print.pages.map(\.number) == [5, 6])
		#expect(try pdf(print).page(at: 1)?.string?.contains("Page 6 of 2") == true)
	}

	@Test func eachPageItemPrintsItsOwnPages() throws {
		let (sheet, view, results) = try fullReport { view, _ in
			let travel = view.rows[0]
			view.arrangement = Arrangement(rows: Array(view.rows.dropFirst()), columns: view.columns, pages: [travel])
		}
		let print = ViewPrint(worksheet: sheet, view: view, results: results, fallbackPaper: letter, info: info)
		#expect(print.pages.compactMap(\.data).map(\.set) == [0, 1, 2])
		let document = try pdf(print)
		#expect(document.page(at: 0)?.string?.contains("Travel: Planes") == true)
		#expect(document.page(at: 2)?.string?.contains("Travel: Automobiles") == true)
	}

	@Test func printingTheSelectionPrintsOnlyItsRange() throws {
		let (sheet, view, results) = try fullReport { view, layout in
			view.selection = .cells(active: layout.cellKey(row: 0, column: 1), corner: layout.cellKey(row: 2, column: 1))
		}
		let print = ViewPrint(worksheet: sheet, view: view, results: results, fallbackPaper: letter, selectionOnly: true, info: info)
		#expect(print.pages.count == 1)
		#expect(print.sets[0].table.columnWidths.count == 1)
		#expect(print.sets[0].table.lineHeights.count == 3)
		let text = try pdf(print).page(at: 0)?.string ?? ""
		#expect(text.contains("888"))
		#expect(!text.contains("740"))
	}

	@Test func centeringMovesTheTableButNotUnderFormulasOnItsPage() throws {
		let (sheet, view, results) = try fullReport { view, _ in
			view.pageSetup.centerHorizontally = true
			view.pageSetup.centerVertically = true
		}
		let print = ViewPrint(worksheet: sheet, view: view, results: results, fallbackPaper: letter, info: info)
		let data = try #require(print.pages[0].data)
		let origin = print.dataOrigin(of: print.pages[0])
		#expect(abs(origin.x - (540 - data.width) / 2) < 0.001)
		#expect(abs(origin.y - (648 - data.height) / 2) < 0.001)
		var shared = view
		shared.pageSetup.bothPanesOnSamePage = true
		let together = ViewPrint(worksheet: sheet, view: shared, results: results, fallbackPaper: letter, info: info)
		#expect(together.pages.count == 1)
		#expect(together.dataOrigin(of: together.pages[0]).y == 0)
		#expect(together.dataOrigin(of: together.pages[0]).x == origin.x)
	}

	@Test func breaksOnTheScreenFollowThePagination() throws {
		let (sheet, view, _) = try fullReport { view, layout in
			view.manualBreaks = [layout.manualBreak(.columns, entry: 0)]
			view.pageSetup.scaling = 400
		}
		let breaks = ViewPrint.screenBreaks(worksheet: sheet, view: view, fallbackPaper: letter)
		#expect(breaks.columns[0] == true)
		#expect(!breaks.lines.isEmpty)
		#expect(breaks.lines.values.allSatisfy { !$0 })
	}
}
