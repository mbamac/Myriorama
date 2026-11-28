// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation

public struct Item: Codable, Equatable, Sendable, Identifiable {
	public let id: ItemID
	public var name: String
	/// The group the item is a member of; `nil` at the top of the category.
	public var group: GroupID?

	public init(id: ItemID = ItemID(), name: String, group: GroupID? = nil) {
		self.id = id
		self.name = name
		self.group = group
	}
}

/// A named run of neighbouring members of one parent. Its position follows
/// from its leaves, which stand together in the item order.
public struct ItemGroup: Codable, Equatable, Sendable, Identifiable {
	public let id: GroupID
	public var name: String
	/// The enclosing group; `nil` at the top of the category.
	public var parent: GroupID?
	/// The item computing the group's summary, its last member.
	public var summary: ItemID?

	public init(id: GroupID = GroupID(), name: String, parent: GroupID? = nil, summary: ItemID? = nil) {
		self.id = id
		self.name = name
		self.parent = parent
		self.summary = summary
	}
}

public struct ItemCategory: Codable, Equatable, Sendable, Identifiable {
	public let id: CategoryID
	public var name: String
	/// Letter from the default name given at creation; used in default item
	/// and group names and kept when the category is renamed.
	public let letter: String
	/// Number for the next default item or group name. It never decreases
	/// when items are deleted.
	public var nextNumber: Int
	/// Leaves of the member tree in structural order, each naming its group.
	public var items: [Item]
	/// Groups of the category, in no particular order.
	public var groups: [ItemGroup]

	public init(id: CategoryID = CategoryID(), name: String, letter: String, nextNumber: Int, items: [Item], groups: [ItemGroup] = []) {
		self.id = id
		self.name = name
		self.letter = letter
		self.nextNumber = nextNumber
		self.items = items
		self.groups = groups
	}

	private enum CodingKeys: String, CodingKey {
		case id, name, letter, nextNumber, items, groups
	}

	public init(from decoder: any Decoder) throws {
		let container = try decoder.container(keyedBy: CodingKeys.self)
		id = try container.decode(CategoryID.self, forKey: .id)
		name = try container.decode(String.self, forKey: .name)
		letter = try container.decode(String.self, forKey: .letter)
		nextNumber = try container.decode(Int.self, forKey: .nextNumber)
		items = try container.decode([Item].self, forKey: .items)
		// Files written before groups existed have none.
		groups = try container.decodeIfPresent([ItemGroup].self, forKey: .groups) ?? []
	}

	public func index(of item: ItemID) -> Int? {
		items.firstIndex { $0.id == item }
	}

	public func item(_ id: ItemID) -> Item? {
		items.first { $0.id == id }
	}
}

/// One line of the formula list; its position in the list is its priority.
public struct Formula: Codable, Equatable, Sendable, Identifiable {
	public let id: FormulaID
	public var text: String
	/// Edited while formulas are not checked automatically: not calculated
	/// until checked.
	public var isUnchecked: Bool

	public init(id: FormulaID = FormulaID(), text: String, isUnchecked: Bool = false) {
		self.id = id
		self.text = text
		self.isUnchecked = isUnchecked
	}

	private enum CodingKeys: String, CodingKey {
		case id, text, isUnchecked
	}

	public init(from decoder: any Decoder) throws {
		let container = try decoder.container(keyedBy: CodingKeys.self)
		id = try container.decode(FormulaID.self, forKey: .id)
		text = try container.decode(String.self, forKey: .text)
		isUnchecked = try container.decodeIfPresent(Bool.self, forKey: .isUnchecked) ?? false
	}

	public func encode(to encoder: any Encoder) throws {
		var container = encoder.container(keyedBy: CodingKeys.self)
		try container.encode(id, forKey: .id)
		try container.encode(text, forKey: .text)
		if isUnchecked {
			try container.encode(isUnchecked, forKey: .isUnchecked)
		}
	}
}

/// What is selected in a view.
public enum Selection: Codable, Equatable, Sendable {
	/// A rectangle of cells between the active cell and the opposite
	/// corner, which may lie on another page.
	case cells(active: CellKey, corner: CellKey)
	case items(ItemSelection)
	case category(CategoryID)

	public static func cell(_ key: CellKey) -> Selection {
		.cells(active: key, corner: key)
	}
}

/// Items of one category with their cells, optionally refined by items of
/// other categories to the cells those items share.
public struct ItemSelection: Codable, Equatable, Sendable {
	/// Which part of the selected items counts.
	public enum Scope: String, Codable, Sendable {
		case namesAndCells
		case namesOnly
		case cellsOnly
	}

	/// Items of other categories narrowing the selection.
	public struct Refinement: Codable, Hashable, Sendable {
		public var category: CategoryID
		public var items: [ItemID]

		public init(category: CategoryID, items: [ItemID]) {
			self.category = category
			self.items = items
		}
	}

	public var category: CategoryID
	/// In structural order; the leaves of selected groups included.
	public var items: [ItemID]
	/// The item keyboard commands act on; one of `items`. With an active
	/// group, its first leaf.
	public var active: ItemID
	/// Groups whose names are selected, in structural order.
	public var groups: [GroupID]
	/// The group whose name is active instead of an item's.
	public var activeGroup: GroupID?
	/// Header entry (row or column) where the active name was chosen, as
	/// an item of an outer level occurs once per combination of the levels
	/// outside it, and an inner one under every outer item.
	public var occurrence: Int
	public var refinements: [Refinement]
	public var scope: Scope

	public init(category: CategoryID, items: [ItemID], active: ItemID, groups: [GroupID] = [], activeGroup: GroupID? = nil, occurrence: Int = 0, refinements: [Refinement] = [], scope: Scope = .namesAndCells) {
		self.category = category
		self.items = items
		self.active = active
		self.groups = groups
		self.activeGroup = activeGroup
		self.occurrence = occurrence
		self.refinements = refinements
		self.scope = scope
	}

	public init(category: CategoryID, item: ItemID, occurrence: Int = 0) {
		self.init(category: category, items: [item], active: item, occurrence: occurrence)
	}

	/// The name of `group` with all its leaves.
	public init(category: ItemCategory, group: GroupID, occurrence: Int = 0) {
		let leaves = category.leaves(of: group)
		self.init(category: category.id, items: leaves, active: leaves[0], groups: [group], activeGroup: group, occurrence: occurrence)
	}

	private enum CodingKeys: String, CodingKey {
		case category, items, active, groups, activeGroup, occurrence, refinements, scope
	}

	public init(from decoder: any Decoder) throws {
		let container = try decoder.container(keyedBy: CodingKeys.self)
		category = try container.decode(CategoryID.self, forKey: .category)
		items = try container.decode([ItemID].self, forKey: .items)
		active = try container.decode(ItemID.self, forKey: .active)
		groups = try container.decodeIfPresent([GroupID].self, forKey: .groups) ?? []
		activeGroup = try container.decodeIfPresent(GroupID.self, forKey: .activeGroup)
		occurrence = try container.decode(Int.self, forKey: .occurrence)
		refinements = try container.decode([Refinement].self, forKey: .refinements)
		scope = try container.decode(Scope.self, forKey: .scope)
	}
}

/// Placement of the categories of a view: three ordered areas, each
/// outermost first.
public struct Arrangement: Codable, Equatable, Sendable {
	public enum Area: String, Codable, Sendable, CaseIterable {
		case rows
		case columns
		case pages
	}

	public var rows: [CategoryID]
	public var columns: [CategoryID]
	public var pages: [CategoryID]

	public init(rows: [CategoryID], columns: [CategoryID], pages: [CategoryID] = []) {
		self.rows = rows
		self.columns = columns
		self.pages = pages
	}

	public subscript(area: Area) -> [CategoryID] {
		get {
			switch area {
			case .rows: rows
			case .columns: columns
			case .pages: pages
			}
		}
		set {
			switch area {
			case .rows: rows = newValue
			case .columns: columns = newValue
			case .pages: pages = newValue
			}
		}
	}

	public func area(of category: CategoryID) -> (area: Area, index: Int)? {
		for area in Area.allCases {
			if let index = self[area].firstIndex(of: category) {
				return (area, index)
			}
		}
		return nil
	}

	public var all: [CategoryID] {
		rows + columns + pages
	}
}

/// A view of a worksheet: arrangement of categories and interface state.
/// Structure and data belong to the worksheet and are shared by its views.
public struct SheetView: Codable, Equatable, Sendable, Identifiable {
	public let id: ViewID
	public var name: String
	public var arrangement: Arrangement
	/// Shown item of each page category; a category without an entry shows
	/// its first item.
	public var pageItems: [CategoryID: ItemID]
	public var selection: Selection?
	/// Groups shown as their header and summary only.
	public var collapsed: Set<GroupID>
	/// Items not shown in this view. Entries of deleted items stay, so undo
	/// brings an item back hidden; they are left out when saving.
	public var hidden: [HiddenItem]
	public var settings: ViewSettings
	public var note: String
	/// Own styles of a view that does not apply styles to all views;
	/// `nil` while it shows the worksheet's.
	public var styles: StyleSet?
	/// How the view is printed.
	public var pageSetup: PageSetup
	/// Page breaks set by hand. Entries of deleted items stay, like hidden
	/// items, and are left out when saving.
	public var manualBreaks: [ManualBreak]

	public init(id: ViewID = ViewID(), name: String, rows: [CategoryID], columns: [CategoryID], pages: [CategoryID] = [], pageItems: [CategoryID: ItemID] = [:], selection: Selection? = nil, collapsed: Set<GroupID> = [], hidden: [HiddenItem] = [], settings: ViewSettings = ViewSettings(), note: String = "", styles: StyleSet? = nil, pageSetup: PageSetup = PageSetup(), manualBreaks: [ManualBreak] = []) {
		self.id = id
		self.name = name
		self.arrangement = Arrangement(rows: rows, columns: columns, pages: pages)
		self.pageItems = pageItems
		self.selection = selection
		self.collapsed = collapsed
		self.hidden = hidden
		self.settings = settings
		self.note = note
		self.styles = styles
		self.pageSetup = pageSetup
		self.manualBreaks = manualBreaks
	}

	public var rows: [CategoryID] {
		arrangement.rows
	}

	public var columns: [CategoryID] {
		arrangement.columns
	}

	public var pages: [CategoryID] {
		arrangement.pages
	}

	private enum CodingKeys: String, CodingKey {
		case id, name, rows, columns, pages, pageItems, selection, collapsed, hidden, settings, note, styles, pageSetup, manualBreaks
	}

	/// One shown page.
	private struct PageItem: Codable {
		var category: CategoryID
		var item: ItemID
	}

	public init(from decoder: any Decoder) throws {
		let container = try decoder.container(keyedBy: CodingKeys.self)
		id = try container.decode(ViewID.self, forKey: .id)
		name = try container.decode(String.self, forKey: .name)
		arrangement = Arrangement(
			rows: try container.decode([CategoryID].self, forKey: .rows),
			columns: try container.decode([CategoryID].self, forKey: .columns),
			pages: try container.decode([CategoryID].self, forKey: .pages)
		)
		let pages = try container.decodeIfPresent([PageItem].self, forKey: .pageItems) ?? []
		pageItems = Dictionary(pages.map { ($0.category, $0.item) }, uniquingKeysWith: { first, _ in first })
		// The selection is interface state: one that cannot be read (from an
		// earlier form) is dropped instead of refusing the file.
		selection = (try? container.decodeIfPresent(Selection.self, forKey: .selection)) ?? nil
		collapsed = Set(try container.decodeIfPresent([GroupID].self, forKey: .collapsed) ?? [])
		// Files written before views could hide items or had settings.
		hidden = try container.decodeIfPresent([HiddenItem].self, forKey: .hidden) ?? []
		settings = try container.decodeIfPresent(ViewSettings.self, forKey: .settings) ?? ViewSettings()
		note = try container.decodeIfPresent(String.self, forKey: .note) ?? ""
		styles = settings.applyStylesToAllViews ? nil : (try? container.decodeIfPresent(StyleSet.self, forKey: .styles)) ?? nil
		// Files written before printing have neither.
		pageSetup = try container.decodeIfPresent(PageSetup.self, forKey: .pageSetup) ?? PageSetup()
		manualBreaks = try container.decodeIfPresent([ManualBreak].self, forKey: .manualBreaks) ?? []
	}

	public func encode(to encoder: any Encoder) throws {
		var container = encoder.container(keyedBy: CodingKeys.self)
		try container.encode(id, forKey: .id)
		try container.encode(name, forKey: .name)
		try container.encode(arrangement.rows, forKey: .rows)
		try container.encode(arrangement.columns, forKey: .columns)
		try container.encode(arrangement.pages, forKey: .pages)
		let pages = pageItems.map { PageItem(category: $0.key, item: $0.value) }.sorted { $0.category.uuid.uuidString < $1.category.uuid.uuidString }
		try container.encode(pages, forKey: .pageItems)
		try container.encodeIfPresent(selection, forKey: .selection)
		if !collapsed.isEmpty {
			try container.encode(collapsed.sorted { $0.uuid.uuidString < $1.uuid.uuidString }, forKey: .collapsed)
		}
		if !hidden.isEmpty {
			try container.encode(hidden, forKey: .hidden)
		}
		try container.encode(settings, forKey: .settings)
		if !note.isEmpty {
			try container.encode(note, forKey: .note)
		}
		try container.encodeIfPresent(styles, forKey: .styles)
		if pageSetup != PageSetup() {
			try container.encode(pageSetup, forKey: .pageSetup)
		}
		if !manualBreaks.isEmpty {
			try container.encode(manualBreaks, forKey: .manualBreaks)
		}
	}
}

public struct Worksheet: Codable, Equatable, Sendable, Identifiable {
	public let id: WorksheetID
	public var name: String
	/// Categories in creation order; cell keys follow this order.
	public var categories: [ItemCategory]
	public var formulas: [Formula]
	public var cells: CellStore
	public var views: [SheetView]
	/// Styles shared by the views that apply styles to all views.
	public var styles: StyleSet

	public init(id: WorksheetID = WorksheetID(), name: String, categories: [ItemCategory], formulas: [Formula], cells: CellStore = CellStore(), views: [SheetView], styles: StyleSet = StyleSet()) {
		self.id = id
		self.name = name
		self.categories = categories
		self.formulas = formulas
		self.cells = cells
		self.views = views
		self.styles = styles
	}

	private enum CodingKeys: String, CodingKey {
		case id, name, categories, formulas, cells, views, styles
	}

	public init(from decoder: any Decoder) throws {
		let container = try decoder.container(keyedBy: CodingKeys.self)
		id = try container.decode(WorksheetID.self, forKey: .id)
		name = try container.decode(String.self, forKey: .name)
		categories = try container.decode([ItemCategory].self, forKey: .categories)
		formulas = try container.decode([Formula].self, forKey: .formulas)
		cells = try container.decode(CellStore.self, forKey: .cells)
		// Files written before styles existed have none.
		let styles = (try? container.decodeIfPresent(StyleSet.self, forKey: .styles)) ?? nil ?? StyleSet()
		self.styles = styles
		// A view keeping its own styles without them (from an earlier file)
		// starts from the worksheet's.
		views = try container.decode([SheetView].self, forKey: .views).map { view in
			var view = view
			if !view.settings.applyStylesToAllViews, view.styles == nil {
				view.styles = styles
			}
			return view
		}
	}

	public func encode(to encoder: any Encoder) throws {
		var container = encoder.container(keyedBy: CodingKeys.self)
		try container.encode(id, forKey: .id)
		try container.encode(name, forKey: .name)
		try container.encode(categories, forKey: .categories)
		try container.encode(formulas, forKey: .formulas)
		try container.encode(cells, forKey: .cells)
		try container.encode(views, forKey: .views)
		try container.encode(styles, forKey: .styles)
	}

	public func slot(of category: CategoryID) -> Int? {
		categories.firstIndex { $0.id == category }
	}

	public func category(_ id: CategoryID) -> ItemCategory? {
		categories.first { $0.id == id }
	}

	public func view(_ id: ViewID) -> SheetView? {
		views.first { $0.id == id }
	}

	/// Cell name: item names with the most recently created category first,
	/// independent of the view arrangement.
	public func cellName(_ key: CellKey) -> String {
		zip(categories, key.items).reversed().map { category, item in
			category.item(item)?.name ?? ""
		}.joined(separator: ":")
	}
}

public struct Model: Codable, Equatable, Sendable {
	public var worksheets: [Worksheet]
	public var settings: ModelSettings
	/// Format codes added by the user, shared by the worksheets.
	public var customFormats: [String]
	public var presentations: [Presentation]
	/// The view of the window active last before saving; interface state
	/// written with the document, without undo. Previews of the file show it.
	public var activeView: ViewReference?

	public init(worksheets: [Worksheet], settings: ModelSettings = ModelSettings(), customFormats: [String] = [], presentations: [Presentation] = [], activeView: ViewReference? = nil) {
		self.worksheets = worksheets
		self.settings = settings
		self.customFormats = customFormats
		self.presentations = presentations
		self.activeView = activeView
	}

	private enum CodingKeys: String, CodingKey {
		case worksheets, settings, customFormats, presentations, activeView
	}

	public init(from decoder: any Decoder) throws {
		let container = try decoder.container(keyedBy: CodingKeys.self)
		worksheets = try container.decode([Worksheet].self, forKey: .worksheets)
		settings = try container.decodeIfPresent(ModelSettings.self, forKey: .settings) ?? ModelSettings()
		customFormats = try container.decodeIfPresent([String].self, forKey: .customFormats) ?? []
		presentations = try container.decodeIfPresent([Presentation].self, forKey: .presentations) ?? []
		activeView = try container.decodeIfPresent(ViewReference.self, forKey: .activeView)
	}

	/// A new document: one worksheet with one view, two categories with one
	/// item each, an empty formula line and the only cell selected.
	public static func makeNew(settings: ModelSettings = ModelSettings(), font: FontSpec = .standard) -> Model {
		let worksheet = Worksheet.makeNew(name: Names.defaultWorksheetName(number: 1), font: font)
		return Model(worksheets: [worksheet], settings: settings)
	}

	public func worksheet(_ id: WorksheetID) -> Worksheet? {
		worksheets.first { $0.id == id }
	}

	public func worksheetIndex(_ id: WorksheetID) -> Int? {
		worksheets.firstIndex { $0.id == id }
	}

	/// The view previews show first: the active one when it still exists,
	/// else the first view of the first worksheet.
	public var shownView: ViewReference? {
		if let activeView, worksheet(activeView.worksheet)?.view(activeView.view) != nil {
			return activeView
		}
		return worksheets.first.flatMap { sheet in sheet.views.first.map { ViewReference(worksheet: sheet.id, view: $0.id) } }
	}
}

extension Worksheet {
	/// A new worksheet: one view, two categories with one item each, an
	/// empty formula line and the only cell selected.
	public static func makeNew(name: String, font: FontSpec = .standard) -> Worksheet {
		let rowLetter = Names.letter(at: 0)
		let columnLetter = Names.letter(at: 1)
		let rowItem = Item(name: Names.defaultItemName(letter: rowLetter, number: 1))
		let columnItem = Item(name: Names.defaultItemName(letter: columnLetter, number: 1))
		let rows = ItemCategory(name: Names.defaultCategoryName(letter: rowLetter), letter: rowLetter, nextNumber: 2, items: [rowItem])
		let columns = ItemCategory(name: Names.defaultCategoryName(letter: columnLetter), letter: columnLetter, nextNumber: 2, items: [columnItem])
		let view = SheetView(
			name: Names.defaultViewName(number: 1),
			rows: [rows.id],
			columns: [columns.id],
			selection: .cell(CellKey([rowItem.id, columnItem.id]))
		)
		return Worksheet(
			name: name,
			categories: [rows, columns],
			formulas: [Formula(text: "")],
			views: [view],
			styles: StyleSet(font: font)
		)
	}
}

/// A view of a worksheet.
public struct ViewReference: Codable, Hashable, Sendable {
	public var worksheet: WorksheetID
	public var view: ViewID

	public init(worksheet: WorksheetID, view: ViewID) {
		self.worksheet = worksheet
		self.view = view
	}
}
