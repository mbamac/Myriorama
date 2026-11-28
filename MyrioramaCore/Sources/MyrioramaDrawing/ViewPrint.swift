// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import CoreGraphics
import CoreText
import Foundation
import MyrioramaCore
import SwiftUI

/// What the codes of headers and footers name besides the part printed.
public struct PrintInfo: Sendable {
	public var modelName: String
	/// Empty for a model never saved.
	public var filePath: String
	/// When printing started.
	public var date: Date
	public var locale: Locale
	public var timeZone: TimeZone

	public init(modelName: String, filePath: String, date: Date, locale: Locale, timeZone: TimeZone = .current) {
		self.modelName = modelName
		self.filePath = filePath
		self.date = date
		self.locale = locale
		self.timeZone = timeZone
	}
}

/// A printed page of any part: white paper, the header in the top margin,
/// the footer in the bottom one and the content in the printable area,
/// cut to it.
public struct PrintedPage<Content: View>: View {
	/// Space between the header or the footer and the printable area.
	public static var headerGap: CGFloat { 9 }

	let paper: CGSize
	let margins: PageMargins
	let header: [HeaderFooter.Line]
	let footer: [HeaderFooter.Line]
	let content: Content

	public init(paper: CGSize, margins: PageMargins, header: [HeaderFooter.Line], footer: [HeaderFooter.Line], @ViewBuilder content: () -> Content) {
		self.paper = paper
		self.margins = margins
		self.header = header
		self.footer = footer
		self.content = content()
	}

	public var body: some View {
		let printable = CGSize(width: max(paper.width - margins.left - margins.right, 1), height: max(paper.height - margins.top - margins.bottom, 1))
		ZStack(alignment: .topLeading) {
			Color.white
			content
				.frame(width: printable.width, height: printable.height, alignment: .topLeading)
				.clipped()
				.offset(x: margins.left, y: margins.top)
			HeaderFooterLines(lines: header, width: printable.width)
				.offset(x: margins.left, y: margins.top - Self.headerGap - HeaderFooterLines.height(of: header))
			HeaderFooterLines(lines: footer, width: printable.width)
				.offset(x: margins.left, y: paper.height - margins.bottom + Self.headerGap)
		}
		.frame(width: paper.width, height: paper.height, alignment: .topLeading)
		.environment(\.colorScheme, .light)
	}
}

/// Lines of a header or a footer, each with its left, centered and right
/// part across `width`.
struct HeaderFooterLines: View {
	let lines: [HeaderFooter.Line]
	let width: CGFloat

	static func lineHeight(_ line: HeaderFooter.Line) -> CGFloat {
		(line.size * 1.25).rounded(.up)
	}

	static func height(of lines: [HeaderFooter.Line]) -> CGFloat {
		lines.map(lineHeight).reduce(0, +)
	}

	var body: some View {
		VStack(alignment: .leading, spacing: 0) {
			ForEach(Array(lines.enumerated()), id: \.offset) { _, line in
				ZStack {
					Self.text(line.left).frame(maxWidth: .infinity, alignment: .leading)
					Self.text(line.center).frame(maxWidth: .infinity, alignment: .center)
					Self.text(line.right).frame(maxWidth: .infinity, alignment: .trailing)
				}
				.frame(width: width, height: Self.lineHeight(line))
			}
		}
		.foregroundStyle(Color.black)
		.lineLimit(1)
	}

	static func text(_ runs: [HeaderFooter.Run]) -> Text {
		var string = AttributedString()
		for run in runs {
			var piece = AttributedString(run.text)
			var font = run.font.family.isEmpty ? Font.system(size: run.font.size) : Font.custom(run.font.family, size: run.font.size)
			if run.font.bold {
				font = font.bold()
			}
			if run.font.italic {
				font = font.italic()
			}
			piece.font = font
			if run.font.underline {
				piece.underlineStyle = .single
			}
			string += piece
		}
		return Text(string)
	}
}

/// A view printed: its tables (one per page of the page area, or the
/// selection) and formulas cut into pages by the page setup.
public struct ViewPrint {
	/// One table: a page of the page area, or the selected range.
	public struct PageSet {
		public let source: HotviewSource
		let metrics: GridMetrics
		public let table: PrintTable
		/// Column and line of the grid where the table starts.
		let firstColumn: Int
		let firstLine: Int
	}

	/// Font of the printed formulas at 100%.
	public static let formulaFontSize: CGFloat = 10
	static let formulaNumberGap: CGFloat = 8

	public let worksheet: Worksheet
	public let view: SheetView
	public let results: [CellKey: CellValue]
	public let setup: PageSetup
	public let paper: CGSize
	public let printable: CGSize
	public let sets: [PageSet]
	/// Non-empty formulas with their numbers in the formula pane.
	public let formulas: [(number: Int, text: String)]
	public let pages: [PrintPage]
	let info: PrintInfo
	let numberWidth: CGFloat

	/// The print of `view`, or with `selectionOnly` of its selection on
	/// the page it shows. `fallbackPaper` stands for the system's default
	/// paper when the page setup names none.
	public init(worksheet: Worksheet, view: SheetView, results: [CellKey: CellValue], fallbackPaper: PageSize, selectionOnly: Bool = false, info: PrintInfo) {
		self.worksheet = worksheet
		self.view = view
		self.results = results
		self.info = info
		var setup = view.pageSetup
		if selectionOnly {
			setup.dataPane = true
			setup.formulaPane = false
		}
		self.setup = setup
		let paperSize = setup.paperSize(fallback: fallbackPaper)
		paper = CGSize(width: paperSize.width, height: paperSize.height)
		let printableSize = setup.printableSize(fallback: fallbackPaper)
		printable = CGSize(width: printableSize.width, height: printableSize.height)
		sets = Self.pageSets(worksheet: worksheet, view: view, selectionOnly: selectionOnly)
		formulas = selectionOnly ? [] : worksheet.formulas.enumerated().compactMap { index, formula in
			formula.text.isEmpty ? nil : (index + 1, formula.text)
		}
		numberWidth = Self.measure(String(formulas.last?.number ?? 1), width: .greatestFiniteMagnitude).width
		let textWidth = Self.formulaTextWidth(printable: printable.width, scaling: setup.scaling, numberWidth: numberWidth)
		let heights = formulas.map { Double(Self.measure($0.text, width: textWidth).height) }
		pages = Pagination.pages(tables: sets.map(\.table), formulaHeights: heights, setup: setup, printable: (Double(printable.width), Double(printable.height)))
	}

	/// Width of the text of a formula at 100%: the printable area, scaled
	/// back, without the column of numbers.
	static func formulaTextWidth(printable: CGFloat, scaling: Int, numberWidth: CGFloat) -> CGFloat {
		max(printable / (CGFloat(scaling) / 100) - numberWidth - formulaNumberGap, 36)
	}

	/// Each combination of the page items (the outer page category
	/// changing slowest), or the selected range on the shown page.
	static func pageSets(worksheet: Worksheet, view: SheetView, selectionOnly: Bool) -> [PageSet] {
		let layout = ViewLayout(worksheet: worksheet, view: view)
		if selectionOnly, let selection = view.selection {
			let region = worksheet.hotviewRegion(for: selection, layout: layout)
			if let source = worksheet.hotviewSource(Hotview(worksheet: worksheet.id, view: view.id, region: region), pageItems: view.pageItems) {
				return [pageSet(worksheet: worksheet, source: source, breaks: view.manualBreaks)]
			}
		}
		var combinations: [[ItemID]] = [[]]
		for choices in layout.pageChoices {
			combinations = combinations.flatMap { prefix in choices.map { prefix + [$0] } }
		}
		return combinations.map { items in
			var shown = view
			for (category, item) in zip(layout.pageCategories, items) {
				shown.pageItems[category] = item
			}
			return pageSet(worksheet: worksheet, source: worksheet.source(of: shown), breaks: view.manualBreaks)
		}
	}

	static func pageSet(worksheet: Worksheet, source: HotviewSource, breaks: [ManualBreak]) -> PageSet {
		let metrics = TablePicture.metrics(worksheet: worksheet, source: source)
		let columns = source.columns
		let lines: Range<Int>
		if source.rows.isEmpty {
			lines = 0..<0
		} else if source.rows == 0..<source.layout.rows.count {
			lines = 0..<metrics.lineCount
		} else {
			lines = metrics.line(ofRow: source.rows.lowerBound)..<(metrics.line(ofRow: source.rows.upperBound - 1) + 1)
		}
		let manual = source.layout.breakIndices(breaks)
		let tiles = metrics.showsTiles ? Double(GridMetrics.tileStripHeight) : 0
		let table = PrintTable(
			columnWidths: columns.map { Double(metrics.columnWidth($0)) },
			lineHeights: lines.map { Double(metrics.lineHeight($0)) },
			rowNamesWidth: Double(metrics.rowHeaderWidth),
			columnNamesHeight: Double(metrics.columnHeaderHeight),
			topTilesHeight: tiles,
			bottomTilesHeight: tiles,
			columnBreaks: Set(manual.columns.filter(columns.contains).map { $0 - columns.lowerBound }),
			lineBreaks: Set(manual.rows.filter(source.rows.contains).map { metrics.line(ofRow: $0) - lines.lowerBound })
		)
		return PageSet(source: source, metrics: metrics, table: table, firstColumn: columns.lowerBound, firstLine: lines.lowerBound)
	}

	/// Size of `text` in the font of printed formulas, wrapped in `width`.
	static func measure(_ text: String, width: CGFloat) -> CGSize {
		let font = CTFontCreateUIFontForLanguage(.system, formulaFontSize, nil)!
		let string = NSAttributedString(string: text.isEmpty ? " " : text, attributes: [NSAttributedString.Key(kCTFontAttributeName as String): font])
		let setter = CTFramesetterCreateWithAttributedString(string)
		let size = CTFramesetterSuggestFrameSizeWithConstraints(setter, CFRange(location: 0, length: 0), nil, CGSize(width: width, height: .greatestFiniteMagnitude), nil)
		return CGSize(width: size.width.rounded(.up), height: size.height.rounded(.up))
	}

	// MARK: Pages

	public var pageCount: Int {
		pages.count
	}

	/// The header and footer lines of the page at `index`.
	public func headerFooter(at index: Int) -> (header: [HeaderFooter.Line], footer: [HeaderFooter.Line]) {
		let context = HeaderFooter.Context(
			pageNumber: pages[index].number, pageCount: pages.count, date: info.date, viewName: view.name, partName: worksheet.name,
			modelName: info.modelName, filePath: info.filePath, locale: info.locale, timeZone: info.timeZone
		)
		return (HeaderFooter.lines(setup.header, context: context), HeaderFooter.lines(setup.footer, context: context))
	}

	/// The page at `index`, the size of the paper.
	public func pageView(_ index: Int) -> some View {
		let page = pages[index]
		let lines = headerFooter(at: index)
		return PrintedPage(paper: paper, margins: setup.margins, header: lines.header, footer: lines.footer) {
			ZStack(alignment: .topLeading) {
				if let data = page.data {
					let origin = dataOrigin(of: page)
					dataView(data)
						.offset(x: origin.x, y: origin.y)
				}
				let scale = CGFloat(setup.scaling) / 100
				ForEach(page.formulas, id: \.index) { placed in
					formulaView(formulas[placed.index], scale: scale)
						.offset(y: placed.top)
				}
			}
		}
		.environment(\.locale, info.locale)
	}

	/// Where the table of a page stands in the printable area: centered
	/// when the page setup says so, except vertically on a page whose
	/// formulas follow the table.
	func dataOrigin(of page: PrintPage) -> CGPoint {
		guard let data = page.data else {
			return .zero
		}
		return CGPoint(
			x: setup.centerHorizontally ? max((printable.width - CGFloat(data.width)) / 2, 0) : 0,
			y: setup.centerVertically && page.formulas.isEmpty ? max((printable.height - CGFloat(data.height)) / 2, 0) : 0
		)
	}

	@ViewBuilder
	private func dataView(_ data: PrintPage.Data) -> some View {
		let set = sets[data.set]
		let metrics = set.metrics
		let left = metrics.columnLeft(set.firstColumn + data.columns.lowerBound)
		let right = metrics.columnLeft(set.firstColumn + data.columns.upperBound)
		let top = metrics.lineTop(set.firstLine + data.lines.lowerBound)
		let bottom = metrics.lineTop(set.firstLine + data.lines.upperBound)
		let region = CGRect(x: left, y: top, width: right - left, height: bottom - top)
		let tiles = CGFloat(set.table.topTilesHeight)
		let width = (data.showsRowNames ? metrics.rowHeaderWidth : 0) + region.width
		let scale = CGFloat(data.scale)
		VStack(alignment: .leading, spacing: 0) {
			if data.showsColumnNames, tiles > 0 {
				PrintedTiles(tiles: topTiles(set), width: width, height: tiles)
			}
			TablePicture(worksheet: worksheet, source: set.source, results: results, region: region, showsRowNames: data.showsRowNames, showsColumnNames: data.showsColumnNames)
			if data.showsRowTiles, tiles > 0 {
				PrintedTiles(tiles: rowTiles(set), width: width, height: tiles)
			}
		}
		.fixedSize()
		.scaleEffect(scale, anchor: .topLeading)
		.frame(width: CGFloat(data.width), height: CGFloat(data.height), alignment: .topLeading)
		.clipped()
	}

	/// Page tiles with the printed item, then the column tiles.
	private func topTiles(_ set: PageSet) -> [String] {
		let layout = set.source.layout
		let pages = zip(layout.pageCategories, layout.pages).map { category, item in
			let category = worksheet.category(category)
			return PrintStrings.pageTile(category: category?.name ?? "", item: category?.item(item)?.name ?? "")
		}
		return pages + layout.columnCategories.compactMap { worksheet.category($0)?.name }
	}

	private func rowTiles(_ set: PageSet) -> [String] {
		set.source.layout.rowCategories.compactMap { worksheet.category($0)?.name }
	}

	private func formulaView(_ formula: (number: Int, text: String), scale: CGFloat) -> some View {
		let textWidth = Self.formulaTextWidth(printable: printable.width, scaling: setup.scaling, numberWidth: numberWidth)
		return HStack(alignment: .firstTextBaseline, spacing: Self.formulaNumberGap) {
			Text(verbatim: String(formula.number))
				.frame(width: numberWidth, alignment: .trailing)
			Text(verbatim: formula.text)
				.frame(width: textWidth, alignment: .leading)
				.fixedSize(horizontal: false, vertical: true)
		}
		.font(.system(size: Self.formulaFontSize))
		.foregroundStyle(Color.black)
		.fixedSize()
		.scaleEffect(scale, anchor: .topLeading)
	}

	/// The PDF of all pages.
	public func pdf() -> Data? {
		Self.pdf(pageCount: pageCount, paper: paper) { pageView($0) }
	}

	/// A PDF of `pageCount` pages of `paper`, drawn by `page`.
	public static func pdf<Page: View>(pageCount: Int, paper: CGSize, page: (Int) -> Page) -> Data? {
		let data = NSMutableData()
		guard let consumer = CGDataConsumer(data: data as CFMutableData), let context = CGContext(consumer: consumer, mediaBox: nil, nil) else {
			return nil
		}
		for index in 0..<pageCount {
			let renderer = ImageRenderer(content: page(index))
			renderer.proposedSize = ProposedViewSize(paper)
			renderer.render { _, draw in
				var box = CGRect(origin: .zero, size: paper)
				context.beginPage(mediaBox: &box)
				draw(context)
				context.endPage()
			}
		}
		context.closePDF()
		return data as Data
	}

	// MARK: Breaks on the screen

	/// Where the pages of the shown page of the page area end: columns and
	/// lines after which a page ends, each marked when the break was set by
	/// hand. The last column and line are left out.
	public static func screenBreaks(worksheet: Worksheet, view: SheetView, fallbackPaper: PageSize) -> (columns: [Int: Bool], lines: [Int: Bool]) {
		let set = pageSet(worksheet: worksheet, source: worksheet.source(of: view), breaks: view.manualBreaks)
		var setup = view.pageSetup
		setup.dataPane = true
		setup.formulaPane = false
		let printable = setup.printableSize(fallback: fallbackPaper)
		let pages = Pagination.pages(tables: [set.table], formulaHeights: [], setup: setup, printable: printable)
		var columns: [Int: Bool] = [:]
		var lines: [Int: Bool] = [:]
		for page in pages {
			guard let data = page.data else {
				continue
			}
			if data.columns.upperBound < set.table.columnWidths.count {
				columns[data.columns.upperBound - 1] = set.table.columnBreaks.contains(data.columns.upperBound - 1)
			}
			if data.lines.upperBound < set.table.lineHeights.count {
				lines[data.lines.upperBound - 1] = set.table.lineBreaks.contains(data.lines.upperBound - 1)
			}
		}
		return (columns, lines)
	}
}

/// A strip of tiles as printed: names in rounded boxes.
struct PrintedTiles: View {
	let tiles: [String]
	let width: CGFloat
	let height: CGFloat

	var body: some View {
		HStack(spacing: 4) {
			ForEach(Array(tiles.enumerated()), id: \.offset) { _, name in
				Text(verbatim: name)
					.font(GridMetrics.font)
					.lineLimit(1)
					.padding(.horizontal, GridMetrics.tilePadding)
					.padding(.vertical, 2)
					.background(GridStyle.tileFill, in: RoundedRectangle(cornerRadius: 4))
			}
		}
		.padding(.horizontal, 4)
		.foregroundStyle(Color.black)
		.frame(width: width, height: height, alignment: .leading)
		.clipped()
	}
}

/// Texts of printed pages, in the module's string catalog.
enum PrintStrings {
	static func pageTile(category: String, item: String) -> String {
		String(format: String(localized: "print.pageTile", bundle: .module), category, item)
	}
}
