// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation

/// Why an operation on views, worksheets or hidden items was refused.
public enum ViewOperationError: Error, Equatable, Sendable {
	/// A worksheet has at most `ViewLimits.views` views.
	case viewLimit
	/// A model keeps at least one worksheet.
	case lastWorksheet
	/// Every item of a category, or every row or column, would be hidden.
	case hidesEverything
	/// Nothing selected can be hidden.
	case nothingToHide
	/// The name is used by another worksheet of the model.
	case worksheetNameInUse(String)
	/// The name is used by another view of the worksheet.
	case viewNameInUse(String)
	/// The name is used by a presentation.
	case partNameInUse(String)
	case name(NameError)
}

public enum ViewLimits {
	public static let views = 16
	/// Characters of a note.
	public static let noteLength = 30_000
}

extension Worksheet {
	// MARK: Views

	/// The smallest free default view name.
	func nextViewName() -> String {
		var number = 1
		while views.contains(where: { Names.same($0.name, Names.defaultViewName(number: number)) }) {
			number += 1
		}
		return Names.defaultViewName(number: number)
	}

	public var canAddView: Bool {
		views.count < ViewLimits.views
	}

	/// `Create > View`: a copy of `view` (its arrangement, pages, hidden
	/// items, collapsed groups, settings, own styles, selection, page setup
	/// and page breaks) after the others,
	/// named with the smallest free number.
	public func addView(copying view: SheetView) throws(ViewOperationError) -> (edit: WorksheetEdit, view: ViewID) {
		guard canAddView else {
			throw .viewLimit
		}
		let copy = SheetView(
			name: nextViewName(), rows: view.rows, columns: view.columns, pages: view.pages, pageItems: view.pageItems,
			selection: view.selection, collapsed: view.collapsed, hidden: view.hidden, settings: view.settings, styles: view.styles,
			pageSetup: view.pageSetup, manualBreaks: view.manualBreaks
		)
		return (.insertView(copy, index: views.count), copy.id)
	}

	/// Renames a view; names are unique within the worksheet. `nil` when the
	/// name does not change.
	public func renameView(_ id: ViewID, to raw: String) throws(ViewOperationError) -> WorksheetEdit? {
		let name: String
		do {
			name = try Names.normalized(raw)
		} catch {
			throw .name(error)
		}
		guard let view = view(id), view.name != name else {
			return nil
		}
		if views.contains(where: { $0.id != id && Names.same($0.name, name) }) {
			throw .viewNameInUse(name)
		}
		return .renameView(id, name)
	}

	/// Sets the note of a view, cut to the longest note allowed. `nil` when
	/// it does not change.
	public func settingNote(_ note: String, of id: ViewID) -> WorksheetEdit? {
		let note = String(note.prefix(ViewLimits.noteLength))
		guard let view = view(id), view.note != note else {
			return nil
		}
		return .setNote(id, note)
	}

	// MARK: Hiding

	/// Items `selection` hides in `view`: the selected items (all leaves of
	/// selected groups) where they occur with the refining items of their
	/// area; for cells, the rows they cover. Page items are hidden from the
	/// pages offered.
	public func itemsToHide(_ selection: Selection, in view: SheetView) -> [HiddenItem] {
		let layout = ViewLayout(worksheet: self, view: view)
		switch selection {
		case .items(let items):
			guard let area = view.arrangement.area(of: items.category)?.area else {
				return []
			}
			let shown = items.items.filter { layout.isShown($0, in: items.category) }
			guard area != .pages else {
				return shown.map { HiddenItem(category: items.category, item: $0) }
			}
			// Refinements from other areas cannot narrow whole rows or
			// columns and are left out.
			let refinements = items.refinements.filter { view.arrangement.area(of: $0.category)?.area == area }
			let contexts = refinements.reduce([[ItemRef]]([[]])) { partial, refinement in
				partial.flatMap { prefix in refinement.items.map { prefix + [ItemRef(category: refinement.category, item: $0)] } }
			}
			return shown.flatMap { item in
				contexts.map { HiddenItem(category: items.category, item: item, within: $0) }
			}
		case .cells(let active, let corner):
			guard let category = view.rows.last,
				let first = layout.gridPosition(of: active)?.row, let last = layout.gridPosition(of: corner)?.row
			else {
				return []
			}
			return (min(first, last)...max(first, last)).map { row in
				let entry = layout.rows[row]
				let outer = zip(view.rows.dropLast(), entry.dropLast()).map { ItemRef(category: $0, item: $1) }
				return HiddenItem(category: category, item: entry.last!, within: outer)
			}
		case .category:
			return []
		}
	}

	/// `Hide Items`: the edit hiding what `selection` covers in `view`.
	public func hiding(_ selection: Selection, in view: SheetView) throws(ViewOperationError) -> WorksheetEdit {
		let added = itemsToHide(selection, in: view).filter { !view.hidden.contains($0) }
		guard !added.isEmpty else {
			throw .nothingToHide
		}
		var changed = view
		changed.hidden += added
		if !showsSomething(changed) {
			throw .hidesEverything
		}
		return .setHidden(view.id, changed.hidden)
	}

	/// Hidden entries brought back by showing the items of `marker`: those
	/// whose item or narrowing items fall on the marker's place, with the
	/// outer items it stands under.
	private func revealed(by marker: ViewLayout.ItemMarker, axis: ViewLayout.Axis, in view: SheetView) -> Set<HiddenItem> {
		let area: [CategoryID] = axis == .rows ? view.rows : view.columns
		let items = Set(marker.items)
		var result: Set<HiddenItem> = []
		for hidden in view.hidden {
			let refs = [ItemRef(category: hidden.category, item: hidden.item)] + hidden.within
			guard refs.allSatisfy({ area.contains($0.category) }) else {
				continue
			}
			// Each part of the entry at the marker's level or outside it
			// must lie where the marker stands; inner parts may be anything.
			let matches = refs.allSatisfy { ref in
				let level = area.firstIndex(of: ref.category)!
				if level < marker.level {
					return marker.outer[level] == ref.item
				}
				if level == marker.level {
					return items.contains(ref.item)
				}
				return true
			}
			let touchesLevel = refs.contains { area.firstIndex(of: $0.category) == marker.level }
			if matches, touchesLevel {
				result.insert(hidden)
			}
		}
		return result
	}

	/// Shows the items of the markers: a double click on one, or `Show
	/// Items` on those within the selection. `nil` when nothing changes.
	public func showing(_ markers: [(marker: ViewLayout.ItemMarker, axis: ViewLayout.Axis)], in view: SheetView) -> WorksheetEdit? {
		var revealed: Set<HiddenItem> = []
		for (marker, axis) in markers {
			revealed.formUnion(self.revealed(by: marker, axis: axis, in: view))
		}
		let kept = view.hidden.filter { !revealed.contains($0) }
		return kept.count == view.hidden.count ? nil : .setHidden(view.id, kept)
	}

	/// Markers whose hidden items lie in the range of `selection`: between
	/// the selected names or rows and columns, or at their edges.
	public func markers(in selection: Selection, view: SheetView) -> [(marker: ViewLayout.ItemMarker, axis: ViewLayout.Axis)] {
		let layout = ViewLayout(worksheet: self, view: view)
		switch selection {
		case .cells(let active, let corner):
			guard let a = layout.gridPosition(of: active), let b = layout.gridPosition(of: corner) else {
				return []
			}
			let rows = min(a.row, b.row)...(max(a.row, b.row) + 1)
			let columns = min(a.column, b.column)...(max(a.column, b.column) + 1)
			return layout.markers(.rows, boundaries: rows).map { ($0, .rows) } + layout.markers(.columns, boundaries: columns).map { ($0, .columns) }
		case .items(let items):
			guard let (axis, level) = layout.level(of: items.category) else {
				return []
			}
			let selected = Set(items.items)
			var boundaries: Set<Int> = []
			var start: Int?
			// Runs of selected names, each widened by its two edges.
			for (index, entry) in (layout.entries(axis) + [[]]).enumerated() {
				let isSelected = entry.count > level && selected.contains(entry[level])
				if isSelected, start == nil {
					start = index
				} else if !isSelected, let first = start {
					boundaries.formUnion(first...index)
					start = nil
				}
			}
			return layout.markers(axis).filter { $0.level == level && boundaries.contains($0.position) }.map { ($0, axis) }
		case .category:
			return []
		}
	}

	/// `Show All`. `nil` when nothing is hidden.
	public func showingAll(in view: SheetView) -> WorksheetEdit? {
		view.hidden.isEmpty ? nil : .setHidden(view.id, [])
	}

	// MARK: Copies

	/// A copy with new identifiers for all its parts, so it can stand next
	/// to the original in a model; formulas name parts, so their text stays.
	public func copyWithNewIdentifiers(name: String, views keptViews: [ViewID]? = nil) -> Worksheet {
		var items: [ItemID: ItemID] = [:]
		var groups: [GroupID: GroupID] = [:]
		var categoryIDs: [CategoryID: CategoryID] = [:]
		let newCategories = categories.map { category in
			let id = CategoryID()
			categoryIDs[category.id] = id
			for item in category.items {
				items[item.id] = ItemID()
			}
			for group in category.groups {
				groups[group.id] = GroupID()
			}
			return category
		}.map { category in
			ItemCategory(
				id: categoryIDs[category.id]!, name: category.name, letter: category.letter, nextNumber: category.nextNumber,
				items: category.items.map { Item(id: items[$0.id]!, name: $0.name, group: $0.group.map { groups[$0]! }) },
				groups: category.groups.map { ItemGroup(id: groups[$0.id]!, name: $0.name, parent: $0.parent.map { groups[$0]! }, summary: $0.summary.map { items[$0]! }) }
			)
		}
		func key(_ key: CellKey) -> CellKey {
			CellKey(key.items.map { items[$0] ?? $0 })
		}
		func ref(_ ref: ItemRef) -> ItemRef? {
			guard let category = categoryIDs[ref.category], let item = items[ref.item] else {
				return nil
			}
			return ItemRef(category: category, item: item)
		}
		func selection(_ selection: Selection?) -> Selection? {
			switch selection {
			case .cells(let active, let corner):
				return .cells(active: key(active), corner: key(corner))
			case .items(var chosen):
				guard let category = categoryIDs[chosen.category], let active = items[chosen.active] else {
					return nil
				}
				chosen.category = category
				chosen.active = active
				chosen.items = chosen.items.compactMap { items[$0] }
				chosen.groups = chosen.groups.compactMap { groups[$0] }
				chosen.activeGroup = chosen.activeGroup.flatMap { groups[$0] }
				chosen.refinements = chosen.refinements.compactMap { refinement in
					categoryIDs[refinement.category].map { ItemSelection.Refinement(category: $0, items: refinement.items.compactMap { items[$0] }) }
				}
				return .items(chosen)
			case .category(let id):
				return categoryIDs[id].map { .category($0) }
			case nil:
				return nil
			}
		}
		let newViews = views.filter { keptViews?.contains($0.id) ?? true }.map { view in
			SheetView(
				name: view.name,
				rows: view.rows.map { categoryIDs[$0]! }, columns: view.columns.map { categoryIDs[$0]! }, pages: view.pages.map { categoryIDs[$0]! },
				pageItems: Dictionary(uniqueKeysWithValues: view.pageItems.compactMap { category, item in
					guard let category = categoryIDs[category], let item = items[item] else {
						return nil
					}
					return (category, item)
				}),
				selection: selection(view.selection),
				collapsed: Set(view.collapsed.compactMap { groups[$0] }),
				hidden: view.hidden.compactMap { hidden in
					guard let own = ref(ItemRef(category: hidden.category, item: hidden.item)) else {
						return nil
					}
					let within = hidden.within.compactMap(ref)
					return within.count == hidden.within.count ? HiddenItem(category: own.category, item: own.item, within: within) : nil
				},
				settings: view.settings,
				note: view.note,
				styles: view.styles?.remapped(items: items, groups: groups, categories: categoryIDs),
				pageSetup: view.pageSetup,
				manualBreaks: view.manualBreaks.compactMap { entry in
					let mapped = entry.items.compactMap(ref)
					return mapped.count == entry.items.count ? ManualBreak(area: entry.area, items: mapped) : nil
				}
			)
		}
		return Worksheet(
			name: name,
			categories: newCategories,
			formulas: formulas.map { Formula(text: $0.text, isUnchecked: $0.isUnchecked) },
			cells: CellStore(Dictionary(uniqueKeysWithValues: cells.values.map { (key($0.key), $0.value) })),
			views: newViews,
			styles: styles.remapped(items: items, groups: groups, categories: categoryIDs)
		)
	}

	/// The worksheet without hidden entries and pages of parts that no
	/// longer exist, as it is saved.
	func pruned() -> Worksheet {
		var copy = self
		var known: [CategoryID: Set<ItemID>] = [:]
		for category in categories {
			known[category.id] = Set(category.items.map(\.id))
		}
		func exists(_ ref: ItemRef) -> Bool {
			known[ref.category]?.contains(ref.item) == true
		}
		for index in copy.views.indices {
			copy.views[index].hidden = copy.views[index].hidden.filter { hidden in
				exists(ItemRef(category: hidden.category, item: hidden.item)) && hidden.within.allSatisfy(exists)
			}
			copy.views[index].styles = copy.views[index].styles?.pruned(in: self)
			copy.views[index].manualBreaks = copy.views[index].manualBreaks.filter { $0.items.allSatisfy(exists) }
		}
		copy.styles = styles.pruned(in: self)
		return copy
	}
}

extension Model {
	/// The smallest free default worksheet name.
	func nextWorksheetName() -> String {
		var number = 1
		while partNameTaken(Names.defaultWorksheetName(number: number)) {
			number += 1
		}
		return Names.defaultWorksheetName(number: number)
	}

	/// Deletes a view; deleting the only view of a worksheet deletes the
	/// worksheet, and the last worksheet of the model stays.
	public func deleteView(_ view: ViewID, of worksheet: WorksheetID) throws(ViewOperationError) -> ModelEdit {
		let sheet = self.worksheet(worksheet)!
		if sheet.views.count > 1 {
			return .worksheet(worksheet, .removeView(view))
		}
		guard worksheets.count > 1 else {
			throw .lastWorksheet
		}
		return .removeWorksheet(worksheet)
	}

	/// Deletes a worksheet with all its views; the last one stays.
	public func deleteWorksheet(_ worksheet: WorksheetID) throws(ViewOperationError) -> ModelEdit {
		guard worksheets.count > 1 else {
			throw .lastWorksheet
		}
		return .removeWorksheet(worksheet)
	}

	/// The name of a copy of a worksheet: `<name> Copy`, then `<name> Copy 2`…
	func copyName(of name: String) -> String {
		var candidate = Names.copyName(of: name, number: 1)
		var number = 2
		while partNameTaken(candidate) {
			candidate = Names.copyName(of: name, number: number)
			number += 1
		}
		return candidate
	}

	/// `Duplicate Worksheet`: a copy with all views after the original,
	/// sharing nothing with it.
	public func duplicateWorksheet(_ id: WorksheetID) -> (edit: ModelEdit, worksheet: WorksheetID) {
		let index = worksheetIndex(id)!
		let copy = worksheets[index].copyWithNewIdentifiers(name: copyName(of: worksheets[index].name))
		return (.insertWorksheet(copy, index: index + 1), copy.id)
	}

	/// A worksheet carrying one view with the structure, data and formulas
	/// of its worksheet, for `Copy` in the Browser.
	public func copyOfView(_ view: ViewID, of worksheet: WorksheetID) -> Worksheet? {
		guard let sheet = self.worksheet(worksheet), sheet.view(view) != nil else {
			return nil
		}
		return sheet.copyWithNewIdentifiers(name: sheet.name, views: [view])
	}

	/// `Paste` of a copied view: a new worksheet after the others, with the
	/// next default worksheet name and its view named `View1`. Formulas
	/// naming worksheets this model does not have show errors.
	public func pasteWorksheet(_ copied: Worksheet) -> (edit: ModelEdit, worksheet: WorksheetID) {
		var copy = copied.copyWithNewIdentifiers(name: nextWorksheetName())
		for index in copy.views.indices {
			copy.views[index].name = Names.defaultViewName(number: index + 1)
		}
		return (.insertWorksheet(copy, index: worksheets.count), copy.id)
	}

	/// Renames a worksheet; names are unique in the model. `nil` when the
	/// name does not change.
	public func renamingWorksheet(_ id: WorksheetID, to raw: String) throws(ViewOperationError) -> ModelEdit? {
		do {
			return try renameWorksheet(id, to: raw)
		} catch .inUse(let name) {
			if presentations.contains(where: { Names.same($0.name, name) }) {
				throw .partNameInUse(name)
			}
			throw .worksheetNameInUse(name)
		} catch {
			throw .name(error)
		}
	}
}

/// The copied view on the pasteboard: a worksheet with that view, as in a
/// model file.
public enum WorksheetPasteboard {
	public static let typeIdentifier = "org.bartosiak.Myriorama.worksheet"

	private struct Payload: Codable {
		var formatVersion: Int
		var worksheet: Worksheet
	}

	public static func encode(_ worksheet: Worksheet) throws -> Data {
		try JSONEncoder().encode(Payload(formatVersion: FileFormat.currentVersion, worksheet: worksheet.pruned()))
	}

	/// `nil` for data from a newer version or damaged data.
	public static func decode(_ data: Data) -> Worksheet? {
		guard let payload = try? JSONDecoder().decode(Payload.self, from: data), payload.formatVersion <= FileFormat.currentVersion,
			FileFormat.isConsistent(Model(worksheets: [payload.worksheet]))
		else {
			return nil
		}
		return payload.worksheet
	}
}
