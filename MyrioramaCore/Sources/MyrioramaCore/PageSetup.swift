// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation

/// Margins of a printed page in points.
public struct PageMargins: Codable, Hashable, Sendable {
	public var top: Double
	public var bottom: Double
	public var left: Double
	public var right: Double

	public init(top: Double, bottom: Double, left: Double, right: Double) {
		self.top = top
		self.bottom = bottom
		self.left = left
		self.right = right
	}

	/// An inch above and below, half an inch at the sides.
	public static let view = PageMargins(top: 72, bottom: 72, left: 36, right: 36)
	/// Half an inch on every side.
	public static let presentation = PageMargins(top: 36, bottom: 36, left: 36, right: 36)
}

/// How a view or a presentation is printed. Stored with the part; fields
/// missing from a file take their default values, and defaults are left
/// out when saving.
public struct PageSetup: Codable, Hashable, Sendable {
	/// Which pages carry the names of rows and columns.
	public enum ItemNames: String, Codable, Sendable, CaseIterable {
		case allPages
		case topAndLeftPages
	}

	/// The order pages are numbered in.
	public enum PageOrder: String, Codable, Sendable, CaseIterable {
		case leftToRight
		case topToBottom
	}

	public static let scalingRange = 10...1000
	public static let firstPageRange = 1...9999
	public static let defaultHeader = "{C}{M}"
	public static let defaultFooter = "{C}Page {#}"

	/// The paper in portrait; `nil` for the system's default paper.
	public var paper: PageSize?
	public var landscape: Bool
	public var dataPane: Bool
	public var formulaPane: Bool
	public var bothPanesOnSamePage: Bool
	public var itemNames: ItemNames
	public var pageOrder: PageOrder
	public var margins: PageMargins
	public var centerHorizontally: Bool
	public var centerVertically: Bool
	/// Percent.
	public var scaling: Int
	public var fitToPage: Bool
	public var firstPageNumber: Int
	public var header: String
	public var footer: String

	public init(
		paper: PageSize? = nil, landscape: Bool = false, dataPane: Bool = true, formulaPane: Bool = true, bothPanesOnSamePage: Bool = false,
		itemNames: ItemNames = .allPages, pageOrder: PageOrder = .leftToRight, margins: PageMargins = .view,
		centerHorizontally: Bool = false, centerVertically: Bool = false, scaling: Int = 100, fitToPage: Bool = false,
		firstPageNumber: Int = 1, header: String = PageSetup.defaultHeader, footer: String = PageSetup.defaultFooter
	) {
		self.paper = paper
		self.landscape = landscape
		self.dataPane = dataPane
		self.formulaPane = formulaPane
		self.bothPanesOnSamePage = bothPanesOnSamePage
		self.itemNames = itemNames
		self.pageOrder = pageOrder
		self.margins = margins
		self.centerHorizontally = centerHorizontally
		self.centerVertically = centerVertically
		self.scaling = min(max(scaling, Self.scalingRange.lowerBound), Self.scalingRange.upperBound)
		self.fitToPage = fitToPage
		self.firstPageNumber = min(max(firstPageNumber, Self.firstPageRange.lowerBound), Self.firstPageRange.upperBound)
		self.header = header
		self.footer = footer
	}

	/// The defaults of a presentation: half-inch margins on every side.
	public static let presentation = PageSetup(margins: .presentation)

	/// The paper as printed, turned for landscape; `fallback` stands for
	/// the system's default paper.
	public func paperSize(fallback: PageSize) -> (width: Double, height: Double) {
		let paper = paper ?? fallback
		return landscape ? (paper.height, paper.width) : (paper.width, paper.height)
	}

	/// The printable area: the paper without the margins.
	public func printableSize(fallback: PageSize) -> (width: Double, height: Double) {
		let paper = paperSize(fallback: fallback)
		return (max(paper.width - margins.left - margins.right, 1), max(paper.height - margins.top - margins.bottom, 1))
	}

	private enum CodingKeys: String, CodingKey {
		case paper, landscape, dataPane, formulaPane, bothPanesOnSamePage, itemNames, pageOrder, margins
		case centerHorizontally, centerVertically, scaling, fitToPage, firstPageNumber, header, footer
	}

	private struct Paper: Codable {
		var width: Double
		var height: Double
	}

	public init(from decoder: any Decoder) throws {
		try self.init(from: decoder, defaults: PageSetup())
	}

	/// Reads a page setup whose missing fields take `defaults`.
	public init(from decoder: any Decoder, defaults: PageSetup) throws {
		let container = try decoder.container(keyedBy: CodingKeys.self)
		func value<T: Decodable>(_ key: CodingKeys, _ fallback: T) -> T {
			(try? container.decodeIfPresent(T.self, forKey: key)) ?? nil ?? fallback
		}
		let paper = (try? container.decodeIfPresent(Paper.self, forKey: .paper)) ?? nil
		self.init(
			paper: paper.map { PageSize(width: $0.width, height: $0.height) } ?? defaults.paper,
			landscape: value(.landscape, defaults.landscape),
			dataPane: value(.dataPane, defaults.dataPane),
			formulaPane: value(.formulaPane, defaults.formulaPane),
			bothPanesOnSamePage: value(.bothPanesOnSamePage, defaults.bothPanesOnSamePage),
			itemNames: value(.itemNames, defaults.itemNames),
			pageOrder: value(.pageOrder, defaults.pageOrder),
			margins: value(.margins, defaults.margins),
			centerHorizontally: value(.centerHorizontally, defaults.centerHorizontally),
			centerVertically: value(.centerVertically, defaults.centerVertically),
			scaling: value(.scaling, defaults.scaling),
			fitToPage: value(.fitToPage, defaults.fitToPage),
			firstPageNumber: value(.firstPageNumber, defaults.firstPageNumber),
			header: value(.header, defaults.header),
			footer: value(.footer, defaults.footer)
		)
		// A file may name neither pane; the data is printed then.
		if !dataPane, !formulaPane {
			dataPane = true
		}
	}

	public func encode(to encoder: any Encoder) throws {
		try encode(to: encoder, defaults: PageSetup())
	}

	/// Writes the fields that differ from `defaults`.
	public func encode(to encoder: any Encoder, defaults: PageSetup) throws {
		var container = encoder.container(keyedBy: CodingKeys.self)
		if let paper, paper != defaults.paper {
			try container.encode(Paper(width: paper.width, height: paper.height), forKey: .paper)
		}
		func write<T: Encodable & Equatable>(_ value: T, _ fallback: T, _ key: CodingKeys) throws {
			if value != fallback {
				try container.encode(value, forKey: key)
			}
		}
		try write(landscape, defaults.landscape, .landscape)
		try write(dataPane, defaults.dataPane, .dataPane)
		try write(formulaPane, defaults.formulaPane, .formulaPane)
		try write(bothPanesOnSamePage, defaults.bothPanesOnSamePage, .bothPanesOnSamePage)
		try write(itemNames, defaults.itemNames, .itemNames)
		try write(pageOrder, defaults.pageOrder, .pageOrder)
		try write(margins, defaults.margins, .margins)
		try write(centerHorizontally, defaults.centerHorizontally, .centerHorizontally)
		try write(centerVertically, defaults.centerVertically, .centerVertically)
		try write(scaling, defaults.scaling, .scaling)
		try write(fitToPage, defaults.fitToPage, .fitToPage)
		try write(firstPageNumber, defaults.firstPageNumber, .firstPageNumber)
		try write(header, defaults.header, .header)
		try write(footer, defaults.footer, .footer)
	}
}

/// A page break set by hand in a view: after the row or column of the
/// grid whose items, one of each category of the area, are `items`.
public struct ManualBreak: Codable, Hashable, Sendable {
	public enum Area: String, Codable, Sendable {
		case rows
		case columns
	}

	public var area: Area
	public var items: [ItemRef]

	public init(area: Area, items: [ItemRef]) {
		self.area = area
		self.items = items.sorted { $0.category.uuid.uuidString < $1.category.uuid.uuidString }
	}
}
