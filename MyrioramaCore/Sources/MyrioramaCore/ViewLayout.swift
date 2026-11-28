// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation

/// Rows and columns of a view's grid. Each row (column) is one combination
/// of shown items of the row (column) categories, outermost category first;
/// the members of a collapsed group are not shown, except its summary, and
/// neither are hidden items. An area without categories has a single row
/// (column) without a header.
///
/// Names stand in bands across the area: per category one band for each
/// level of its groups, outermost first, then one for its items. An item
/// in fewer groups than the deepest reaches into the bands of the missing
/// levels. A name covers a run of neighbouring entries; as items can be
/// hidden in some occurrences only, runs of one level need not be equal.
public struct ViewLayout: Sendable {
	public enum Axis: Sendable {
		case rows
		case columns
	}

	/// One name in the headers: the entries it covers and its bands.
	public struct HeaderName: Hashable, Sendable {
		/// Level of the category among those of the area.
		public var level: Int
		public var member: Member
		/// First entry covered and how many.
		public var start: Int
		public var count: Int
		public var bands: ClosedRange<Int>
	}

	/// Where items of one level are hidden between shown ones.
	public struct ItemMarker: Hashable, Sendable {
		public var level: Int
		/// Entry before which the hidden items stand; the end of the
		/// enclosing name when they come after the last shown item.
		public var position: Int
		/// The hidden items, in structural order.
		public var items: [ItemID]
		/// Items of the outer levels where the marker stands.
		public var outer: [ItemID]
	}

	/// One line of the row names in the outline layout: a name on a line of
	/// its own above the names inside it, or a row of cells.
	public enum OutlineLine: Hashable, Sendable {
		case heading(HeaderName)
		case row(Int)
	}

	/// A run of entries showing one name.
	private struct Run: Sendable {
		var start: Int
		var count: Int
		var end: Int {
			start + count
		}
	}

	private struct ItemRun: Sendable {
		var run: Run
		var item: ItemID
	}

	private struct GroupRun: Sendable {
		var run: Run
		var group: GroupID
	}

	/// Shown items of a header category, their groups and bands.
	private struct Level: Sendable {
		/// Items not inside a collapsed group, in structural order.
		var unfolded: [ItemID]
		var chains: [ItemID: [GroupID]]
		/// First band of the category and its number of group bands.
		var base: Int
		var depth: Int
		var itemRuns: [ItemRun] = []
		/// Runs of the groups at each depth.
		var groupRuns: [[GroupRun]] = []
		var firstItemRun: [ItemID: Int] = [:]
		var firstGroupRun: [GroupID: Int] = [:]
		var groupDepths: [GroupID: Int] = [:]
	}

	private struct AxisLayout: Sendable {
		var categories: [CategoryID]
		var entries: [[ItemID]]
		var levels: [Level]
		var index: [[ItemID]: Int]
		var markers: [ItemMarker]
	}

	public let rowCategories: [CategoryID]
	public let columnCategories: [CategoryID]
	public let pageCategories: [CategoryID]
	public let rows: [[ItemID]]
	public let columns: [[ItemID]]
	/// Shown item of each page category, in page area order.
	public let pages: [ItemID]
	/// Items offered for each page category, in page area order: all but
	/// the hidden ones.
	public let pageChoices: [[ItemID]]
	/// Collapsed groups that have a summary to show.
	public let collapsed: Set<GroupID>

	private let slotCount: Int
	private let rowSlots: [Int]
	private let columnSlots: [Int]
	private let pageSlots: [Int]
	private let rowAxis: AxisLayout
	private let columnAxis: AxisLayout

	public init(worksheet: Worksheet, view: SheetView) {
		var collapsed: Set<GroupID> = []
		let arrangement = view.arrangement
		/// Hidden entries that apply in `area`: their item and the items
		/// narrowing them all belong to it.
		func hiddenEntries(in area: Arrangement.Area) -> [HiddenItem] {
			let categories = Set(arrangement[area])
			return view.hidden.filter { hidden in
				categories.contains(hidden.category) && hidden.within.allSatisfy { categories.contains($0.category) }
			}
		}
		func axis(_ area: Arrangement.Area) -> AxisLayout {
			let ids = arrangement[area]
			let hidden = hiddenEntries(in: area)
			let everywhere = Set(hidden.filter(\.within.isEmpty).map { ItemRef(category: $0.category, item: $0.item) })
			var base = 0
			var levels: [Level] = []
			var candidates: [[ItemID]] = []
			for id in ids {
				let category = worksheet.category(id)!
				let chains = category.groupChains()
				let folded = Set(category.groups.filter { view.collapsed.contains($0.id) && $0.summary != nil }.map(\.id))
				collapsed.formUnion(folded)
				// Inside a collapsed group only its own summary shows.
				let unfolded = category.items.map(\.id).filter { item in
					(chains[item] ?? []).allSatisfy { group in !folded.contains(group) || category.group(group)?.summary == item }
				}
				let shown = unfolded.filter { !everywhere.contains(ItemRef(category: id, item: $0)) }
				candidates.append(shown)
				let depth = shown.map { chains[$0]?.count ?? 0 }.max() ?? 0
				levels.append(Level(unfolded: unfolded, chains: chains, base: base, depth: depth))
				base += depth + 1
			}
			// Items hidden in some occurrences only remove combinations.
			let levelOf = Dictionary(uniqueKeysWithValues: ids.enumerated().map { ($1, $0) })
			let partial = hidden.filter { !$0.within.isEmpty }.map { hidden in
				([(levelOf[hidden.category]!, hidden.item)] + hidden.within.map { (levelOf[$0.category]!, $0.item) })
			}
			var entries: [[ItemID]] = [[]]
			for (level, items) in candidates.enumerated() {
				// Entries narrowing an occurrence are checked once all their
				// levels are known.
				let checks = partial.filter { conditions in conditions.map(\.0).max() == level }
				entries = entries.flatMap { prefix in
					items.compactMap { item -> [ItemID]? in
						let entry = prefix + [item]
						if checks.contains(where: { conditions in conditions.allSatisfy { entry[$0.0] == $0.1 } }) {
							return nil
						}
						return entry
					}
				}
			}
			if ids.isEmpty {
				entries = [[]]
			}
			Self.buildRuns(&levels, entries: entries)
			let markers = Self.markers(levels, entries: entries)
			return AxisLayout(
				categories: ids, entries: entries, levels: levels,
				index: Dictionary(uniqueKeysWithValues: entries.enumerated().map { ($1, $0) }), markers: markers
			)
		}
		rowCategories = view.rows
		columnCategories = view.columns
		pageCategories = view.pages
		rowAxis = axis(.rows)
		columnAxis = axis(.columns)
		self.collapsed = collapsed
		rows = rowAxis.entries
		columns = columnAxis.entries
		let hiddenPages = Set(hiddenEntries(in: .pages).filter(\.within.isEmpty).map(\.item))
		let choices = view.pages.map { id in
			let items = worksheet.category(id)!.items.map(\.id)
			let shown = items.filter { !hiddenPages.contains($0) }
			return shown.isEmpty ? items : shown
		}
		pageChoices = choices
		pages = zip(view.pages, choices).map { id, choices in
			if let chosen = view.pageItems[id], choices.contains(chosen) {
				return chosen
			}
			return choices[0]
		}
		slotCount = worksheet.categories.count
		rowSlots = view.rows.map { worksheet.slot(of: $0)! }
		columnSlots = view.columns.map { worksheet.slot(of: $0)! }
		pageSlots = view.pages.map { worksheet.slot(of: $0)! }
	}

	/// Runs of item and group names of every level over `entries`.
	private static func buildRuns(_ levels: inout [Level], entries: [[ItemID]]) {
		for level in levels.indices {
			levels[level].groupRuns = Array(repeating: [], count: levels[level].depth)
		}
		for (index, entry) in entries.enumerated() {
			// The first level whose item differs from the entry before.
			var changed = 0
			if index > 0 {
				let previous = entries[index - 1]
				changed = entry.indices.first { entry[$0] != previous[$0] } ?? entry.count
			}
			for level in levels.indices {
				let item = entry[level]
				if level >= changed {
					levels[level].firstItemRun[item] = levels[level].firstItemRun[item] ?? levels[level].itemRuns.count
					levels[level].itemRuns.append(ItemRun(run: Run(start: index, count: 1), item: item))
				} else {
					levels[level].itemRuns[levels[level].itemRuns.count - 1].run.count += 1
				}
				let chain = levels[level].chains[item] ?? []
				for depth in chain.indices {
					let group = chain[depth]
					let runs = levels[level].groupRuns[depth]
					// A group goes on while the outer levels stay and the
					// item before belongs to it as well.
					if index > 0, changed >= level, let last = runs.last, last.group == group, last.run.end == index {
						levels[level].groupRuns[depth][runs.count - 1].run.count += 1
						continue
					}
					levels[level].firstGroupRun[group] = levels[level].firstGroupRun[group] ?? runs.count
					levels[level].groupDepths[group] = depth
					levels[level].groupRuns[depth].append(GroupRun(run: Run(start: index, count: 1), group: group))
				}
			}
		}
	}

	/// Markers of hidden items: within each name of the level outside (the
	/// whole area for the outermost level), between the shown items of a
	/// level wherever items not inside a collapsed group are missing.
	private static func markers(_ levels: [Level], entries: [[ItemID]]) -> [ItemMarker] {
		var result: [ItemMarker] = []
		for level in levels.indices {
			let parents: [Run] = level == 0
				? [Run(start: 0, count: entries.count)]
				: levels[level - 1].itemRuns.map(\.run)
			var runIndex = 0
			let runs = levels[level].itemRuns
			for parent in parents where parent.count > 0 {
				var shown: [ItemRun] = []
				while runIndex < runs.count, runs[runIndex].run.start < parent.end {
					if runs[runIndex].run.start >= parent.start {
						shown.append(runs[runIndex])
					}
					runIndex += 1
				}
				let outer = Array(entries[parent.start].prefix(level))
				var missing: [ItemID] = []
				var next = 0
				for item in levels[level].unfolded {
					if next < shown.count, shown[next].item == item {
						if !missing.isEmpty {
							result.append(ItemMarker(level: level, position: shown[next].run.start, items: missing, outer: outer))
							missing = []
						}
						next += 1
					} else {
						missing.append(item)
					}
				}
				if !missing.isEmpty {
					result.append(ItemMarker(level: level, position: parent.end, items: missing, outer: outer))
				}
			}
		}
		return result.sorted { ($0.position, $0.level) < ($1.position, $1.level) }
	}

	public func cellKey(row: Int, column: Int) -> CellKey {
		cellKey(row: row, column: column, pages: pages)
	}

	/// Key of a cell on the page given by `pages` (one item per page
	/// category).
	public func cellKey(row: Int, column: Int, pages: [ItemID]) -> CellKey {
		var items = [ItemID](repeating: ItemID(uuid: UUID(uuid: UUID_NULL)), count: slotCount)
		for (level, slot) in rowSlots.enumerated() {
			items[slot] = rows[row][level]
		}
		for (level, slot) in columnSlots.enumerated() {
			items[slot] = columns[column][level]
		}
		for (level, slot) in pageSlots.enumerated() {
			items[slot] = pages[level]
		}
		return CellKey(items)
	}

	/// Row and column of a cell, or `nil` when the cell is not on the
	/// current page or no longer exists.
	public func position(of key: CellKey) -> (row: Int, column: Int)? {
		guard let position = gridPosition(of: key), pageItems(of: key) == pages else {
			return nil
		}
		return position
	}

	/// Row and column of a cell on whatever page it lies.
	public func gridPosition(of key: CellKey) -> (row: Int, column: Int)? {
		guard key.items.count == slotCount,
			let row = rowAxis.index[rowSlots.map { key.items[$0] }],
			let column = columnAxis.index[columnSlots.map { key.items[$0] }]
		else {
			return nil
		}
		return (row, column)
	}

	/// Page items of a cell, in page area order.
	public func pageItems(of key: CellKey) -> [ItemID] {
		pageSlots.map { key.items[$0] }
	}

	// MARK: Headers

	private func axisLayout(_ axis: Axis) -> AxisLayout {
		axis == .rows ? rowAxis : columnAxis
	}

	private func levels(_ axis: Axis) -> [Level] {
		axisLayout(axis).levels
	}

	public func categories(_ axis: Axis) -> [CategoryID] {
		axis == .rows ? rowCategories : columnCategories
	}

	public func entries(_ axis: Axis) -> [[ItemID]] {
		axis == .rows ? rows : columns
	}

	/// The run of a sorted list containing `entry`.
	private static func runIndex<Element>(_ runs: [Element], containing entry: Int, run: (Element) -> Run) -> Int? {
		var low = 0
		var high = runs.count
		while low < high {
			let middle = (low + high) / 2
			if run(runs[middle]).end <= entry {
				low = middle + 1
			} else {
				high = middle
			}
		}
		guard low < runs.count, run(runs[low]).start <= entry else {
			return nil
		}
		return low
	}

	/// Entries covered by the name at `level` over `entry`.
	public func headerRange(_ axis: Axis, level: Int, entry: Int) -> Range<Int> {
		let runs = levels(axis)[level].itemRuns
		guard let index = Self.runIndex(runs, containing: entry, run: \.run) else {
			return entry..<(entry + 1)
		}
		return runs[index].run.start..<runs[index].run.end
	}

	/// First entry covered by the header at `level` that covers `entry`.
	public func headerStart(_ axis: Axis, level: Int, entry: Int) -> Int {
		headerRange(axis, level: level, entry: entry).lowerBound
	}

	/// Entries covered by the name of the level outside `level` over
	/// `entry`; the whole area for the outermost level.
	public func parentRange(_ axis: Axis, level: Int, entry: Int) -> Range<Int> {
		level == 0 ? 0..<entries(axis).count : headerRange(axis, level: level - 1, entry: entry)
	}

	/// Axis and level at which a category's names are shown, or `nil` for a
	/// page category.
	public func level(of category: CategoryID) -> (axis: Axis, level: Int)? {
		if let level = rowCategories.firstIndex(of: category) {
			return (.rows, level)
		}
		if let level = columnCategories.firstIndex(of: category) {
			return (.columns, level)
		}
		return nil
	}

	/// First entry whose header at the category's level shows `item`.
	public func firstOccurrence(of item: ItemID, in category: CategoryID) -> Int? {
		guard let (axis, level) = level(of: category) else {
			return nil
		}
		let info = levels(axis)[level]
		return info.firstItemRun[item].map { info.itemRuns[$0].run.start }
	}

	/// First entry covered by the first shown name of `group`.
	public func firstOccurrence(of group: GroupID, in category: CategoryID) -> Int? {
		guard let (axis, level) = level(of: category) else {
			return nil
		}
		let info = levels(axis)[level]
		guard let index = info.firstGroupRun[group], let depth = groupDepth(group, info) else {
			return nil
		}
		return info.groupRuns[depth][index].run.start
	}

	private func groupDepth(_ group: GroupID, _ info: Level) -> Int? {
		info.groupDepths[group]
	}

	// MARK: Bands

	/// Bands of names across the area; at least one.
	public func bandCount(_ axis: Axis) -> Int {
		max(levels(axis).last.map { $0.base + $0.depth + 1 } ?? 0, 1)
	}

	/// Bands of the category at `level`: its group bands and its item band.
	public func bands(_ axis: Axis, level: Int) -> ClosedRange<Int> {
		let level = levels(axis)[level]
		return level.base...(level.base + level.depth)
	}

	/// Whether `item` is shown in the grid: not inside a collapsed group
	/// and not hidden everywhere.
	public func isShown(_ item: ItemID, in category: CategoryID) -> Bool {
		guard let (axis, level) = level(of: category) else {
			return pageCategories.firstIndex(of: category).map { pageChoices[$0].contains(item) } ?? true
		}
		return levels(axis)[level].firstItemRun[item] != nil
	}

	private func itemName(_ axis: Axis, level: Int, run: ItemRun) -> HeaderName {
		let info = levels(axis)[level]
		let chain = info.chains[run.item]?.count ?? 0
		return HeaderName(level: level, member: .item(run.item), start: run.run.start, count: run.run.count, bands: (info.base + chain)...(info.base + info.depth))
	}

	private func groupName(_ axis: Axis, level: Int, depth: Int, run: GroupRun) -> HeaderName {
		let info = levels(axis)[level]
		return HeaderName(level: level, member: .group(run.group), start: run.run.start, count: run.run.count, bands: (info.base + depth)...(info.base + depth))
	}

	/// Runs of a sorted list touching `range`.
	private static func runs<Element>(_ runs: [Element], touching range: Range<Int>, run: (Element) -> Run) -> ArraySlice<Element> {
		var low = 0
		var high = runs.count
		while low < high {
			let middle = (low + high) / 2
			if run(runs[middle]).end <= range.lowerBound {
				low = middle + 1
			} else {
				high = middle
			}
		}
		var end = low
		while end < runs.count, run(runs[end]).start < range.upperBound {
			end += 1
		}
		return runs[low..<end]
	}

	/// Names touching the entries in `range`, outer levels first.
	public func headerNames(_ axis: Axis, entries range: Range<Int>) -> [HeaderName] {
		guard !range.isEmpty else {
			return []
		}
		var result: [HeaderName] = []
		for (level, info) in levels(axis).enumerated() {
			for run in Self.runs(info.itemRuns, touching: range, run: \.run) {
				result.append(itemName(axis, level: level, run: run))
			}
			for (depth, runs) in info.groupRuns.enumerated() {
				for run in Self.runs(runs, touching: range, run: \.run) {
					result.append(groupName(axis, level: level, depth: depth, run: run))
				}
			}
		}
		return result
	}

	/// The name in `band` over `entry`, if any.
	public func headerName(_ axis: Axis, band: Int, entry: Int) -> HeaderName? {
		guard entry >= 0, entry < entries(axis).count,
			let level = levels(axis).firstIndex(where: { $0.base <= band && band <= $0.base + $0.depth })
		else {
			return nil
		}
		let info = levels(axis)[level]
		guard let index = Self.runIndex(info.itemRuns, containing: entry, run: \.run) else {
			return nil
		}
		let run = info.itemRuns[index]
		let chain = info.chains[run.item] ?? []
		let depth = band - info.base
		if depth < chain.count {
			let runs = info.groupRuns[depth]
			return Self.runIndex(runs, containing: entry, run: \.run).map { groupName(axis, level: level, depth: depth, run: runs[$0]) }
		}
		return itemName(axis, level: level, run: run)
	}

	/// The name of the group at the category's level that covers `entry`.
	public func groupHeader(_ group: GroupID, in category: CategoryID, entry: Int) -> HeaderName? {
		guard let (axis, level) = level(of: category), let depth = groupDepth(group, levels(axis)[level]) else {
			return nil
		}
		return headerName(axis, band: levels(axis)[level].base + depth, entry: entry).flatMap { $0.member == .group(group) ? $0 : nil }
	}

	public var isRowAreaEmpty: Bool {
		rowCategories.isEmpty
	}

	public var isColumnAreaEmpty: Bool {
		columnCategories.isEmpty
	}

	// MARK: Hidden items

	/// Markers of hidden items, by position.
	public func markers(_ axis: Axis) -> [ItemMarker] {
		axisLayout(axis).markers
	}

	/// Markers standing at entry boundaries in `range` (both ends
	/// included).
	public func markers(_ axis: Axis, boundaries range: ClosedRange<Int>) -> [ItemMarker] {
		markers(axis).filter { range.contains($0.position) }
	}

	// MARK: Outline

	/// Lines of the row names in the outline layout: before each row, the
	/// names starting there that do not reach the innermost band, outer
	/// first.
	public func outlineLines() -> [OutlineLine] {
		guard !rowCategories.isEmpty else {
			return rows.indices.map { .row($0) }
		}
		let last = bandCount(.rows) - 1
		var starting: [Int: [HeaderName]] = [:]
		for name in headerNames(.rows, entries: 0..<rows.count) where !name.bands.contains(last) {
			starting[name.start, default: []].append(name)
		}
		var lines: [OutlineLine] = []
		for row in rows.indices {
			for name in (starting[row] ?? []).sorted(by: { $0.bands.lowerBound < $1.bands.lowerBound }) {
				lines.append(.heading(name))
			}
			lines.append(.row(row))
		}
		return lines
	}
}
