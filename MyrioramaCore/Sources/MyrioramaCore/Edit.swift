// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation

/// A reversible change of a worksheet. Applying an edit returns the edit
/// that undoes it, so undo stores only what changed instead of copies of
/// the whole worksheet.
public indirect enum WorksheetEdit: Equatable, Sendable {
	/// Sets cells; `nil` empties a cell.
	case setCells([CellKey: CellValue?])
	case renameItem(CategoryID, ItemID, String)
	/// Inserts an item at `index` together with its cells.
	case insertItem(CategoryID, Item, index: Int, cells: [CellKey: CellValue])
	case removeItem(CategoryID, ItemID)
	case setNextNumber(CategoryID, Int)
	case renameCategory(CategoryID, String)
	/// Inserts a category with one item at `slot` of the creation order and
	/// places it in the views; existing cells become cells of its item.
	case insertCategory(ItemCategory, slot: Int, arrangements: [ViewID: Arrangement], pageItems: [ViewID: ItemID])
	/// Removes a category that has one item; its cells become cells of the
	/// remaining categories.
	case removeCategory(CategoryID)
	case setArrangement(ViewID, Arrangement)
	/// Replaces the member tree of a category: the same items in the same
	/// order with new groups, so no cell changes.
	case setTree(CategoryID, items: [Item], groups: [ItemGroup])
	case renameGroup(CategoryID, GroupID, String)
	/// Sets the collapsed groups of a view.
	case setCollapsed(ViewID, Set<GroupID>)
	/// Sets the hidden items of a view.
	case setHidden(ViewID, [HiddenItem])
	/// Sets view settings; switching `applyStylesToAllViews` also gives
	/// the view its own styles (a copy of the worksheet's) or drops them.
	case setViewSettings(ViewID, ViewSettings)
	/// Sets the styles of a view (`nil` drops its own), or with no view
	/// those of the worksheet.
	case setStyles(ViewID?, StyleSet?)
	case setNote(ViewID, String)
	case setPageSetup(ViewID, PageSetup)
	case setManualBreaks(ViewID, [ManualBreak])
	case insertView(SheetView, index: Int)
	case removeView(ViewID)
	case renameView(ViewID, String)
	/// Replaces the formula list.
	case setFormulas([Formula])
	case sequence([WorksheetEdit])
}

/// A reversible change of a model: of one worksheet, or of the model's
/// list of worksheets and settings.
public indirect enum ModelEdit: Equatable, Sendable {
	case worksheet(WorksheetID, WorksheetEdit)
	case insertWorksheet(Worksheet, index: Int)
	case removeWorksheet(WorksheetID)
	case renameWorksheet(WorksheetID, String)
	case setSettings(ModelSettings)
	case setCustomFormats([String])
	case insertPresentation(Presentation, index: Int)
	case removePresentation(PresentationID)
	case renamePresentation(PresentationID, String)
	/// Replaces the objects of a presentation, bottom to top.
	case setObjects(PresentationID, [PresentationObject])
	case setPresentationSettings(PresentationID, PresentationSettings)
	case setPresentationNote(PresentationID, String)
	case sequence([ModelEdit])

	public init(worksheet: WorksheetID, edit: WorksheetEdit) {
		self = .worksheet(worksheet, edit)
	}

	/// Whether the edit can change rows, columns or names, as opposed to
	/// cell contents, formulas or settings only.
	public var changesStructure: Bool {
		switch self {
		case .worksheet(_, let edit):
			edit.changesStructure
		case .insertWorksheet, .removeWorksheet, .renameWorksheet:
			true
		case .setSettings, .setCustomFormats:
			false
		case .insertPresentation, .removePresentation, .renamePresentation, .setObjects, .setPresentationSettings, .setPresentationNote:
			false
		case .sequence(let edits):
			edits.contains { $0.changesStructure }
		}
	}

	/// Cells whose entered values the edit changes, per worksheet, when it
	/// changes nothing else; `nil` when the whole model has to be
	/// recalculated.
	public var changedCellsOnly: [WorksheetID: [CellKey]]? {
		switch self {
		case .worksheet(let id, let edit):
			edit.changedCellsOnly.map { $0.isEmpty ? [:] : [id: $0] }
		case .setSettings:
			nil
		case .setCustomFormats:
			[:]
		// Presentations show results without changing them.
		case .insertPresentation, .removePresentation, .renamePresentation, .setObjects, .setPresentationSettings, .setPresentationNote:
			[:]
		case .insertWorksheet, .removeWorksheet, .renameWorksheet:
			nil
		case .sequence(let edits):
			edits.reduce([WorksheetID: [CellKey]]?.some([:])) { result, edit in
				guard let result, let more = edit.changedCellsOnly else {
					return nil
				}
				return result.merging(more, uniquingKeysWith: +)
			}
		}
	}

	/// Whether the edit changes only settings that do not affect results.
	public var changesSettingsOnly: Bool {
		switch self {
		case .setSettings, .setCustomFormats:
			return true
		default:
			return false
		}
	}
}

extension WorksheetEdit {
	var changesStructure: Bool {
		switch self {
		case .setCells:
			false
		case .renameItem, .insertItem, .removeItem, .setNextNumber, .renameCategory, .insertCategory, .removeCategory, .setArrangement, .setTree, .renameGroup, .setCollapsed:
			true
		case .setHidden, .setViewSettings, .insertView, .removeView, .renameView:
			true
		case .setFormulas, .setNote, .setStyles, .setPageSetup, .setManualBreaks:
			false
		case .sequence(let edits):
			edits.contains { $0.changesStructure }
		}
	}

	var changedCellsOnly: [CellKey]? {
		switch self {
		case .setCells(let changes):
			Array(changes.keys)
		case .setArrangement, .setCollapsed, .setHidden, .setViewSettings, .setNote, .insertView, .removeView, .renameView, .setStyles, .setPageSetup, .setManualBreaks:
			[]
		case .sequence(let edits):
			edits.reduce([CellKey]?.some([])) { keys, edit in
				guard let keys, let more = edit.changedCellsOnly else {
					return nil
				}
				return keys + more
			}
		default:
			nil
		}
	}
}

extension Worksheet {
	/// Applies `edit` and returns its inverse. Edits are produced by the
	/// operations of this module, which check that they are valid.
	@discardableResult
	public mutating func apply(_ edit: WorksheetEdit) -> WorksheetEdit {
		switch edit {
		case .setCells(let changes):
			var previous: [CellKey: CellValue?] = [:]
			for (key, value) in changes {
				previous[key] = .some(cells[key])
				cells[key] = value
			}
			return .setCells(previous)

		case .renameItem(let categoryID, let itemID, let name):
			let slot = slot(of: categoryID)!
			let index = categories[slot].index(of: itemID)!
			let previous = categories[slot].items[index].name
			renameReferences(to: .item(categoryID, itemID), as: name)
			categories[slot].items[index].name = name
			return .renameItem(categoryID, itemID, previous)

		case .insertItem(let categoryID, let item, let index, let inserted):
			let slot = slot(of: categoryID)!
			categories[slot].items.insert(item, at: index)
			for (key, value) in inserted {
				cells[key] = value
			}
			return .removeItem(categoryID, item.id)

		case .removeItem(let categoryID, let itemID):
			let slot = slot(of: categoryID)!
			let index = categories[slot].index(of: itemID)!
			let item = categories[slot].items.remove(at: index)
			let removed = cells.removeAll(item: itemID, slot: slot)
			return .insertItem(categoryID, item, index: index, cells: removed)

		case .setNextNumber(let categoryID, let number):
			let slot = slot(of: categoryID)!
			let previous = categories[slot].nextNumber
			categories[slot].nextNumber = number
			return .setNextNumber(categoryID, previous)

		case .renameCategory(let categoryID, let name):
			let slot = slot(of: categoryID)!
			let previous = categories[slot].name
			renameReferences(to: .category(categoryID), as: name)
			categories[slot].name = name
			return .renameCategory(categoryID, previous)

		case .insertCategory(let category, let slot, let arrangements, let pageItems):
			categories.insert(category, at: slot)
			cells.insertComponent(category.items[0].id, at: slot)
			for index in views.indices {
				if let arrangement = arrangements[views[index].id] {
					views[index].arrangement = arrangement
				}
				if let item = pageItems[views[index].id] {
					views[index].pageItems[category.id] = item
				}
			}
			return .removeCategory(category.id)

		case .removeCategory(let categoryID):
			let slot = slot(of: categoryID)!
			let category = categories.remove(at: slot)
			cells.removeComponent(at: slot)
			var arrangements: [ViewID: Arrangement] = [:]
			var pageItems: [ViewID: ItemID] = [:]
			for index in views.indices {
				arrangements[views[index].id] = views[index].arrangement
				pageItems[views[index].id] = views[index].pageItems.removeValue(forKey: categoryID)
				for area in Arrangement.Area.allCases {
					views[index].arrangement[area].removeAll { $0 == categoryID }
				}
			}
			return .insertCategory(category, slot: slot, arrangements: arrangements, pageItems: pageItems)

		case .setArrangement(let viewID, let arrangement):
			let index = views.firstIndex { $0.id == viewID }!
			let previous = views[index].arrangement
			views[index].arrangement = arrangement
			return .setArrangement(viewID, previous)

		case .setFormulas(let list):
			let previous = formulas
			formulas = list
			return .setFormulas(previous)

		case .setTree(let categoryID, let items, let groups):
			let slot = slot(of: categoryID)!
			let previous = WorksheetEdit.setTree(categoryID, items: categories[slot].items, groups: categories[slot].groups)
			categories[slot].items = items
			categories[slot].groups = groups
			return previous

		case .renameGroup(let categoryID, let groupID, let name):
			let slot = slot(of: categoryID)!
			let index = categories[slot].groupIndex(groupID)!
			let previous = categories[slot].groups[index].name
			renameReferences(to: .group(categoryID, groupID), as: name)
			categories[slot].groups[index].name = name
			return .renameGroup(categoryID, groupID, previous)

		case .setCollapsed(let viewID, let groups):
			let index = views.firstIndex { $0.id == viewID }!
			let previous = views[index].collapsed
			views[index].collapsed = groups
			return .setCollapsed(viewID, previous)

		case .setHidden(let viewID, let hidden):
			let index = views.firstIndex { $0.id == viewID }!
			let previous = views[index].hidden
			views[index].hidden = hidden
			return .setHidden(viewID, previous)

		case .setViewSettings(let viewID, let settings):
			let index = views.firstIndex { $0.id == viewID }!
			let previous = views[index].settings
			let previousStyles = views[index].styles
			views[index].settings = settings
			if previous.applyStylesToAllViews != settings.applyStylesToAllViews {
				views[index].styles = settings.applyStylesToAllViews ? nil : styles
				// Undo switches back first, which resets the styles, then restores
				// the view's own.
				return .sequence([.setViewSettings(viewID, previous), .setStyles(viewID, previousStyles)])
			}
			return .setViewSettings(viewID, previous)

		case .setStyles(let viewID, let set):
			guard let viewID else {
				let previous = styles
				styles = set!
				return .setStyles(nil, previous)
			}
			let index = views.firstIndex { $0.id == viewID }!
			let previous = views[index].styles
			views[index].styles = set
			return .setStyles(viewID, previous)

		case .setNote(let viewID, let note):
			let index = views.firstIndex { $0.id == viewID }!
			let previous = views[index].note
			views[index].note = note
			return .setNote(viewID, previous)

		case .setPageSetup(let viewID, let setup):
			let index = views.firstIndex { $0.id == viewID }!
			let previous = views[index].pageSetup
			views[index].pageSetup = setup
			return .setPageSetup(viewID, previous)

		case .setManualBreaks(let viewID, let breaks):
			let index = views.firstIndex { $0.id == viewID }!
			let previous = views[index].manualBreaks
			views[index].manualBreaks = breaks
			return .setManualBreaks(viewID, previous)

		case .insertView(let view, let index):
			views.insert(view, at: index)
			return .removeView(view.id)

		case .removeView(let viewID):
			let index = views.firstIndex { $0.id == viewID }!
			return .insertView(views.remove(at: index), index: index)

		case .renameView(let viewID, let name):
			let index = views.firstIndex { $0.id == viewID }!
			let previous = views[index].name
			views[index].name = name
			return .renameView(viewID, previous)

		case .sequence(let edits):
			return .sequence(edits.map { apply($0) }.reversed())
		}
	}
}

extension Model {
	@discardableResult
	public mutating func apply(_ edit: ModelEdit) -> ModelEdit {
		switch edit {
		case .worksheet(let id, let change):
			return .worksheet(id, applyChange(change, toWorksheet: worksheetIndex(id)!))

		case .insertWorksheet(let worksheet, let index):
			worksheets.insert(worksheet, at: index)
			return .removeWorksheet(worksheet.id)

		case .removeWorksheet(let id):
			let index = worksheetIndex(id)!
			return .insertWorksheet(worksheets.remove(at: index), index: index)

		case .renameWorksheet(let id, let name):
			let index = worksheetIndex(id)!
			let previous = worksheets[index].name
			renameWorksheetReferences(id, as: name)
			worksheets[index].name = name
			return .renameWorksheet(id, previous)

		case .setSettings(let settings):
			let previous = self.settings
			self.settings = settings
			return .setSettings(previous)

		case .setCustomFormats(let formats):
			let previous = customFormats
			customFormats = formats
			return .setCustomFormats(previous)

		case .insertPresentation(let presentation, let index):
			presentations.insert(presentation, at: index)
			return .removePresentation(presentation.id)

		case .removePresentation(let id):
			let index = presentationIndex(id)!
			return .insertPresentation(presentations.remove(at: index), index: index)

		case .renamePresentation(let id, let name):
			let index = presentationIndex(id)!
			let previous = presentations[index].name
			presentations[index].name = name
			return .renamePresentation(id, previous)

		case .setObjects(let id, let objects):
			let index = presentationIndex(id)!
			let previous = presentations[index].objects
			presentations[index].objects = objects
			return .setObjects(id, previous)

		case .setPresentationSettings(let id, let settings):
			let index = presentationIndex(id)!
			let previous = presentations[index].settings
			presentations[index].settings = settings
			return .setPresentationSettings(id, previous)

		case .setPresentationNote(let id, let note):
			let index = presentationIndex(id)!
			let previous = presentations[index].note
			presentations[index].note = note
			return .setPresentationNote(id, previous)

		case .sequence(let edits):
			return .sequence(edits.map { apply($0) }.reversed())
		}
	}

	/// Applies a change of one worksheet. A rename also rewrites the name in
	/// formulas of other worksheets that refer to the part through `::`.
	private mutating func applyChange(_ change: WorksheetEdit, toWorksheet index: Int) -> WorksheetEdit {
		switch change {
		case .sequence(let edits):
			return .sequence(edits.map { applyChange($0, toWorksheet: index) }.reversed())
		case .renameItem(let category, let item, let name):
			renameForeignReferences(to: .item(category, item), in: index, as: name)
		case .renameCategory(let category, let name):
			renameForeignReferences(to: .category(category), in: index, as: name)
		case .renameGroup(let category, let group, let name):
			renameForeignReferences(to: .group(category, group), in: index, as: name)
		default:
			break
		}
		return worksheets[index].apply(change)
	}
}
