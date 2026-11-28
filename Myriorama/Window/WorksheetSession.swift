// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation
import MyrioramaCore
import os
import Observation
import SwiftUI

enum MoveDirection {
	case up
	case down
	case left
	case right
}

/// Keyboard jumps to the edge of the grid or of a row or column.
enum Jump {
	/// Home and End: the first or last cell, or the first or last name of
	/// the category.
	case first
	case last
	/// Command-arrow: the edge of the row or column in that direction.
	case edge(MoveDirection)
}

/// Modifier keys of a click.
struct ClickModifiers: OptionSet {
	let rawValue: Int
	static let shift = ClickModifiers(rawValue: 1)
	static let command = ClickModifiers(rawValue: 2)
	/// Option, which turns dragging selected names into moving them.
	static let option = ClickModifiers(rawValue: 4)
}

/// Text being typed into a cell, an item name or a category name.
struct EditorState: Equatable {
	enum Target: Equatable {
		case cell(CellKey)
		/// The name at the header entry `occurrence`.
		case item(CategoryID, ItemID, occurrence: Int)
		case group(CategoryID, GroupID, occurrence: Int)
		case category(CategoryID)
	}

	var target: Target
	var text: String
	/// Started by typing over the selection: Tab and arrow keys then finish
	/// the entry and move, as in a grid. In edit mode they edit the text.
	var replacing: Bool
	var selectsAll: Bool
	/// Changes whenever the editor must reapply `selectsAll` to its text.
	var generation = 0
}

/// The message of the last action in the status bar. It goes out with the
/// next action, so at most one is shown.
struct StatusMessage: Equatable {
	enum Kind {
		/// The last action could not be done.
		case refused
		/// The last action had a consequence the user may not expect.
		case warning
	}

	var kind: Kind
	var text: LocalizedStringResource
	/// Offers an Undo button next to the message.
	var offersUndo = false
	/// Tells a repeated message from the one before, so it is announced
	/// again.
	var id = UUID()
}

/// The group an open `Add Group Summary…` sheet adds to.
struct GroupSummaryRequest: Identifiable, Equatable {
	var category: CategoryID
	var group: GroupID

	var id: GroupID {
		group
	}
}

/// Items about to be added by dragging in the worksheet grid.
struct GridAddPreview: Equatable {
	var rowNames: [String] = []
	var columnNames: [String] = []
}

/// How many rows and columns at the end of the cells a drag from the
/// worksheet grid back into the cells would remove.
struct GridRemovePreview: Equatable {
	var rows = 0
	var columns = 0
}

/// Interface state of one window showing a view: selection, shown pages,
/// the editor and status messages. All changes of the document go through
/// here.
@Observable
final class WorksheetSession {
	@ObservationIgnored let document: MyrioramaDocument
	/// Identity of the window, for the document's record of open views.
	@ObservationIgnored let windowID = UUID()
	/// Settings the commands read; tests give their own.
	@ObservationIgnored var settings = UserDefaults.standard
	/// Region of typed entries and shown numbers; tests give their own.
	@ObservationIgnored var locale = Locale.current
	/// The clipboard of Cut, Copy and Paste; tests give their own.
	#if os(macOS)
	@ObservationIgnored var pasteboard: any SessionPasteboard = SystemPasteboard.shared
	#else
	@ObservationIgnored var pasteboard: any SessionPasteboard = MemoryPasteboard()
	#endif
	/// The current day for `Data Fill…` without a start; tests give their own.
	@ObservationIgnored var today: () -> Date = { Date() }
	/// The presentation the window shows instead of a view, and its state.
	@ObservationIgnored let presentation: PresentationSession
	/// `Create > Hotview` with presentations in the model: the sheet that
	/// chooses where the hotview goes.
	var hotviewRequested = false
	/// `Create > Chart` with presentations in the model: the same choice.
	var chartRequested = false
	var worksheetID: WorksheetID
	var viewID: ViewID
	private(set) var selection: Selection
	/// Shown item of each page category.
	private(set) var pageItems: [CategoryID: ItemID]
	var editor: EditorState?
	private(set) var message: StatusMessage?
	/// Contextual information about what is under the pointer, shown when
	/// there is no message.
	var hint: LocalizedStringResource?
	/// Pages of the PDF the last `Print…` wrote for interface tests, which
	/// cannot read the sandboxed program's files.
	var printedPageCount: Int?
	var formulaPaneVisible = true
	var inspectorVisible = false
	var createItemsRequested = false
	var clearRequested = false
	var pasteSpecialRequested = false
	var dataFillRequested = false
	var sortItemsRequested = false
	/// The choices of the `Sort Items` sheet.
	var sortSheet = SortSheetState()
	/// The sort key being chosen in the grid, with the sheet away.
	var sortKeyPicking: Int?
	var editFormatsRequested = false
	/// `Import Text…`: the open panel, then the sheet for the chosen file.
	var importTextRequested = false
	var textImport: TextImportRequest?
	/// `Export Text…`: the sheet, then the save panel for the text.
	var exportTextRequested = false
	var formulaOverlapShown = false
	/// The formula whose cells are marked by `Mark Cells` while it stays
	/// selected.
	var markedFormula: FormulaID?
	/// `Mark Formulas` marks the formulas of the selected cells.
	var markingFormulas = false
	/// The group `Add Group Summary…` adds to while its sheet is open.
	var groupSummaryRequest: GroupSummaryRequest?
	var functionsRequested = false
	/// The formula cursor when `Functions…` opened: the field reports a
	/// cursor of its own when the sheet takes the keyboard.
	@ObservationIgnored var cursorBeforeFunctions: Range<Int>?
	/// The formula line being typed; clicks in the data pane then point at
	/// cells and names instead of selecting them.
	var formulaEditor: FormulaEditorState? {
		// Every way of ending the line (Return, Esc, a click, switching the
		// view, undo) clears this, so the line's undo step goes in one place.
		didSet {
			if oldValue == nil, formulaEditor != nil {
				formulaLineOpened()
			} else if let oldValue, let formulaEditor, oldValue.text != formulaEditor.text, !formulaStepRegistered {
				registerFormulaCancel()
			} else if oldValue != nil, formulaEditor == nil {
				dropFormulaCancel()
			}
		}
	}
	/// Target of the undo step that discards the open formula line.
	/// A new one for each line, so ending a line later never removes the
	/// step of the next.
	@ObservationIgnored var formulaUndoTarget = FormulaUndoTarget()
	/// Whether the open line has its step: from the first change of its text.
	@ObservationIgnored var formulaStepRegistered = false
	/// Document revision when that step was registered; `nil` once the line
	/// is stored with a change, which keeps the document's mark.
	@ObservationIgnored var formulaStepRevision: Int?
	/// Undo while the line is open and unchanged.
	@ObservationIgnored var formulaUndoObserver: (any NSObjectProtocol)?
	/// Whether the formula field has the keyboard; keys reaching other
	/// views of the window meanwhile belong to the formula.
	@ObservationIgnored var formulaFieldFocused = false
	/// Whether the field of the cell or name editor has the keyboard; until
	/// then the grid passes typed keys to the editor.
	@ObservationIgnored var editorFieldFocused = false
	/// Increases when the grid should take the keyboard back: a formula
	/// ended from the keyboard leaves no field to hold it.
	var gridFocusRequest = 0
	/// Selected formula lines.
	var selectedFormulas: Set<FormulaID> = [] {
		didSet {
			// `Mark Cells` lasts while its formula stays selected.
			if let marked = markedFormula, selectedFormulas != [marked] {
				markedFormula = nil
			}
		}
	}
	/// The formula pane scrolls to this line.
	private(set) var formulaRevealRequest: (line: FormulaID, generation: Int)?
	private(set) var gridPreview: GridAddPreview?
	private(set) var gridRemoval: GridRemovePreview?
	/// The grid scrolls to make this visible after keyboard navigation.
	private(set) var revealRequest: (target: Selection, generation: Int)?
	/// The grid scrolls by whole panes (Page Up, Page Down): signs of the
	/// horizontal and vertical steps.
	private(set) var pageScrollRequest: (dx: Int, dy: Int, generation: Int)?

	@ObservationIgnored private var layoutCache: (revision: Int, worksheet: WorksheetID, view: ViewID, pages: [CategoryID: ItemID], layout: ViewLayout)?
	@ObservationIgnored private var requestGeneration = 0
	/// Document revision when the message was shown.
	@ObservationIgnored private var messageRevision = 0

	init(document: MyrioramaDocument) {
		self.document = document
		presentation = PresentationSession(document: document)
		let worksheet = document.model.worksheets[0]
		let view = worksheet.views[0]
		worksheetID = worksheet.id
		viewID = view.id
		let pages = document.pageItems(of: view.id, in: worksheet.id)
		pageItems = pages
		selection = Self.initialSelection(document: document, worksheet: worksheet, view: view, pages: pages)
		presentation.owner = self
		if let text = document.openingMessage {
			document.openingMessage = nil
			warn(text, offersUndo: false)
		}
	}

	private static func initialSelection(document: MyrioramaDocument, worksheet: Worksheet, view: SheetView, pages: [CategoryID: ItemID]) -> Selection {
		var shown = view
		shown.pageItems = pages
		return document.selection(of: view.id, in: worksheet.id) ?? .cell(ViewLayout(worksheet: worksheet, view: shown).cellKey(row: 0, column: 0))
	}

	/// The worksheet shown; when undo takes it away, the first one until
	/// the window switches to it.
	var worksheet: Worksheet {
		document.model.worksheet(worksheetID) ?? document.model.worksheets[0]
	}

	var calculation: Calculation {
		document.calculation
	}

	/// Shows another view of the model in this window, with the selection
	/// and pages it was left with.
	func showView(_ view: ViewID, of worksheetID: WorksheetID) {
		guard showsPresentation || view != viewID || worksheetID != self.worksheetID, let worksheet = document.model.worksheet(worksheetID), let shown = worksheet.view(view) else {
			return
		}
		if formulaEditor != nil {
			commitFormula(returningFocus: false)
		}
		if editor != nil, !commitEditing() {
			return
		}
		self.worksheetID = worksheetID
		viewID = view
		presentation.show(nil)
		document.window(windowID, shows: view, of: worksheetID)
		let pages = document.pageItems(of: view, in: worksheetID)
		pageItems = pages
		selection = Self.initialSelection(document: document, worksheet: worksheet, view: shown, pages: pages)
		selectedFormulas = []
		message = nil
		markedFormula = nil
		markingFormulas = false
	}

	/// Shows a warning about the consequence of the last action.
	func warn(_ text: LocalizedStringResource, offersUndo: Bool) {
		message = StatusMessage(kind: .warning, text: text, offersUndo: offersUndo)
		messageRevision = document.revision
	}

	/// Shows that the last action could not be done.
	func refuse(text: LocalizedStringResource) {
		message = StatusMessage(kind: .refused, text: text)
		messageRevision = document.revision
	}

	func performModel(_ edit: ModelEdit, _ actionName: LocalizedStringResource) {
		document.perform(edit, actionName: actionName)
	}

	/// Whether a click in the data pane gives it the keyboard; not while
	/// text is typed in a cell, a name or a formula.
	var gridTakesFocus: Bool {
		editor == nil && formulaEditor == nil
	}

	/// The view with the pages shown in this window.
	var view: SheetView {
		var view = worksheet.view(viewID) ?? worksheet.views[0]
		view.pageItems = pageItems
		return view
	}

	/// Grid layout, rebuilt only when the structure or the page changed.
	var layout: ViewLayout {
		let revision = document.structureRevision
		if let cache = layoutCache, cache.revision == revision, cache.worksheet == worksheetID, cache.view == viewID, cache.pages == pageItems {
			return cache.layout
		}
		let layout = ViewLayout(worksheet: worksheet, view: view)
		layoutCache = (revision, worksheetID, viewID, pageItems, layout)
		return layout
	}

	/// The selection, cleaned of what undo or deletion removed, falling
	/// back to the first cell when nothing of it is left.
	var resolvedSelection: Selection {
		let layout = layout
		let worksheet = worksheet
		switch selection {
		case .cells(let active, let corner):
			if layout.gridPosition(of: active) != nil {
				return layout.gridPosition(of: corner) != nil ? selection : .cell(active)
			}
		case .items(var items):
			if let category = worksheet.category(items.category), category.item(items.active) != nil {
				items.items = items.items.filter { category.item($0) != nil }
				// Selected items cover hidden data as well, but the active
				// name must be shown; with nothing shown the first cell is
				// selected.
				// Members of a collapsed group keep the selection they had.
				let chains = category.groupChains()
				let shown = items.items.filter { item in
					layout.isShown(item, in: items.category) || (chains[item] ?? []).contains(where: layout.collapsed.contains)
				}
				let groupShown = items.activeGroup.map { layout.firstOccurrence(of: $0, in: items.category) != nil } ?? false
				if !groupShown {
					guard let firstShown = shown.first else {
						return .cell(layout.cellKey(row: 0, column: 0))
					}
					if !shown.contains(items.active) {
						items.active = firstShown
						items.activeGroup = nil
					}
				}
				items.groups = items.groups.filter { category.group($0) != nil }
				if let group = items.activeGroup, category.group(group) == nil {
					items.activeGroup = nil
				}
				items.refinements = items.refinements.compactMap { refinement in
					guard refinement.category != items.category, let other = worksheet.category(refinement.category) else {
						return nil
					}
					let kept = refinement.items.filter { other.item($0) != nil }
					return kept.isEmpty ? nil : .init(category: refinement.category, items: kept)
				}
				let entries = layout.level(of: items.category).map { layout.entries($0.axis).count } ?? 0
				if let group = items.activeGroup {
					if layout.groupHeader(group, in: items.category, entry: items.occurrence) == nil {
						items.occurrence = layout.firstOccurrence(of: group, in: items.category) ?? 0
					}
				} else if items.occurrence >= entries || layout.level(of: items.category).map({ layout.entries($0.axis)[items.occurrence][$0.level] }) != items.active {
					items.occurrence = layout.firstOccurrence(of: items.active, in: items.category) ?? 0
				}
				return .items(items)
			}
		case .category(let id):
			if worksheet.category(id) != nil {
				return selection
			}
		}
		return .cell(layout.cellKey(row: 0, column: 0))
	}

	var selectedItems: ItemSelection? {
		if case .items(let items) = resolvedSelection {
			return items
		}
		return nil
	}

	var selectedCategory: CategoryID? {
		if case .category(let id) = resolvedSelection {
			return id
		}
		return nil
	}

	var selectionName: String {
		if showsPresentation {
			return presentation.selectionName
		}
		return worksheet.selectionName(resolvedSelection)
	}

	// MARK: Selection

	/// Selects cells, names or a tile. Finishes typing first; when the typed
	/// name is refused the selection stays where it was.
	func select(_ newSelection: Selection, reveal: Bool = false) {
		if editor != nil, !commitEditing() {
			return
		}
		selectedFormulas = []
		message = nil
		selection = newSelection
		document.setSelection(newSelection, worksheet: worksheetID, view: viewID)
		if reveal {
			requestGeneration += 1
			revealRequest = (newSelection, requestGeneration)
		}
	}

	/// A click on a cell: replaces the selection, extends the rectangle from
	/// the active cell with Shift, and with Command keeps only the cells of
	/// selected items.
	func clickCell(row: Int, column: Int, modifiers: ClickModifiers) {
		let layout = layout
		let key = layout.cellKey(row: row, column: column)
		if formulaEditor != nil {
			point(at: .cell(key), extending: modifiers.contains(.shift))
			return
		}
		if sortKeyPicking != nil {
			pickSortKey(cell: key)
			return
		}
		switch resolvedSelection {
		case .cells(let active, _) where modifiers.contains(.shift):
			select(.cells(active: active, corner: key))
		case .items(var items) where modifiers.contains(.command):
			items.scope = .cellsOnly
			select(.items(items))
		default:
			select(.cell(key))
		}
	}

	/// A drag over cells selects the rectangle from where it started; with
	/// Shift it extends the rectangle from the active cell.
	func dragCells(from start: (row: Int, column: Int), to end: (row: Int, column: Int), modifiers: ClickModifiers = []) {
		let layout = layout
		let corner = layout.cellKey(row: end.row, column: end.column)
		if formulaEditor != nil {
			point(at: .cells(active: layout.cellKey(row: start.row, column: start.column), corner: corner), replacingLast: true)
			return
		}
		if modifiers.contains(.shift), case .cells(let active, _) = resolvedSelection {
			select(.cells(active: active, corner: corner))
			return
		}
		select(.cells(active: layout.cellKey(row: start.row, column: start.column), corner: corner))
	}

	/// Name of the Delete command for the selection.
	var deleteCommandName: LocalizedStringResource {
		if !selectedFormulas.isEmpty {
			return Strings.deleteFormulas
		}
		if let items = selectedItems {
			return items.activeGroup != nil ? Strings.deleteGroup : Strings.deleteItems(items.items.count)
		}
		return selectedCategory != nil ? Strings.deleteCategory : Strings.deleteItem
	}

	var canDelete: Bool {
		if !selectedFormulas.isEmpty {
			return canDeleteFormulas
		}
		return selectedCategory != nil ? canDeleteCategory : canDeleteItem
	}

	/// A click on a name: replaces the selection; with Shift extends or
	/// narrows within the category or refines by another category; with
	/// Command keeps only the names of the selected items.
	func clickItem(_ item: ItemID, of category: CategoryID, occurrence: Int, modifiers: ClickModifiers) {
		clickMember(.item(item), of: category, occurrence: occurrence, modifiers: modifiers)
	}

	/// A click on the name of an item or group, as `clickItem`. A group's
	/// name selects the group with all its items.
	func clickMember(_ member: Member, of category: CategoryID, occurrence: Int, modifiers: ClickModifiers) {
		if formulaEditor != nil {
			pointAt(member, of: category, occurrence: occurrence, refining: modifiers.contains(.shift))
			return
		}
		if sortKeyPicking != nil {
			if case .item(let item) = member {
				pickSortKey(item: (category, item))
			}
			return
		}
		if case .items(var items) = resolvedSelection {
			if modifiers.contains(.shift) {
				var refined = worksheet.shiftSelecting(member, of: category, in: items)
				if category == items.category {
					refined.occurrence = items.occurrence
				}
				select(.items(refined))
				return
			}
			if modifiers.contains(.command) {
				items.scope = .namesOnly
				select(.items(items))
				return
			}
		}
		switch member {
		case .item(let item):
			select(.items(ItemSelection(category: category, item: item, occurrence: occurrence)))
		case .group(let group):
			select(.items(ItemSelection(category: worksheet.category(category)!, group: group, occurrence: occurrence)))
		}
	}

	func clickTile(_ category: CategoryID) {
		if formulaEditor != nil {
			point(at: .category(category))
			return
		}
		select(.category(category))
	}

	/// `Edit > Select Item Names` and `Edit > Select Cells Only`.
	func restrictItemSelection(to scope: ItemSelection.Scope) {
		guard var items = selectedItems else {
			return
		}
		items.scope = scope
		select(.items(items))
	}

	var canSelectAll: Bool {
		editor == nil && selectedCategory == nil
	}

	/// Select All: every item of the category for names, every cell of the
	/// page for cells.
	func selectAll() {
		guard canSelectAll else {
			return
		}
		switch resolvedSelection {
		case .items(var items):
			items.items = worksheet.category(items.category)!.items.map(\.id)
			items.refinements = []
			select(.items(items))
		default:
			selectAllCells()
		}
	}

	/// The select-all box.
	func selectAllCells() {
		let layout = layout
		select(.cells(active: layout.cellKey(row: 0, column: 0), corner: layout.cellKey(row: layout.rows.count - 1, column: layout.columns.count - 1)))
	}

	// MARK: Keyboard navigation

	func move(_ direction: MoveDirection, extending: Bool = false) {
		let interval = Signposts.signposter.beginInterval("MoveSelection")
		defer {
			Signposts.signposter.endInterval("MoveSelection", interval)
		}
		let layout = layout
		let target: Selection?
		switch resolvedSelection {
		case .cells(let active, let corner):
			if extending {
				target = movedCorner(active: active, corner: corner, direction, layout)
			} else {
				target = moved(cell: active, direction, layout)
			}
		case .items(let items):
			target = moved(items: items, direction, extending: extending, layout)
		case .category(let category):
			target = moved(tile: category, direction, layout)
		}
		if let target {
			select(target, reveal: true)
		}
	}

	/// Arrow keys move between cells; past the first row or column they reach
	/// the innermost item names, so every part of the grid is reachable by
	/// keyboard.
	private func moved(cell key: CellKey, _ direction: MoveDirection, _ layout: ViewLayout) -> Selection? {
		guard let (row, column) = layout.gridPosition(of: key) else {
			return nil
		}
		switch direction {
		case .up where row > 0:
			return .cell(layout.cellKey(row: row - 1, column: column))
		case .up where !layout.isColumnAreaEmpty:
			return innermostHeader(.columns, entry: column, layout)
		case .down where row + 1 < layout.rows.count:
			return .cell(layout.cellKey(row: row + 1, column: column))
		case .left where column > 0:
			return .cell(layout.cellKey(row: row, column: column - 1))
		case .left where !layout.isRowAreaEmpty:
			return innermostHeader(.rows, entry: row, layout)
		case .right where column + 1 < layout.columns.count:
			return .cell(layout.cellKey(row: row, column: column + 1))
		default:
			return nil
		}
	}

	private func movedCorner(active: CellKey, corner: CellKey, _ direction: MoveDirection, _ layout: ViewLayout) -> Selection? {
		guard let (row, column) = layout.gridPosition(of: corner) else {
			return nil
		}
		let pages = layout.pageItems(of: corner)
		let (newRow, newColumn): (Int, Int) = switch direction {
		case .up: (max(row - 1, 0), column)
		case .down: (min(row + 1, layout.rows.count - 1), column)
		case .left: (row, max(column - 1, 0))
		case .right: (row, min(column + 1, layout.columns.count - 1))
		}
		if (newRow, newColumn) == (row, column) {
			return nil
		}
		return .cells(active: active, corner: layout.cellKey(row: newRow, column: newColumn, pages: pages))
	}

	/// Selection of the outermost name of the category at `level` over
	/// `entry`: a group name when the category has groups there.
	private func header(_ axis: ViewLayout.Axis, level: Int, entry: Int, _ layout: ViewLayout) -> Selection {
		let name = layout.headerName(axis, band: layout.bands(axis, level: level).lowerBound, entry: entry)!
		return selection(of: name, axis, layout)
	}

	/// Selection of the item name of the category at `level` over `entry`.
	private func innermostHeaderOfLevel(_ axis: ViewLayout.Axis, level: Int, entry: Int, _ layout: ViewLayout) -> Selection {
		let name = layout.headerName(axis, band: layout.bands(axis, level: level).upperBound, entry: entry)!
		return selection(of: name, axis, layout)
	}

	/// Selection of the innermost name over `entry`: an item name.
	private func innermostHeader(_ axis: ViewLayout.Axis, entry: Int, _ layout: ViewLayout) -> Selection {
		let name = layout.headerName(axis, band: layout.bandCount(axis) - 1, entry: entry)!
		return selection(of: name, axis, layout)
	}

	private func selection(of name: ViewLayout.HeaderName, _ axis: ViewLayout.Axis, _ layout: ViewLayout) -> Selection {
		let category = layout.categories(axis)[name.level]
		switch name.member {
		case .item(let item):
			return .items(ItemSelection(category: category, item: item, occurrence: name.start))
		case .group(let group):
			return .items(ItemSelection(category: worksheet.category(category)!, group: group, occurrence: name.start))
		}
	}

	/// Arrows on names: along the area to the neighbouring name of the same
	/// band, across it to the next band inwards or outwards (from an item to
	/// its group, from a group to its members), and from the innermost names
	/// into the cells.
	private func moved(items: ItemSelection, _ direction: MoveDirection, extending: Bool, _ layout: ViewLayout) -> Selection? {
		guard let (axis, level) = layout.level(of: items.category) else {
			return nil
		}
		let current: ViewLayout.HeaderName? = if let group = items.activeGroup {
			layout.groupHeader(group, in: items.category, entry: items.occurrence)
		} else {
			layout.headerName(axis, band: layout.bands(axis, level: level).upperBound, entry: items.occurrence)
		}
		guard let current else {
			return nil
		}
		let count = layout.entries(axis).count
		let along: Int? = switch (axis, direction) {
		case (.columns, .left), (.rows, .up): -1
		case (.columns, .right), (.rows, .down): 1
		default: nil
		}
		if let along {
			let next = along < 0 ? current.start - 1 : current.start + current.count
			guard next >= 0, next < count, let name = layout.headerName(axis, band: current.bands.lowerBound, entry: next), name.level == level else {
				return nil
			}
			if extending {
				var extended = worksheet.shiftSelecting(name.member, of: items.category, in: items)
				extended.occurrence = items.occurrence
				return .items(extended)
			}
			return selection(of: name, axis, layout)
		}
		let bands = layout.bands(axis, level: level)
		let inward = (axis == .columns && direction == .down) || (axis == .rows && direction == .right)
		if inward {
			if current.bands.upperBound < bands.upperBound, let name = layout.headerName(axis, band: current.bands.upperBound + 1, entry: current.start) {
				return selection(of: name, axis, layout)
			}
			if level + 1 < layout.categories(axis).count {
				return header(axis, level: level + 1, entry: current.start, layout)
			}
			return .cell(axis == .columns ? layout.cellKey(row: 0, column: current.start) : layout.cellKey(row: current.start, column: 0))
		}
		if current.bands.lowerBound > bands.lowerBound, let name = layout.headerName(axis, band: current.bands.lowerBound - 1, entry: current.start) {
			return selection(of: name, axis, layout)
		}
		if level > 0, let name = layout.headerName(axis, band: layout.bands(axis, level: level - 1).upperBound, entry: current.start) {
			return selection(of: name, axis, layout)
		}
		// Past the outermost names: the category's tile.
		return .category(items.category)
	}

	/// Arrows on tiles: along the tiles of all areas (pages, columns, rows),
	/// and from a row or column tile back to its outermost names, so tiles
	/// and their commands are reachable by keyboard.
	private func moved(tile category: CategoryID, _ direction: MoveDirection, _ layout: ViewLayout) -> Selection? {
		let arrangement = view.arrangement
		let tiles = arrangement.pages + arrangement.columns + arrangement.rows
		let index = tiles.firstIndex(of: category)!
		let back: Bool
		switch (arrangement.area(of: category)!.area, direction) {
		case (_, .left):
			return index > 0 ? .category(tiles[index - 1]) : nil
		case (_, .right):
			return index + 1 < tiles.count ? .category(tiles[index + 1]) : nil
		case (.columns, .down), (.rows, .up):
			back = true
		default:
			back = false
		}
		guard back, let (axis, level) = layout.level(of: category) else {
			return nil
		}
		return header(axis, level: level, entry: 0, layout)
	}

	/// Home, End and Command-arrows; with Shift Home and End select from the
	/// active cell to the corner.
	func jump(_ jump: Jump, extending: Bool = false) {
		let layout = layout
		let lastRow = layout.rows.count - 1
		let lastColumn = layout.columns.count - 1
		switch resolvedSelection {
		case .cells(let active, _):
			guard let (row, column) = layout.gridPosition(of: active) else {
				return
			}
			let pages = layout.pageItems(of: active)
			let target: (Int, Int) = switch jump {
			case .first: (0, 0)
			case .last: (lastRow, lastColumn)
			case .edge(.up): (0, column)
			case .edge(.down): (lastRow, column)
			case .edge(.left): (row, 0)
			case .edge(.right): (row, lastColumn)
			}
			let key = layout.cellKey(row: target.0, column: target.1, pages: pages)
			if extending, case .first = jump {
				select(.cells(active: active, corner: key), reveal: true)
			} else if extending, case .last = jump {
				select(.cells(active: active, corner: key), reveal: true)
			} else {
				select(.cell(key), reveal: true)
			}
		case .items(let items):
			guard items.activeGroup == nil, let (axis, level) = layout.level(of: items.category) else {
				return
			}
			// Row names stay within their group, or else the outer item;
			// column names go to the leftmost or rightmost name of their level.
			var parent = axis == .rows ? layout.parentRange(axis, level: level, entry: items.occurrence) : 0..<layout.entries(axis).count
			if axis == .rows, let group = worksheet.category(items.category)?.item(items.active)?.group,
				let header = layout.groupHeader(group, in: items.category, entry: items.occurrence)
			{
				parent = header.start..<(header.start + header.count)
			}
			let entry: Int
			switch jump {
			case .first:
				entry = parent.lowerBound
			case .last:
				entry = layout.headerStart(axis, level: level, entry: parent.upperBound - 1)
			case .edge:
				return
			}
			select(innermostHeaderOfLevel(axis, level: level, entry: entry, layout), reveal: true)
		case .category:
			return
		}
	}

	func scrollPage(horizontal: Bool, forward: Bool) {
		requestGeneration += 1
		let step = forward ? 1 : -1
		pageScrollRequest = (horizontal ? step : 0, horizontal ? 0 : step, requestGeneration)
	}

	// MARK: Pages

	/// Shows another item of a page category. With `extending` a cell
	/// selection grows onto that page; otherwise it moves along.
	func showPage(_ item: ItemID, of category: CategoryID, extending: Bool = false) {
		if editor != nil, !commitEditing() {
			return
		}
		message = nil
		let before = layout
		pageItems[category] = item
		document.setPageItems(pageItems, worksheet: worksheetID, view: viewID)
		let after = layout
		if case .cells(let active, let corner) = resolvedSelection, let (row, column) = before.gridPosition(of: active) {
			let moved = after.cellKey(row: row, column: column)
			if extending, let (cornerRow, cornerColumn) = before.gridPosition(of: corner) {
				select(.cells(active: active, corner: after.cellKey(row: cornerRow, column: cornerColumn)))
			} else {
				select(.cell(moved))
			}
		}
	}

	/// The page category that page commands act on: the selected tile when it
	/// is a page tile, otherwise the first page category.
	var pageCategoryForCommands: CategoryID? {
		let pages = view.pages
		if let selected = selectedCategory, pages.contains(selected) {
			return selected
		}
		return pages.first
	}

	func stepPage(forward: Bool, of category: CategoryID? = nil, extending: Bool = false) {
		guard let category = category ?? pageCategoryForCommands else {
			return
		}
		// Hidden pages are not offered.
		let level = view.pages.firstIndex(of: category)!
		let items = layout.pageChoices[level]
		let current = layout.pages[level]
		let index = (items.firstIndex { $0 == current } ?? 0) + (forward ? 1 : -1)
		guard items.indices.contains(index) else {
			return
		}
		showPage(items[index], of: category, extending: extending)
	}

	// MARK: Editing

	/// Starts typing into the selection. `text` replaces the content (typing
	/// over the selection); `nil` edits the current content.
	/// `selectingAll` is for Rename: typing replaces the whole name.
	func beginEditing(replacingWith text: String? = nil, selectingAll: Bool = false) {
		if editor != nil {
			return
		}
		message = nil
		let target: EditorState.Target
		let current: String
		switch resolvedSelection {
		case .cells(let active, _):
			guard layout.position(of: active) != nil else {
				return
			}
			target = .cell(active)
			current = CellEntry.editingText(for: calculation.value(at: active, in: worksheet), locale: locale)
		case .items(let items):
			if let group = items.activeGroup {
				target = .group(items.category, group, occurrence: items.occurrence)
				current = worksheet.category(items.category)!.group(group)!.name
			} else {
				target = .item(items.category, items.active, occurrence: items.occurrence)
				current = worksheet.category(items.category)!.item(items.active)!.name
			}
		case .category(let id):
			target = .category(id)
			current = worksheet.category(id)!.name
		}
		editor = EditorState(target: target, text: text ?? current, replacing: text != nil, selectsAll: selectingAll && text == nil)
	}

	/// Finishes typing. Returns `false` when the text was refused; the editor
	/// then stays open with the text selected.
	@discardableResult
	func commitEditing(thenMove direction: MoveDirection? = nil) -> Bool {
		guard let editor else {
			return true
		}
		// Undo while the field is open (the field passes ⌘Z on to the
		// document when it has nothing to undo itself) can take away the
		// item or category being named; the typed name has nowhere to go.
		guard editorTargetExists(editor.target) else {
			self.editor = nil
			return true
		}
		switch editor.target {
		case .cell(let key):
			self.editor = nil
			// In edit mode a constant expression after `+` or `=` is
			// computed (`+1/3`); otherwise the entry is read as typed.
			var entry = EntryRecognizer(locale: locale).recognize(editor.text)
			if !editor.replacing, let constant = ConstantExpression.value(of: editor.text) {
				entry = RecognizedEntry(value: .number(constant))
			}
			let value = entry.value
			let wasCalculated = calculation.formula(computing: key, in: worksheet) != nil
			if var edit = worksheet.setCells([key: value]) {
				// A cell in the General format takes the format of what was
				// typed, in the same step.
				if settings.object(forKey: SettingsKey.autoFormatCells) as? Bool ?? true, let format = entry.format,
					StyleResolver(set: worksheet.styleSet(for: view), worksheet: worksheet).style(for: key).format == .general,
					let styling = worksheet.styling(cells: [key], in: view, with: Style(format: format))
				{
					edit = .sequence([edit, styling])
				}
				perform(edit, Strings.actionEnterData)
				// A value typed over a result covers it; the formula stays.
				if wasCalculated, value != nil {
					warn(Strings.valueOverridesResult, offersUndo: true)
				}
			}
		case .item(let category, let item, _):
			do {
				if let edit = try worksheet.renameItem(item, in: category, to: editor.text) {
					perform(edit, Strings.actionRenameItem)
				}
				self.editor = nil
			} catch {
				refuseName(error)
				return false
			}
		case .group(let category, let group, _):
			do {
				if let edit = try worksheet.renameGroup(group, in: category, to: editor.text) {
					perform(edit, Strings.actionRenameGroup)
				}
				self.editor = nil
			} catch {
				refuseName(error)
				return false
			}
		case .category(let category):
			do {
				if let edit = try worksheet.renameCategory(category, to: editor.text) {
					perform(edit, Strings.actionRenameCategory)
				}
				self.editor = nil
			} catch {
				refuseName(error)
				return false
			}
		}
		if let direction {
			move(direction)
		}
		return true
	}

	private func editorTargetExists(_ target: EditorState.Target) -> Bool {
		switch target {
		case .cell(let key):
			return key.items.count == worksheet.categories.count && zip(key.items, worksheet.categories).allSatisfy { item, category in
				category.item(item) != nil
			}
		case .item(let category, let item, _):
			return worksheet.category(category)?.item(item) != nil
		case .group(let category, let group, _):
			return worksheet.category(category)?.group(group) != nil
		case .category(let category):
			return worksheet.category(category) != nil
		}
	}

	private func refuseName(_ error: any Error) {
		refuse(error)
		editor?.selectsAll = true
		editor?.generation += 1
	}

	func cancelEditing() {
		editor = nil
	}

	/// Whether new items take the styles and sizes of the item they are
	/// added next to (`Replicate styles when adding items`).
	var replicatesStyles: Bool {
		settings.object(forKey: SettingsKey.replicateStyles) as? Bool ?? true
	}

	/// Adding items: with `Replicate styles when adding items` the new ones
	/// take the styles of the item they were added next to.
	private func replicatingStyles(_ edit: WorksheetEdit, from item: ItemID, to added: [ItemID], in category: CategoryID) -> WorksheetEdit {
		guard replicatesStyles,
			let styles = worksheet.replicatingStyles(of: item, to: added, in: category)
		else {
			return edit
		}
		return .sequence([edit, styles])
	}

	private func perform(_ edit: WorksheetEdit, _ actionName: LocalizedStringResource) {
		document.perform(ModelEdit(worksheet: worksheetID, edit: edit), actionName: actionName)
	}

	// MARK: Items

	/// Item next to which items are added: the active item of the selection.
	private var anchorItem: (category: CategoryID, item: ItemID)? {
		selectedItems.map { ($0.category, $0.active) }
	}

	/// The group whose name is active: items are added beside it.
	private var anchorGroup: GroupID? {
		selectedItems.flatMap { $0.scope == .cellsOnly ? nil : $0.activeGroup }
	}

	var canAddItem: Bool {
		editor == nil && anchorItem != nil
	}

	var canDeleteItem: Bool {
		editor == nil && selectedItems.map { $0.scope != .cellsOnly } == true
	}

	/// Adds an item after (or before) the active one and starts naming it.
	func addItem(before: Bool) {
		guard canAddItem, let (category, item) = anchorItem else {
			return
		}
		message = nil
		let added = worksheet.addItem(in: category, next: item, group: anchorGroup, before: before)
		perform(replicatingStyles(added.edit, from: item, to: [added.item], in: category), Strings.actionAddItem)
		let occurrence = layout.firstOccurrence(of: added.item, in: category) ?? 0
		select(.items(ItemSelection(category: category, item: added.item, occurrence: occurrence)), reveal: true)
		let name = worksheet.category(category)!.item(added.item)!.name
		editor = EditorState(target: .item(category, added.item, occurrence: occurrence), text: name, replacing: false, selectsAll: true)
	}

	/// `Create > Items…`: adds `count` items next to the active one. Returns
	/// `false` when the first name was refused.
	@discardableResult
	func createItems(count: Int, firstName: String, before: Bool) -> Bool {
		guard let (category, item) = anchorItem, count > 0 else {
			return false
		}
		message = nil
		do {
			let trimmed = firstName.trimmingCharacters(in: .whitespaces)
			let added = try worksheet.addItems(in: category, next: item, group: anchorGroup, before: before, count: count, firstName: trimmed.isEmpty ? nil : firstName)
			perform(replicatingStyles(added.edit, from: item, to: added.items, in: category), added.items.count == 1 ? Strings.actionAddItem : Strings.actionAddItems)
			let occurrence = layout.firstOccurrence(of: added.items[0], in: category) ?? 0
			var selection = ItemSelection(category: category, item: added.items[0], occurrence: occurrence)
			selection.items = added.items
			select(.items(selection), reveal: true)
			return true
		} catch {
			refuse(error)
			return false
		}
	}

	/// The innermost category of an area and its last item, where dragging
	/// in the worksheet grid adds items.
	private func gridAnchor(_ axis: ViewLayout.Axis) -> (category: CategoryID, item: ItemID)? {
		guard let category = layout.categories(axis).last else {
			return nil
		}
		return (category, worksheet.category(category)!.items.last!.id)
	}

	private func gridAdditions(rows: Int, columns: Int) -> [(axis: ViewLayout.Axis, added: AddedItems)] {
		var result: [(ViewLayout.Axis, AddedItems)] = []
		for (axis, count) in [(ViewLayout.Axis.rows, rows), (.columns, columns)] where count > 0 {
			if let (category, item) = gridAnchor(axis), let added = try? worksheet.addItems(in: category, next: item, before: false, count: count) {
				result.append((axis, added))
			}
		}
		// Names of the second area must not repeat those of the first.
		if result.count == 2 {
			let taken = Set(result[0].1.names.map { $0.lowercased() })
			if result[1].1.names.contains(where: { taken.contains($0.lowercased()) }) {
				return [result[0]]
			}
		}
		return result
	}

	/// Shows the names the drag in the worksheet grid would add.
	func previewGridAdd(rows: Int, columns: Int) {
		guard formulaEditor == nil else {
			return
		}
		var preview = GridAddPreview()
		for (axis, added) in gridAdditions(rows: rows, columns: columns) {
			if axis == .rows {
				preview.rowNames = added.names
			} else {
				preview.columnNames = added.names
			}
		}
		gridPreview = preview.rowNames.isEmpty && preview.columnNames.isEmpty ? nil : preview
	}

	/// Drops the preview of a drag that ended without adding or removing.
	func cancelGridAdd() {
		gridPreview = nil
		gridRemoval = nil
	}

	/// The items of the innermost category of an area that the last rows or
	/// columns show, in their order: the inner items of the last outer one.
	private func shownInnerItems(_ axis: ViewLayout.Axis) -> (category: CategoryID, items: [ItemID])? {
		let entries = layout.entries(axis)
		guard let category = layout.categories(axis).last, let last = entries.last else {
			return nil
		}
		let outer = last.dropLast()
		var items: [ItemID] = []
		for entry in entries.reversed() {
			guard entry.dropLast() == outer, let item = entry.last else {
				break
			}
			items.append(item)
		}
		return (category, items.reversed())
	}

	/// Items a drag back into the cells removes: up to `rows` and `columns`
	/// of the last ones, only while their cells are empty.
	private func gridRemovals(rows: Int, columns: Int) -> [(axis: ViewLayout.Axis, category: CategoryID, items: [ItemID])] {
		gridRemovalPlan(rows: rows, columns: columns).removals
	}

	/// The removals, and whether a row or column with data stopped the
	/// drag short of where it went.
	private func gridRemovalPlan(rows: Int, columns: Int) -> (removals: [(axis: ViewLayout.Axis, category: CategoryID, items: [ItemID])], stoppedAtData: Bool) {
		let results = calculation.results(of: worksheet.id)
		var removals: [(ViewLayout.Axis, CategoryID, [ItemID])] = []
		var stoppedAtData = false
		for (axis, count) in [(ViewLayout.Axis.rows, rows), (.columns, columns)] where count > 0 {
			guard let (category, items) = shownInnerItems(axis) else {
				continue
			}
			let allEmpty = worksheet.trailingEmptyItems(items, in: category, results: results)
			// Short of the drag, and not because one shown item must stay.
			if allEmpty.count < count, allEmpty.count < items.count - 1 {
				stoppedAtData = true
			}
			let empty = allEmpty.prefix(count)
			if !empty.isEmpty {
				removals.append((axis, category, Array(empty)))
			}
		}
		return (removals, stoppedAtData)
	}

	/// Shows how much of the end of the cells the drag would remove.
	func previewGridRemove(rows: Int, columns: Int) {
		gridPreview = nil
		guard formulaEditor == nil else {
			return
		}
		let removals = gridRemovals(rows: rows, columns: columns)
		gridRemoval = removals.isEmpty ? nil : GridRemovePreview(
			rows: removals.first { $0.axis == .rows }?.items.count ?? 0,
			columns: removals.first { $0.axis == .columns }?.items.count ?? 0
		)
	}

	/// Removes the previewed empty items in one undoable step.
	func commitGridRemove(rows: Int, columns: Int) {
		gridRemoval = nil
		guard formulaEditor == nil else {
			return
		}
		let (removals, stoppedAtData) = gridRemovalPlan(rows: rows, columns: columns)
		guard !removals.isEmpty else {
			if stoppedAtData {
				refuse(text: Strings.removeStoppedAtData)
			}
			return
		}
		if editor != nil, !commitEditing() {
			return
		}
		message = nil
		defer {
			if stoppedAtData {
				message = StatusMessage(kind: .warning, text: Strings.removeStoppedAtData)
				messageRevision = document.revision
			}
		}
		var edits: [WorksheetEdit] = []
		for removal in removals {
			guard let deleted = try? worksheet.deleteItems(Set(removal.items), in: removal.category) else {
				return
			}
			edits.append(deleted.edit)
		}
		// A selection in the removed rows or columns goes to the last one
		// that stays.
		var replacements: [CategoryID: (removed: Set<ItemID>, kept: ItemID)] = [:]
		for removal in removals {
			let removed = Set(removal.items)
			if let kept = shownInnerItems(removal.axis)?.items.last(where: { !removed.contains($0) }) {
				replacements[removal.category] = (removed, kept)
			}
		}
		let count = removals.reduce(0) { $0 + $1.items.count }
		perform(.sequence(edits), count == 1 ? Strings.actionDeleteItem : Strings.actionDeleteItems)
		moveSelection(off: replacements)
	}

	private func moveSelection(off replacements: [CategoryID: (removed: Set<ItemID>, kept: ItemID)]) {
		switch selection {
		case .cells(let active, let corner):
			func moved(_ key: CellKey) -> CellKey {
				var items = key.items
				for (category, replacement) in replacements {
					if let slot = worksheet.slot(of: category), replacement.removed.contains(items[slot]) {
						items[slot] = replacement.kept
					}
				}
				return CellKey(items)
			}
			select(.cells(active: moved(active), corner: moved(corner)))
		case .items(let items):
			// The selected items that stay remain selected, with their
			// refinements; the active one moves to the last that stays.
			guard let replacement = replacements[items.category], items.items.contains(where: replacement.removed.contains) else {
				break
			}
			var changed = items
			changed.items.removeAll(where: replacement.removed.contains)
			if changed.items.isEmpty {
				changed.items = [replacement.kept]
			}
			if replacement.removed.contains(changed.active) || !changed.items.contains(changed.active) {
				changed.active = changed.items.last ?? replacement.kept
				changed.occurrence = layout.firstOccurrence(of: changed.active, in: items.category) ?? 0
			}
			select(.items(changed))
		case .category:
			break
		}
	}

	/// Adds the previewed items in one undoable step.
	func commitGridAdd(rows: Int, columns: Int) {
		gridPreview = nil
		// While a formula is typed, the data pane points; adding items would
		// select a name and leave the keys going into the formula.
		guard formulaEditor == nil else {
			return
		}
		let additions = gridAdditions(rows: rows, columns: columns)
		guard !additions.isEmpty else {
			return
		}
		if editor != nil, !commitEditing() {
			return
		}
		message = nil
		let count = additions.reduce(0) { $0 + $1.added.items.count }
		let edits = additions.map { addition -> WorksheetEdit in
			guard let (category, item) = gridAnchor(addition.axis) else {
				return addition.added.edit
			}
			return replicatingStyles(addition.added.edit, from: item, to: addition.added.items, in: category)
		}
		// The selection stays where it was: the table only grows.
		perform(.sequence(edits), count == 1 ? Strings.actionAddItem : Strings.actionAddItems)
	}

	// MARK: Groups

	/// Groups whose names are selected.
	var selectedGroups: [GroupID] {
		guard let items = selectedItems, items.scope != .cellsOnly else {
			return []
		}
		return items.groups
	}

	var canCreateItemGroup: Bool {
		editor == nil && selectedItems != nil
	}

	/// `Create > Item Group`: groups the selected members and starts naming
	/// the group. With `Automatic group summary` set, the group gets that
	/// summary in the same step.
	func createItemGroup() {
		guard canCreateItemGroup, let items = selectedItems else {
			return
		}
		message = nil
		do {
			let created = try worksheet.createGroup(items: items.items, groups: items.groups, in: items.category)
			var edits = [created.edit]
			if let kind = AutomaticGroupSummary.current(in: settings).kind {
				var grouped = worksheet
				grouped.apply(created.edit)
				if let summary = try? grouped.addGroupSummary(kind, to: created.group, in: items.category) {
					edits.append(summary.edit)
				}
			}
			perform(.sequence(edits), Strings.actionGroupItems)
			let layout = layout
			let occurrence = layout.groupHeader(created.group, in: items.category, entry: items.occurrence)?.start
				?? layout.firstOccurrence(of: created.group, in: items.category) ?? 0
			let category = worksheet.category(items.category)!
			select(.items(ItemSelection(category: category, group: created.group, occurrence: occurrence)), reveal: true)
			editor = EditorState(target: .group(items.category, created.group, occurrence: occurrence), text: category.group(created.group)!.name, replacing: false, selectsAll: true)
		} catch {
			refuse(error)
		}
	}

	var canUngroup: Bool {
		editor == nil && !selectedGroups.isEmpty
	}

	/// `Ungroup Items`: the selected groups go, their members stay selected.
	func ungroupItems() {
		guard editor == nil, let items = selectedItems else {
			return
		}
		message = nil
		guard !selectedGroups.isEmpty else {
			message = StatusMessage(kind: .refused, text: Strings.selectGroupFirst)
			messageRevision = document.revision
			return
		}
		do {
			perform(try worksheet.ungroup(Set(selectedGroups), in: items.category), Strings.actionUngroupItems)
			var kept = items
			kept.groups = []
			kept.activeGroup = nil
			select(.items(kept))
		} catch {
			refuse(error)
		}
	}

	/// The one group a group command acts on: the active group name.
	private var targetGroup: (category: CategoryID, group: GroupID)? {
		guard let items = selectedItems, items.scope != .cellsOnly, let group = items.activeGroup else {
			return nil
		}
		return (items.category, group)
	}

	var canAddGroupSummary: Bool {
		guard editor == nil, let (category, group) = targetGroup else {
			return false
		}
		return worksheet.category(category)?.group(group)?.summary == nil
	}

	/// `Add Group Summary…`: opens the sheet for the selected group, or says
	/// why it cannot.
	func requestGroupSummary() {
		guard editor == nil else {
			return
		}
		message = nil
		guard let (category, group) = targetGroup else {
			message = StatusMessage(kind: .refused, text: Strings.selectGroupFirst)
			messageRevision = document.revision
			return
		}
		guard worksheet.category(category)?.group(group)?.summary == nil else {
			refuse(OperationError.hasSummary)
			return
		}
		groupSummaryRequest = GroupSummaryRequest(category: category, group: group)
	}

	/// Adds the summary chosen in the sheet.
	func addGroupSummary(_ kind: SummaryKind, to request: GroupSummaryRequest) {
		groupSummaryRequest = nil
		message = nil
		do {
			let added = try worksheet.addGroupSummary(kind, to: request.group, in: request.category)
			perform(added.edit, Strings.actionAddGroupSummary)
		} catch {
			refuse(error)
		}
	}

	var canCollapseGroup: Bool {
		guard editor == nil, let category = selectedItems?.category else {
			return false
		}
		let collapsed = worksheet.view(viewID)!.collapsed
		return selectedGroups.contains { !collapsed.contains($0) && worksheet.category(category)?.group($0)?.summary != nil }
	}

	var canExpandGroup: Bool {
		guard editor == nil else {
			return false
		}
		let collapsed = worksheet.view(viewID)!.collapsed
		return selectedGroups.contains { collapsed.contains($0) }
	}

	/// `Collapse Group` and `Expand Group` for the selected groups in this
	/// view; a group without a summary cannot collapse.
	func setGroupCollapsed(_ collapsed: Bool) {
		guard editor == nil, let items = selectedItems else {
			return
		}
		message = nil
		guard !selectedGroups.isEmpty else {
			message = StatusMessage(kind: .refused, text: Strings.selectGroupFirst)
			messageRevision = document.revision
			return
		}
		do {
			if let edit = try worksheet.setCollapsed(selectedGroups, in: items.category, view: viewID, collapsed: collapsed) {
				perform(edit, collapsed ? Strings.actionCollapseGroup : Strings.actionExpandGroup)
			}
		} catch {
			refuse(error)
		}
	}

	/// Expands one collapsed group, as a double click on its marker does.
	func expandGroup(_ group: GroupID, in category: CategoryID) {
		guard editor == nil else {
			return
		}
		message = nil
		do {
			if let edit = try worksheet.setCollapsed([group], in: category, view: viewID, collapsed: false) {
				perform(edit, Strings.actionExpandGroup)
			}
		} catch {
			refuse(error)
		}
	}

	// MARK: Categories

	/// The menu command is off at the category limit; Return on a tile
	/// still tries and explains in the status bar.
	var canAddCategory: Bool {
		editor == nil && worksheet.categories.count < Limits.categories
	}

	/// Adds a category next to the selected tile and starts naming it.
	func addCategory() {
		guard canAddCategory else {
			return
		}
		message = nil
		do {
			let added = try worksheet.addCategory(in: viewID, nextTo: selectedCategory)
			perform(added.edit, Strings.actionAddCategory)
			select(.category(added.category))
			editor = EditorState(target: .category(added.category), text: worksheet.category(added.category)!.name, replacing: false, selectsAll: true)
		} catch {
			refuse(error)
		}
	}

	/// The menu command needs a category with one item; Delete on a tile
	/// still tries and explains in the status bar.
	var canDeleteCategory: Bool {
		guard editor == nil, let selectedCategory else {
			return false
		}
		return worksheet.categories.count > 1 && worksheet.category(selectedCategory)!.items.count == 1
	}

	/// Moves a tile; refused when the area is full.
	func moveCategory(_ category: CategoryID, to area: Arrangement.Area, at index: Int) {
		if editor != nil, !commitEditing() {
			return
		}
		message = nil
		do {
			if let edit = try worksheet.moveCategory(category, in: viewID, to: area, at: index) {
				perform(edit, Strings.actionMoveCategory)
			}
		} catch {
			refuse(error)
		}
	}

	/// `Move to Rows`, `Move to Columns`, `Move to Pages`: to the end of the
	/// area.
	func moveCategory(_ category: CategoryID, to area: Arrangement.Area) {
		moveCategory(category, to: area, at: view.arrangement[area].count)
	}

	/// `Move Earlier` (outwards) and `Move Later` (inwards) within the area.
	func moveCategory(_ category: CategoryID, later: Bool) {
		guard let (area, index) = view.arrangement.area(of: category) else {
			return
		}
		moveCategory(category, to: area, at: later ? index + 2 : index - 1)
	}

	func canMoveCategory(_ category: CategoryID, later: Bool) -> Bool {
		guard let (area, index) = view.arrangement.area(of: category) else {
			return false
		}
		return later ? index + 1 < view.arrangement[area].count : index > 0
	}

	/// Moving into a full area stays available and is refused with a
	/// message saying why.
	func canMoveCategory(_ category: CategoryID, to area: Arrangement.Area) -> Bool {
		view.arrangement.area(of: category)?.area != area
	}

	// MARK: Delete

	/// Deletes the selected items or category, or empties the selected
	/// cells.
	func deleteSelection() {
		guard editor == nil else {
			return
		}
		if !selectedFormulas.isEmpty {
			deleteSelectedFormulas()
			return
		}
		message = nil
		switch resolvedSelection {
		case .cells:
			clearSelectedCells()
		case .items(let items) where items.scope == .cellsOnly:
			clearSelectedCells()
		case .items(let items):
			do {
				let deleted = try worksheet.deleteItems(Set(items.items), in: items.category)
				let name = if items.activeGroup != nil {
					Strings.actionDeleteGroup
				} else {
					items.items.count > 1 ? Strings.actionDeleteItems : Strings.actionDeleteItem
				}
				perform(deleted.edit, name)
				if deleted.dataCellCount > 0 {
					message = StatusMessage(kind: .warning, text: Strings.deletedDataCells(deleted.dataCellCount), offersUndo: true)
					messageRevision = document.revision
				}
			} catch {
				refuse(error)
			}
		case .category(let category):
			do {
				perform(try worksheet.deleteCategory(category), Strings.actionDeleteCategory)
			} catch {
				refuse(error)
			}
		}
	}

	/// Empties every covered cell holding data: on the pages a cell selection
	/// spans, on every page for an item selection.
	private func clearSelectedCells() {
		let coverage = SelectionCoverage(selection: resolvedSelection, layout: layout, worksheet: worksheet)
		var changes: [CellKey: CellValue?] = [:]
		for key in worksheet.cells.values.keys where coverage.covers(key) {
			changes[key] = .some(nil)
		}
		if let edit = worksheet.setCells(changes) {
			perform(edit, Strings.actionClear)
		}
	}

	// MARK: Messages

	func refuse(_ error: any Error) {
		let text: LocalizedStringResource
		switch error {
		case NameError.inUse(let name), OperationError.name(.inUse(let name)):
			text = Strings.nameInUse(name)
		case NameError.empty, OperationError.name(.empty):
			text = Strings.nameEmpty
		case NameError.lineBreak, OperationError.name(.lineBreak):
			text = Strings.nameLineBreak
		case OperationError.lastItem:
			text = Strings.lastItem
		case OperationError.categoryLimit:
			text = Strings.categoryLimit(Limits.categories)
		case OperationError.areaFull:
			text = Strings.areaFull(Limits.categoriesPerArea)
		case OperationError.lastCategory:
			text = Strings.lastCategory
		case OperationError.categoryHasItems:
			text = Strings.categoryHasItems
		case OperationError.notNeighbours:
			text = Strings.groupNotNeighbours
		case OperationError.groupDepth:
			text = Strings.groupDepth(Limits.groupDepth)
		case OperationError.summaryInGroup:
			text = Strings.summaryInGroup
		case OperationError.noSummary:
			text = Strings.collapseNeedsSummary
		case OperationError.hasSummary:
			text = Strings.groupHasSummary
		case ViewOperationError.name(.inUse(let name)):
			text = Strings.nameInUse(name)
		case ViewOperationError.name(.empty):
			text = Strings.nameEmpty
		case ViewOperationError.name(.lineBreak):
			text = Strings.nameLineBreak
		case ViewOperationError.worksheetNameInUse(let name):
			text = Strings.worksheetNameInUse(name)
		case ViewOperationError.viewNameInUse(let name):
			text = Strings.viewNameInUse(name)
		case ViewOperationError.partNameInUse(let name):
			text = Strings.partNameInUse(name)
		case ViewOperationError.lastWorksheet:
			text = Strings.lastWorksheet
		case ViewOperationError.hidesEverything:
			text = Strings.hidesEverything
		case ViewOperationError.viewLimit:
			text = Strings.viewLimit(ViewLimits.views)
		case DataFillError.notANumber(let field):
			text = switch field {
			case .start: Strings.fillStartInvalid
			case .step: Strings.fillStepInvalid
			case .end: Strings.fillEndInvalid
			}
		case DataFillError.timeNeedsTimeStep:
			text = Strings.fillTimeNeedsTimeStep
		case DataFillError.timesInNames:
			text = Strings.fillTimesInNames
		case DataFillError.noProgress:
			text = Strings.fillNoProgress
		case PasteError.itemsNeeded:
			text = Strings.pasteNeedsItems
		default:
			return
		}
		message = StatusMessage(kind: .refused, text: text)
		messageRevision = document.revision
	}

	func requestFormulaReveal(_ line: FormulaID) {
		requestGeneration += 1
		formulaRevealRequest = (line, requestGeneration)
	}

	func performEdit(_ edit: WorksheetEdit, _ actionName: LocalizedStringResource) {
		perform(edit, actionName)
	}

	/// A message describes the last action; any later change of the document,
	/// including Undo and Redo from the menu, makes it stale. Undo can also
	/// take away the worksheet shown.
	func documentDidChange() {
		if message != nil, document.revision != messageRevision {
			message = nil
		}
		if document.model.worksheet(worksheetID) == nil, let first = document.model.worksheets.first {
			// What was typed belonged to the worksheet that is gone.
			formulaEditor = nil
			editor = nil
			showView(first.views[0].id, of: first.id)
		}
		// Undo, or another window, took away the presentation shown: the
		// window shows its view again.
		if let shown = presentation.presentationID, document.model.presentation(shown) == nil {
			presentation.show(nil)
			document.window(windowID, shows: viewID, of: worksheetID)
		}
	}

	func clearMessage() {
		message = nil
	}

	func undoFromMessage() {
		message = nil
		document.undoManager?.undo()
	}
}
