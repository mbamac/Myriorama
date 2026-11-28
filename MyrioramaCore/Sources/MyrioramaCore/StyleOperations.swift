// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation

/// What a style change of a selection reaches: cells (a rule target) and
/// names of items and groups.
public struct StyleScope: Equatable, Sendable {
	public var cells: StyleTarget?
	public var names: [NameKey]
	/// The item selection's category, which line levels refer to.
	public var level: LevelKey?
	/// Whether the selection covers the whole page.
	public var isWhole: Bool

	public init(cells: StyleTarget? = nil, names: [NameKey] = [], level: LevelKey? = nil, isWhole: Bool = false) {
		self.cells = cells
		self.names = names
		self.level = level
		self.isWhole = isWhole
	}
}

/// Which lines a line change sets.
public enum LineScope: String, Sendable, CaseIterable {
	case selectedItem
	case levelGrid
	case levelDivider
	case allGrid
	case allDividers
	case topBottom
	case leftRight
}

/// Effective styles of one style set: every field resolved.
public struct StyleResolver: Sendable {
	private struct Rule: Sendable {
		var factors: [(slots: [Int], tuples: Set<[ItemID]>)]
		var style: Style
	}

	public let set: StyleSet
	public let defaults: Style
	private let rules: [Rule]

	public init(set: StyleSet, worksheet: Worksheet) {
		self.set = set
		defaults = Style.defaults(font: set.font)
		var slots: [CategoryID: Int] = [:]
		for (index, category) in worksheet.categories.enumerated() {
			slots[category.id] = index
		}
		rules = set.cellRules.compactMap { rule in
			var factors: [(slots: [Int], tuples: Set<[ItemID]>)] = []
			for factor in rule.target.factors {
				// A factor of a deleted category (which had one item) holds
				// for every cell.
				let factorSlots = factor.categories.compactMap { slots[$0] }
				guard factorSlots.count == factor.categories.count else {
					continue
				}
				factors.append((factorSlots, factor.tuples))
			}
			return Rule(factors: factors, style: rule.style)
		}
	}

	/// The style of a cell: defaults overridden by each rule covering it.
	public func style(for key: CellKey) -> Style {
		var style = defaults
		for rule in rules where covers(rule, key) {
			style = style.overridden(by: rule.style)
		}
		return style
	}

	private func covers(_ rule: Rule, _ key: CellKey) -> Bool {
		rule.factors.allSatisfy { factor in
			factor.tuples.contains(factor.slots.map { key.items[$0] })
		}
	}

	/// The style of the name of an item or a group in an area. The format
	/// does not apply to names.
	public func nameStyle(_ key: NameKey) -> Style {
		var style = defaults
		style.format = nil
		if let own = set.names[key] {
			style = style.overridden(by: own)
		}
		return style
	}
}

/// Styles of the cells of a view's grid. A factor over row categories is
/// checked once per row, one over column categories once per column and
/// page factors once; only factors mixing areas are checked per cell.
/// Cells covered by the same rules share one folded style.
public final class GridStyles {
	private enum Side {
		case rows
		case columns
		case pages
		case cell
	}

	/// A factor with the positions of its categories on its side: in the
	/// row entry, the column entry, the shown pages or the cell key.
	private struct Factor {
		var side: Side
		var positions: [Int]
		var tuples: Set<[ItemID]>
	}

	private let layout: ViewLayout
	private let defaults: Style
	private let styles: [Style]
	private let factors: [[Factor]]
	private let words: Int
	private var pageMask: [UInt64] = []
	private var rowMasks: [Int: [UInt64]] = [:]
	private var columnMasks: [Int: [UInt64]] = [:]
	/// Rules with factors checked per cell.
	private let cellRules: [Int]
	private var folded: [[UInt64]: Style] = [:]

	public init(set: StyleSet, worksheet: Worksheet, layout: ViewLayout) {
		self.layout = layout
		defaults = Style.defaults(font: set.font)
		var slots: [CategoryID: Int] = [:]
		for (index, category) in worksheet.categories.enumerated() {
			slots[category.id] = index
		}
		func positions(of categories: [CategoryID], in list: [CategoryID]) -> [Int]? {
			let found = categories.compactMap { list.firstIndex(of: $0) }
			return found.count == categories.count ? found : nil
		}
		var styles: [Style] = []
		var factors: [[Factor]] = []
		for rule in set.cellRules {
			var ruleFactors: [Factor] = []
			for factor in rule.target.factors {
				// A factor of a deleted category (which had one item) holds
				// for every cell.
				guard factor.categories.allSatisfy({ slots[$0] != nil }) else {
					continue
				}
				if let found = positions(of: factor.categories, in: layout.rowCategories) {
					ruleFactors.append(Factor(side: .rows, positions: found, tuples: factor.tuples))
				} else if let found = positions(of: factor.categories, in: layout.columnCategories) {
					ruleFactors.append(Factor(side: .columns, positions: found, tuples: factor.tuples))
				} else if let found = positions(of: factor.categories, in: layout.pageCategories) {
					ruleFactors.append(Factor(side: .pages, positions: found, tuples: factor.tuples))
				} else {
					ruleFactors.append(Factor(side: .cell, positions: factor.categories.map { slots[$0]! }, tuples: factor.tuples))
				}
			}
			styles.append(rule.style)
			factors.append(ruleFactors)
		}
		self.styles = styles
		self.factors = factors
		words = (styles.count + 63) / 64
		cellRules = factors.indices.filter { factors[$0].contains { $0.side == .cell } }
		pageMask = mask(side: .pages, entry: layout.pages)
	}

	/// Rules whose factors on one side hold for an entry of that side.
	private func mask(side: Side, entry: [ItemID]) -> [UInt64] {
		var mask = [UInt64](repeating: 0, count: words)
		for (index, ruleFactors) in factors.enumerated() {
			let holds = ruleFactors.allSatisfy { factor in
				factor.side != side || factor.tuples.contains(factor.positions.map { entry[$0] })
			}
			if holds {
				mask[index / 64] |= 1 << UInt64(index % 64)
			}
		}
		return mask
	}

	public func style(row: Int, column: Int) -> Style {
		guard !styles.isEmpty else {
			return defaults
		}
		let rowMask = rowMasks[row] ?? {
			let mask = mask(side: .rows, entry: layout.rows[row])
			rowMasks[row] = mask
			return mask
		}()
		let columnMask = columnMasks[column] ?? {
			let mask = mask(side: .columns, entry: layout.columns[column])
			columnMasks[column] = mask
			return mask
		}()
		var combined = (0..<words).map { rowMask[$0] & columnMask[$0] & pageMask[$0] }
		if !cellRules.isEmpty {
			let key = layout.cellKey(row: row, column: column)
			for index in cellRules where combined[index / 64] & (1 << UInt64(index % 64)) != 0 {
				let holds = factors[index].allSatisfy { factor in
					factor.side != .cell || factor.tuples.contains(factor.positions.map { key.items[$0] })
				}
				if !holds {
					combined[index / 64] &= ~(1 << UInt64(index % 64))
				}
			}
		}
		if let style = folded[combined] {
			return style
		}
		var style = defaults
		for index in styles.indices where combined[index / 64] & (1 << UInt64(index % 64)) != 0 {
			style = style.overridden(by: styles[index])
		}
		folded[combined] = style
		return style
	}
}

extension Worksheet {
	/// The style set a view shows: its own when it does not apply styles to
	/// all views.
	public func styleSet(for view: SheetView) -> StyleSet {
		view.styles ?? styles
	}

	/// The edit replacing the style set changes in `view` go to.
	func settingStyles(_ set: StyleSet, in view: SheetView) -> WorksheetEdit? {
		if view.styles != nil {
			return view.styles == set ? nil : .setStyles(view.id, set)
		}
		return styles == set ? nil : .setStyles(nil, set)
	}

	/// The cells and names a selection styles.
	public func styleScope(of selection: Selection, in view: SheetView) -> StyleScope {
		let layout = ViewLayout(worksheet: self, view: view)
		switch selection {
		case .cells(let active, let corner):
			var factors: [StyleTarget.Factor] = []
			guard let start = layout.gridPosition(of: active) else {
				return StyleScope(cells: StyleTarget(factors: [StyleTarget.Factor(categories: categories.map(\.id), tuples: [active.items])]))
			}
			let end = layout.gridPosition(of: corner) ?? start
			let rows = min(start.row, end.row)...max(start.row, end.row)
			let columns = min(start.column, end.column)...max(start.column, end.column)
			let wholeRows = rows.count == layout.rows.count
			let wholeColumns = columns.count == layout.columns.count
			// Only the whole page (select-all) styles cells of items added
			// later; a rectangle names its rows and columns.
			let whole = wholeRows && wholeColumns
			if !whole, !layout.rowCategories.isEmpty {
				factors.append(StyleTarget.Factor(categories: layout.rowCategories, tuples: Set(rows.map { layout.rows[$0] })))
			}
			if !whole, !layout.columnCategories.isEmpty {
				factors.append(StyleTarget.Factor(categories: layout.columnCategories, tuples: Set(columns.map { layout.columns[$0] })))
			}
			for (category, item) in zip(layout.pageCategories, layout.pageItems(of: active)) {
				factors.append(StyleTarget.Factor(categories: [category], tuples: [[item]]))
			}
			return StyleScope(cells: StyleTarget(factors: factors), isWhole: whole)

		case .items(let chosen):
			guard let area = view.arrangement.area(of: chosen.category)?.area else {
				return StyleScope()
			}
			var factors = [StyleTarget.Factor(categories: [chosen.category], tuples: Set(chosen.items.map { [$0] }))]
			for refinement in chosen.refinements where !refinement.items.isEmpty {
				factors.append(StyleTarget.Factor(categories: [refinement.category], tuples: Set(refinement.items.map { [$0] })))
			}
			let names = chosen.items.map { NameKey(item: $0, area: area) } + chosen.groups.map { NameKey(group: $0, area: area) }
			let level = LevelKey(category: chosen.category, area: area)
			switch chosen.scope {
			case .namesAndCells:
				return StyleScope(cells: StyleTarget(factors: factors), names: names, level: level)
			case .namesOnly:
				return StyleScope(names: names, level: level)
			case .cellsOnly:
				return StyleScope(cells: StyleTarget(factors: factors), level: level)
			}

		case .category:
			return StyleScope()
		}
	}

	/// The style the inspector shows for a selection: that of its active
	/// cell, or of the active name when only names are selected.
	public func shownStyle(of selection: Selection, in view: SheetView) -> Style? {
		let resolver = StyleResolver(set: styleSet(for: view), worksheet: self)
		switch selection {
		case .cells(let active, _):
			return resolver.style(for: active)
		case .items(let chosen):
			guard let area = view.arrangement.area(of: chosen.category)?.area else {
				return nil
			}
			let name = chosen.activeGroup.map { NameKey(group: $0, area: area) } ?? NameKey(item: chosen.active, area: area)
			if chosen.scope == .namesOnly {
				return resolver.nameStyle(name)
			}
			let layout = ViewLayout(worksheet: self, view: view)
			guard let occurrence = layout.firstOccurrence(of: chosen.active, in: chosen.category),
				let (axis, _) = layout.level(of: chosen.category)
			else {
				return resolver.nameStyle(name)
			}
			let key = axis == .rows ? layout.cellKey(row: occurrence, column: 0) : layout.cellKey(row: 0, column: occurrence)
			var style = resolver.style(for: key)
			style.line = resolver.nameStyle(name).line
			return style
		case .category:
			return nil
		}
	}

	/// Sets style fields on a selection; the number format reaches cells
	/// only and the line belongs to `settingLine`.
	public func styling(_ selection: Selection, in view: SheetView, with change: Style) -> WorksheetEdit? {
		var change = change
		change.line = nil
		guard !change.isEmpty else {
			return nil
		}
		let scope = styleScope(of: selection, in: view)
		var set = styleSet(for: view)
		if let target = scope.cells {
			set.addRule(CellRule(target: target, style: change))
		}
		var nameChange = change
		nameChange.format = nil
		if !nameChange.isEmpty {
			for name in scope.names {
				set.names[name] = (set.names[name] ?? Style()).overridden(by: nameChange)
			}
		}
		return settingStyles(set, in: view)
	}

	/// Sets style fields on single cells, whatever the view shows around
	/// them (the format a typed entry gives its cell).
	public func styling(cells keys: [CellKey], in view: SheetView, with change: Style) -> WorksheetEdit? {
		guard !keys.isEmpty, !change.isEmpty else {
			return nil
		}
		var set = styleSet(for: view)
		set.addRule(CellRule(target: StyleTarget(factors: [StyleTarget.Factor(categories: categories.map(\.id), tuples: Set(keys.map(\.items)))]), style: change))
		return settingStyles(set, in: view)
	}

	/// Sets lines of a selection.
	public func settingLine(_ line: LineSpec, scope lineScope: LineScope, of selection: Selection, in view: SheetView) -> WorksheetEdit? {
		let scope = styleScope(of: selection, in: view)
		var set = styleSet(for: view)
		switch lineScope {
		case .selectedItem:
			if scope.names.isEmpty, let target = scope.cells {
				set.addRule(CellRule(target: target, style: Style(line: line)))
			}
			for name in scope.names {
				var style = set.names[name] ?? Style()
				style.line = line
				set.names[name] = style
			}
		case .levelGrid, .levelDivider:
			guard let level = scope.level else {
				return nil
			}
			var lines = set.levelLines[level] ?? LevelLines()
			if lineScope == .levelGrid {
				lines.grid = line
			} else {
				lines.divider = line
			}
			set.levelLines[level] = lines
		case .allGrid:
			set.lines.grid = line
		case .allDividers:
			set.lines.divider = line
		case .topBottom:
			set.lines.topBottom = line
		case .leftRight:
			set.lines.leftRight = line
		}
		return settingStyles(set, in: view)
	}

	/// Gives the selected cells the default styles and drops the styles of
	/// selected names; lines and sizes stay.
	public func clearingStyles(of selection: Selection, in view: SheetView) -> WorksheetEdit? {
		let scope = styleScope(of: selection, in: view)
		var set = styleSet(for: view)
		if scope.isWhole {
			set.cellRules = []
		} else if let target = scope.cells {
			set.addRule(CellRule(target: target, style: Style.defaults(font: set.font)))
		}
		for name in scope.names {
			if let line = set.names[name]?.line {
				set.names[name] = Style(line: line)
			} else {
				set.names[name] = nil
			}
		}
		return settingStyles(set, in: view)
	}

	/// Sizes items of the innermost category of an axis: widths of columns
	/// or heights of rows.
	public func resizing(_ items: [ItemID], axis: ViewLayout.Axis, to size: Double, in view: SheetView) -> WorksheetEdit? {
		var set = styleSet(for: view)
		let size = max(size, StyleSet.minimumSize)
		for item in items {
			switch axis {
			case .columns:
				set.columnWidths[item] = size
			case .rows:
				set.rowHeights[item] = size
			}
		}
		return settingStyles(set, in: view)
	}

	/// Sizes the band of names of a category.
	public func resizingBand(of category: CategoryID, area: Arrangement.Area, to size: Double, in view: SheetView) -> WorksheetEdit? {
		var set = styleSet(for: view)
		set.nameAreas[LevelKey(category: category, area: area)] = max(size, StyleSet.minimumSize)
		return settingStyles(set, in: view)
	}

	/// Gives a new item the styles of the item it was added next to: its
	/// names, sizes and places in cell rules, in every style set.
	public func replicatingStyles(of source: ItemID, to new: [ItemID], in category: CategoryID) -> WorksheetEdit? {
		var edits: [WorksheetEdit] = []
		func replicated(_ set: StyleSet) -> StyleSet {
			var set = set
			for index in set.cellRules.indices {
				for factorIndex in set.cellRules[index].target.factors.indices {
					let factor = set.cellRules[index].target.factors[factorIndex]
					guard let position = factor.categories.firstIndex(of: category) else {
						continue
					}
					var tuples = factor.tuples
					for tuple in factor.tuples where tuple[position] == source {
						for item in new {
							var copy = tuple
							copy[position] = item
							tuples.insert(copy)
						}
					}
					set.cellRules[index].target.factors[factorIndex].tuples = tuples
				}
			}
			for area in Arrangement.Area.allCases {
				if let style = set.names[NameKey(item: source, area: area)] {
					for item in new {
						set.names[NameKey(item: item, area: area)] = style
					}
				}
			}
			for item in new {
				set.columnWidths[item] = set.columnWidths[source]
				set.rowHeights[item] = set.rowHeights[source]
			}
			return set
		}
		let shared = replicated(styles)
		if shared != styles {
			edits.append(.setStyles(nil, shared))
		}
		for view in views {
			if let own = view.styles {
				let changed = replicated(own)
				if changed != own {
					edits.append(.setStyles(view.id, changed))
				}
			}
		}
		return edits.isEmpty ? nil : .sequence(edits)
	}
}

extension StyleSet {
	/// The set with identifiers replaced, for a copy of a worksheet.
	func remapped(items: [ItemID: ItemID], groups: [GroupID: GroupID], categories: [CategoryID: CategoryID]) -> StyleSet {
		var copy = self
		copy.cellRules = cellRules.compactMap { rule in
			var factors: [StyleTarget.Factor] = []
			for factor in rule.target.factors {
				let mapped = factor.categories.compactMap { categories[$0] }
				guard mapped.count == factor.categories.count else {
					continue
				}
				let tuples = Set(factor.tuples.compactMap { tuple -> [ItemID]? in
					let items = tuple.compactMap { items[$0] }
					return items.count == tuple.count ? items : nil
				})
				guard !tuples.isEmpty else {
					return nil
				}
				factors.append(StyleTarget.Factor(categories: mapped, tuples: tuples))
			}
			return CellRule(target: StyleTarget(factors: factors), style: rule.style)
		}
		copy.names = Dictionary(uniqueKeysWithValues: names.compactMap { key, style in
			if let item = items[ItemID(uuid: key.part)] {
				return (NameKey(item: item, area: key.area), style)
			}
			if let group = groups[GroupID(uuid: key.part)] {
				return (NameKey(group: group, area: key.area), style)
			}
			return nil
		})
		copy.levelLines = Dictionary(uniqueKeysWithValues: levelLines.compactMap { key, lines in
			categories[key.category].map { (LevelKey(category: $0, area: key.area), lines) }
		})
		copy.columnWidths = Dictionary(uniqueKeysWithValues: columnWidths.compactMap { item, size in items[item].map { ($0, size) } })
		copy.rowHeights = Dictionary(uniqueKeysWithValues: rowHeights.compactMap { item, size in items[item].map { ($0, size) } })
		copy.nameAreas = Dictionary(uniqueKeysWithValues: nameAreas.compactMap { key, size in
			categories[key.category].map { (LevelKey(category: $0, area: key.area), size) }
		})
		return copy
	}

	/// The set without entries of parts that no longer exist, as it is
	/// saved.
	func pruned(in worksheet: Worksheet) -> StyleSet {
		var itemIDs: [ItemID: ItemID] = [:]
		var groupIDs: [GroupID: GroupID] = [:]
		var categoryIDs: [CategoryID: CategoryID] = [:]
		for category in worksheet.categories {
			categoryIDs[category.id] = category.id
			for item in category.items {
				itemIDs[item.id] = item.id
			}
			for group in category.groups {
				groupIDs[group.id] = group.id
			}
		}
		return remapped(items: itemIDs, groups: groupIDs, categories: categoryIDs)
	}
}
