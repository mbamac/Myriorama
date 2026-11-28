// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation

/// The sizes of a printed table at 100%, in points: what pagination cuts
/// into pages.
public struct PrintTable: Equatable, Sendable {
	public var columnWidths: [Double]
	/// Lines of the row area: rows, and in the outline layout the names
	/// standing on lines of their own.
	public var lineHeights: [Double]
	public var rowNamesWidth: Double
	public var columnNamesHeight: Double
	/// The strip of page and column tiles above the column names.
	public var topTilesHeight: Double
	/// The strip of row tiles under the cells.
	public var bottomTilesHeight: Double
	/// Columns after which a page break is set by hand.
	public var columnBreaks: Set<Int>
	/// Lines after which a page break is set by hand.
	public var lineBreaks: Set<Int>

	public init(columnWidths: [Double], lineHeights: [Double], rowNamesWidth: Double = 0, columnNamesHeight: Double = 0, topTilesHeight: Double = 0, bottomTilesHeight: Double = 0, columnBreaks: Set<Int> = [], lineBreaks: Set<Int> = []) {
		self.columnWidths = columnWidths
		self.lineHeights = lineHeights
		self.rowNamesWidth = rowNamesWidth
		self.columnNamesHeight = columnNamesHeight
		self.topTilesHeight = topTilesHeight
		self.bottomTilesHeight = bottomTilesHeight
		self.columnBreaks = columnBreaks
		self.lineBreaks = lineBreaks
	}

	public var width: Double {
		rowNamesWidth + columnWidths.reduce(0, +)
	}

	public var height: Double {
		topTilesHeight + columnNamesHeight + lineHeights.reduce(0, +) + bottomTilesHeight
	}
}

/// One printed page.
public struct PrintPage: Equatable, Sendable {
	/// A part of a table on a page.
	public struct Data: Equatable, Sendable {
		/// The table: the page set of the page area.
		public var set: Int
		public var columns: Range<Int>
		public var lines: Range<Int>
		public var showsRowNames: Bool
		/// The column names and the tiles above them.
		public var showsColumnNames: Bool
		/// The row tiles under the cells.
		public var showsRowTiles: Bool
		public var scale: Double
		/// The size of the part on the page, scaled.
		public var width: Double
		public var height: Double
	}

	/// A formula on a page, its top in points from the top of the
	/// printable area.
	public struct Formula: Equatable, Sendable {
		public var index: Int
		public var top: Double
	}

	/// Number as printed, from the first page number.
	public var number: Int
	public var data: Data?
	public var formulas: [Formula]
}

/// Cuts tables and the formula list into printed pages.
public enum Pagination {
	/// Space between a table and formulas on its page.
	public static let formulaGap = 18.0
	static let tolerance = 0.001

	/// The scale of a table: the page setup's scaling, or with `Fit to
	/// page` the one that puts the whole table on one page (not larger
	/// than 100%, not smaller than 10%).
	public static func scale(of table: PrintTable, setup: PageSetup, printable: (width: Double, height: Double)) -> Double {
		guard setup.fitToPage else {
			return Double(setup.scaling) / 100
		}
		let fit = min(1, printable.width / max(table.width, 1), printable.height / max(table.height, 1))
		return max(fit, Double(PageSetup.scalingRange.lowerBound) / 100)
	}

	/// The pages of `tables` (one per page set, printed in turn) and of
	/// formulas whose wrapped heights at 100% are `formulaHeights`.
	public static func pages(tables: [PrintTable], formulaHeights: [Double], setup: PageSetup, printable: (width: Double, height: Double)) -> [PrintPage] {
		var pages: [PrintPage] = []
		if setup.dataPane {
			for (set, table) in tables.enumerated() {
				pages += dataPages(table, set: set, setup: setup, printable: printable)
			}
		}
		if setup.formulaPane, !formulaHeights.isEmpty {
			pages = placeFormulas(formulaHeights, after: pages, sharing: setup.dataPane && setup.bothPanesOnSamePage, setup: setup, printable: printable)
		}
		for index in pages.indices {
			pages[index].number = setup.firstPageNumber + index
		}
		return pages
	}

	/// Pages of one table in the page order.
	static func dataPages(_ table: PrintTable, set: Int, setup: PageSetup, printable: (width: Double, height: Double)) -> [PrintPage] {
		let scale = scale(of: table, setup: setup, printable: printable)
		let width = printable.width / scale
		let height = printable.height / scale
		let everyPage = setup.itemNames == .allPages
		let columnChunks = chunks(table.columnWidths, breaks: table.columnBreaks) { index in
			width - (index == 0 || everyPage ? table.rowNamesWidth : 0)
		}
		let lineChunks = chunks(table.lineHeights, breaks: table.lineBreaks) { index in
			height - (index == 0 || everyPage ? table.topTilesHeight + table.columnNamesHeight : 0) - table.bottomTilesHeight
		}
		func page(row: Int, column: Int) -> PrintPage {
			let columns = columnChunks[column]
			let lines = lineChunks[row]
			let rowNames = column == 0 || everyPage
			let columnNames = row == 0 || everyPage
			let partWidth = (rowNames ? table.rowNamesWidth : 0) + table.columnWidths[columns].reduce(0, +)
			let partHeight = (columnNames ? table.topTilesHeight + table.columnNamesHeight : 0) + table.lineHeights[lines].reduce(0, +) + (rowNames ? table.bottomTilesHeight : 0)
			let data = PrintPage.Data(
				set: set, columns: columns, lines: lines, showsRowNames: rowNames, showsColumnNames: columnNames, showsRowTiles: rowNames,
				scale: scale, width: min(partWidth * scale, printable.width), height: min(partHeight * scale, printable.height)
			)
			return PrintPage(number: 0, data: data, formulas: [])
		}
		var pages: [PrintPage] = []
		switch setup.pageOrder {
		case .leftToRight:
			for row in lineChunks.indices {
				for column in columnChunks.indices {
					pages.append(page(row: row, column: column))
				}
			}
		case .topToBottom:
			for column in columnChunks.indices {
				for row in lineChunks.indices {
					pages.append(page(row: row, column: column))
				}
			}
		}
		return pages
	}

	/// Consecutive runs of `sizes` fitting the room of each chunk, cut also
	/// after `breaks`; one entry larger than the room stands alone. An empty
	/// list gives one empty chunk, so a table without rows still prints its
	/// names.
	static func chunks(_ sizes: [Double], breaks: Set<Int>, room: (Int) -> Double) -> [Range<Int>] {
		var chunks: [Range<Int>] = []
		var start = 0
		while start < sizes.count {
			let available = room(chunks.count)
			var end = start
			var used = 0.0
			while end < sizes.count {
				if end > start, used + sizes[end] > available + tolerance {
					break
				}
				used += sizes[end]
				end += 1
				if breaks.contains(end - 1) {
					break
				}
			}
			chunks.append(start..<end)
			start = end
		}
		return chunks.isEmpty ? [0..<0] : chunks
	}

	/// Adds the formulas: below the table of the last page when sharing and
	/// the first fits there, else on pages of their own. A formula taller
	/// than a page stands alone on it.
	static func placeFormulas(_ heights: [Double], after data: [PrintPage], sharing: Bool, setup: PageSetup, printable: (width: Double, height: Double)) -> [PrintPage] {
		var pages = data
		let scale = Double(setup.scaling) / 100
		var top: Double
		if sharing, let last = pages.last, let table = last.data, table.height + formulaGap + heights[0] * scale <= printable.height + tolerance {
			top = table.height + formulaGap
		} else {
			pages.append(PrintPage(number: 0, data: nil, formulas: []))
			top = 0
		}
		for (index, height) in heights.enumerated() {
			let scaled = height * scale
			let pageIsEmpty = pages[pages.count - 1].data == nil && pages[pages.count - 1].formulas.isEmpty
			if top + scaled > printable.height + tolerance, !pageIsEmpty {
				pages.append(PrintPage(number: 0, data: nil, formulas: []))
				top = 0
			}
			pages[pages.count - 1].formulas.append(PrintPage.Formula(index: index, top: top))
			top += scaled
		}
		return pages
	}
}
