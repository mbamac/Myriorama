// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation

/// An item of a category, as stored in a view.
public struct ItemRef: Codable, Hashable, Sendable {
	public var category: CategoryID
	public var item: ItemID

	public init(category: CategoryID, item: ItemID) {
		self.category = category
		self.item = item
	}
}

/// An item hidden in a view: everywhere, or only where it occurs together
/// with the items of `within`, which belong to other categories of the
/// same area.
public struct HiddenItem: Codable, Hashable, Sendable {
	public var category: CategoryID
	public var item: ItemID
	/// Items narrowing which occurrences are hidden; empty for all of them.
	public var within: [ItemRef]

	public init(category: CategoryID, item: ItemID, within: [ItemRef] = []) {
		self.category = category
		self.item = item
		self.within = within.sorted { $0.category.uuid.uuidString < $1.category.uuid.uuidString }
	}

	private enum CodingKeys: String, CodingKey {
		case category, item, within
	}

	public init(from decoder: any Decoder) throws {
		let container = try decoder.container(keyedBy: CodingKeys.self)
		self.init(
			category: try container.decode(CategoryID.self, forKey: .category),
			item: try container.decode(ItemID.self, forKey: .item),
			within: try container.decodeIfPresent([ItemRef].self, forKey: .within) ?? []
		)
	}

	public func encode(to encoder: any Encoder) throws {
		var container = encoder.container(keyedBy: CodingKeys.self)
		try container.encode(category, forKey: .category)
		try container.encode(item, forKey: .item)
		if !within.isEmpty {
			try container.encode(within, forKey: .within)
		}
	}
}

/// What a view shows besides its data.
public struct ViewSettings: Codable, Equatable, Sendable {
	/// How the names of the row categories stand.
	public enum RowLayout: String, Codable, Sendable, CaseIterable {
		/// One column of names per category, outer names spanning the inner.
		case block
		/// One column; an outer name on a line of its own above the names
		/// inside it, which are indented.
		case outline
	}

	public var rowItemNames: Bool
	public var columnItemNames: Bool
	public var pageItemNames: Bool
	public var itemMarkers: Bool
	public var itemGridLines: Bool
	public var cellGridLines: Bool
	public var worksheetGrid: Bool
	public var categoryTiles: Bool
	public var pageBreaks: Bool
	public var rowLayout: RowLayout
	public var applyStylesToAllViews: Bool
	public var autoMarkCalculatingFormulas: Bool

	public init(
		rowItemNames: Bool = true, columnItemNames: Bool = true, pageItemNames: Bool = true, itemMarkers: Bool = true,
		itemGridLines: Bool = true, cellGridLines: Bool = true, worksheetGrid: Bool = true, categoryTiles: Bool = true,
		pageBreaks: Bool = false, rowLayout: RowLayout = .block, applyStylesToAllViews: Bool = true, autoMarkCalculatingFormulas: Bool = true
	) {
		self.rowItemNames = rowItemNames
		self.columnItemNames = columnItemNames
		self.pageItemNames = pageItemNames
		self.itemMarkers = itemMarkers
		self.itemGridLines = itemGridLines
		self.cellGridLines = cellGridLines
		self.worksheetGrid = worksheetGrid
		self.categoryTiles = categoryTiles
		self.pageBreaks = pageBreaks
		self.rowLayout = rowLayout
		self.applyStylesToAllViews = applyStylesToAllViews
		self.autoMarkCalculatingFormulas = autoMarkCalculatingFormulas
	}

	private enum CodingKeys: String, CodingKey {
		case rowItemNames, columnItemNames, pageItemNames, itemMarkers, itemGridLines, cellGridLines, worksheetGrid
		case categoryTiles, pageBreaks, rowLayout, applyStylesToAllViews, autoMarkCalculatingFormulas
	}

	/// Settings missing from a file take their default values.
	public init(from decoder: any Decoder) throws {
		let container = try decoder.container(keyedBy: CodingKeys.self)
		let defaults = ViewSettings()
		func flag(_ key: CodingKeys, _ value: Bool) throws -> Bool {
			try container.decodeIfPresent(Bool.self, forKey: key) ?? value
		}
		rowItemNames = try flag(.rowItemNames, defaults.rowItemNames)
		columnItemNames = try flag(.columnItemNames, defaults.columnItemNames)
		pageItemNames = try flag(.pageItemNames, defaults.pageItemNames)
		itemMarkers = try flag(.itemMarkers, defaults.itemMarkers)
		itemGridLines = try flag(.itemGridLines, defaults.itemGridLines)
		cellGridLines = try flag(.cellGridLines, defaults.cellGridLines)
		worksheetGrid = try flag(.worksheetGrid, defaults.worksheetGrid)
		categoryTiles = try flag(.categoryTiles, defaults.categoryTiles)
		pageBreaks = try flag(.pageBreaks, defaults.pageBreaks)
		rowLayout = (try? container.decodeIfPresent(RowLayout.self, forKey: .rowLayout)) ?? defaults.rowLayout
		applyStylesToAllViews = try flag(.applyStylesToAllViews, defaults.applyStylesToAllViews)
		autoMarkCalculatingFormulas = try flag(.autoMarkCalculatingFormulas, defaults.autoMarkCalculatingFormulas)
	}
}
