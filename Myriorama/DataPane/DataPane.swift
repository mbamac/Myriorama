// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import MyrioramaCore
import MyrioramaDrawing
import SwiftUI

/// The data pane: category tiles, item names and cells of one view.
struct DataPane: View {
	let worksheet: Worksheet
	let view: SheetView
	let layout: ViewLayout
	let revision: Int
	@Bindable var session: WorksheetSession

	@Environment(\.locale) private var locale
	@FocusState private var gridFocused: Bool
	@State private var scrollPosition = ScrollPosition()
	@State private var scroll = GridScrollState()
	@State private var textCache = DisplayTextCache()
	@State private var tileGeometry = TileGeometry()
	@State private var tileDrag: TileDrag?
	@State private var gridAddUnderPointer: GridAddDirection?
	@State private var cellPointer = CellPointer()
	@GestureState private var gridDragging = false
	@SceneStorage("gridScrollX") private var storedScrollX = 0.0
	@SceneStorage("gridScrollY") private var storedScrollY = 0.0

	/// The function key F2, which starts editing the selection.
	private static let f2Key = KeyEquivalent(Character(UnicodeScalar(0xF705)!))

	/// Items added by dragging take the size of the last ones when they
	/// take their styles; the grid past the cells shows that size.
	private var gridMetrics: GridMetrics {
		var metrics = GridMetrics(layout: layout, settings: view.settings, styles: worksheet.styleSet(for: view))
		if session.replicatesStyles {
			if metrics.rowCount > 0 {
				metrics.pastRowHeight = metrics.rowHeight(metrics.rowCount - 1)
			}
			if metrics.columnCount > 0 {
				metrics.pastColumnWidth = metrics.columnWidth(metrics.columnCount - 1)
			}
		}
		return metrics
	}

	var body: some View {
		let metrics = gridMetrics
		let selection = session.resolvedSelection
		let coverage = SelectionCoverage(selection: selection, layout: layout, worksheet: worksheet)
		VStack(spacing: 0) {
			if metrics.showsTiles {
				HStack(spacing: 0) {
					// The page area grows with its tiles and covers at least the
					// corner above the row names.
					tiles(.pages, minWidth: metrics.rowHeaderWidth)
						.fixedSize(horizontal: true, vertical: false)
					// Marks where the page area ends: a tile dropped past it goes
					// to the column area.
					Rectangle()
						.fill(GridStyle.areaDivider)
						.frame(width: 1)
						.padding(.vertical, 3)
						.accessibilityHidden(true)
					tiles(.columns)
				}
				.frame(height: GridMetrics.tileStripHeight)
			}
			HStack(spacing: 0) {
				selectAllBox
					.frame(width: metrics.rowHeaderWidth)
				header(.columns, metrics: metrics, selection: selection, coverage: coverage)
			}
			.frame(height: metrics.columnHeaderHeight)
			HStack(spacing: 0) {
				header(.rows, metrics: metrics, selection: selection, coverage: coverage)
					.frame(width: metrics.rowHeaderWidth)
				cellArea(metrics: metrics, selection: selection, coverage: coverage)
			}
			if metrics.showsTiles {
				HStack(spacing: 0) {
					tiles(.rows)
						.frame(width: max(metrics.rowHeaderWidth, 160))
					Spacer(minLength: 0)
				}
				.frame(height: GridMetrics.tileStripHeight)
			}
		}
		// A name field belongs to the grid's selection, so it keeps it active.
		.environment(\.selectionEmphasized, gridFocused || session.editor != nil)
		.coordinateSpace(.named(TileStrip.coordinateSpace))
		.overlay(alignment: .topLeading) {
			if session.editor != nil {
				EditorOverlay(session: session, layout: layout, metrics: metrics, scroll: scroll)
			}
		}
		.overlay(alignment: .topLeading) {
			if let removal = session.gridRemoval {
				GridRemoveOverlay(removal: removal, metrics: metrics, scroll: scroll)
			} else if let preview = session.gridPreview {
				GridAddOverlay(rows: preview.rowNames.count, columns: preview.columnNames.count, metrics: metrics, scroll: scroll)
			}
		}
		.overlay(alignment: .topLeading) {
			if let tileDrag {
				dragFeedback(tileDrag)
			}
		}
		// While a formula is typed, clicks point at names and cells; taking
		// the keyboard from the formula field would end its editing.
		.focusable(session.formulaEditor == nil)
		.focused($gridFocused)
		.focusEffectDisabled()
		// Held keys arrive as repeats: arrows keep moving, Delete keeps
		// deleting, typed characters keep coming.
		.onKeyPress(phases: [.down, .repeat]) { press in
			handle(press) ? .handled : .ignored
		}
		.clipboardCommands(session)
		.onAppear {
			gridFocused = true
			scrollPosition.scrollTo(point: CGPoint(x: storedScrollX, y: storedScrollY))
		}
		.onChange(of: session.editor == nil) { _, closed in
			if closed, session.formulaEditor == nil {
				gridFocused = true
			}
		}
		.onChange(of: session.gridFocusRequest) {
			gridFocused = session.gridTakesFocus
		}
		.onChange(of: session.revealRequest?.generation) {
			if let target = session.revealRequest?.target {
				reveal(target, metrics: metrics)
			}
		}
		.onChange(of: session.pageScrollRequest?.generation) {
			if let request = session.pageScrollRequest {
				scrollByPage(dx: request.dx, dy: request.dy, metrics: metrics)
			}
		}
	}

	// MARK: Parts

	private func tiles(_ area: Arrangement.Area, minWidth: CGFloat = 0) -> some View {
		TileStrip(
			area: area, worksheet: worksheet, categories: view.arrangement[area], layout: layout, session: session,
			geometry: tileGeometry, drag: $tileDrag,
			onDrop: { category, location in
				if let target = tileGeometry.target(at: location, dragging: category, arrangement: view.arrangement) {
					session.moveCategory(category, to: target.area, at: target.index)
				}
				gridFocused = session.gridTakesFocus
			},
			onFocusGrid: { gridFocused = session.gridTakesFocus },
			minWidth: minWidth
		)
	}

	/// The dragged tile follows the pointer; a line shows where it lands.
	@ViewBuilder
	private func dragFeedback(_ drag: TileDrag) -> some View {
		if let target = tileGeometry.target(at: drag.location, dragging: drag.category, arrangement: view.arrangement) {
			Rectangle()
				.fill(GridStyle.accentLine)
				.frame(width: target.indicator.width, height: target.indicator.height)
				.offset(x: target.indicator.minX, y: target.indicator.minY)
				.allowsHitTesting(false)
		}
		Text(verbatim: worksheet.category(drag.category)?.name ?? "")
			.font(GridMetrics.font)
			.padding(.horizontal, GridMetrics.tilePadding)
			.padding(.vertical, 2)
			.background(GridStyle.tileFill, in: RoundedRectangle(cornerRadius: 4))
			.fixedSize()
			.offset(x: drag.location.x + 8, y: drag.location.y - 8)
			.allowsHitTesting(false)
			.accessibilityHidden(true)
	}

	private var selectAllBox: some View {
		Rectangle()
			.fill(GridStyle.headerFill)
			.contentShape(Rectangle())
			.onTapGesture {
				// Nothing to point at here: the click ends a formula as
				// Return does.
				if session.formulaEditor != nil {
					session.commitFormula()
					return
				}
				session.selectAllCells()
				gridFocused = session.gridTakesFocus
			}
			.accessibilityElement()
			.accessibilityLabel(Text(Strings.selectAllBox))
			.accessibilityAddTraits(.isButton)
			.accessibilityIdentifier("selectAll")
			.accessibilityAction {
				session.selectAllCells()
			}
	}

	private func header(_ axis: ViewLayout.Axis, metrics: GridMetrics, selection: Selection, coverage: SelectionCoverage) -> some View {
		HeaderStrip(
			axis: axis, worksheet: worksheet, layout: layout, metrics: metrics, styles: worksheet.styleSet(for: view), selection: selection, coverage: coverage,
			preview: axis == .rows ? session.gridPreview?.rowNames ?? [] : session.gridPreview?.columnNames ?? [],
			revision: revision, scroll: scroll,
			onSelect: { category, member, occurrence, modifiers in
				session.clickMember(member, of: category, occurrence: occurrence, modifiers: modifiers)
				gridFocused = session.gridTakesFocus
			},
			onEdit: { session.beginEditing() },
			session: session
		)
	}

	/// Cells of the formula selected in the formula pane.
	private var marking: CellMarking? {
		guard let formula = session.formulaMarkingCells else {
			return nil
		}
		let calculation = session.calculation
		let worksheet = worksheet
		return CellMarking(formula: formula) { calculation.mark(of: $0, in: worksheet, for: formula) }
	}

	private func cellArea(metrics: GridMetrics, selection: Selection, coverage: SelectionCoverage) -> some View {
		let size = metrics.scrollContentSize(viewport: scroll.viewport)
		return ZStack(alignment: .topLeading) {
			CellCanvas(worksheet: worksheet, results: session.calculation.results(of: worksheet.id), layout: layout, metrics: metrics, selection: selection, coverage: coverage, marking: marking, scroll: scroll, locale: locale, textCache: textCache, styles: worksheet.styleSet(for: view))
			if view.settings.pageBreaks {
				PageBreakLines(breaks: ViewPrint.screenBreaks(worksheet: worksheet, view: view, fallbackPaper: session.paper), metrics: metrics, scroll: scroll)
			}
			ScrollView([.horizontal, .vertical]) {
				ZStack(alignment: .topLeading) {
					Color.clear
						.contentShape(Rectangle())
						.gesture(SpatialTapGesture(count: 2).onEnded { tap in
							if let (row, column) = cell(at: tap.location, metrics: metrics) {
								session.clickCell(row: row, column: column, modifiers: [])
								if session.editor == nil, session.formulaEditor == nil {
									session.beginEditing()
								}
							}
						})
						.simultaneousGesture(SpatialTapGesture(count: 1).onEnded { tap in
							if let (row, column) = cell(at: tap.location, metrics: metrics) {
								session.clickCell(row: row, column: column, modifiers: .current)
							} else if session.formulaEditor != nil {
								// Past the cells there is nothing to point at:
								// the click ends the formula as Return does.
								session.commitFormula()
							}
							// A click past the cells keeps the selection but
							// gives the grid the keyboard.
							gridFocused = session.gridTakesFocus
						})
						.simultaneousGesture(DragGesture(minimumDistance: 4).updating($gridDragging) { _, dragging, _ in
							dragging = true
						}.onChanged { drag in
							gridDragChanged(drag, metrics: metrics)
						}.onEnded { drag in
							gridDragEnded(drag, metrics: metrics)
						})
						// A drag the system cancels never ends; its preview goes.
						.onChange(of: gridDragging) { _, dragging in
							if !dragging {
								session.cancelGridAdd()
							}
						}
						.onContinuousHover { phase in
							// The last position is kept after the pointer leaves
							// for the context menu.
							if case .active(let point) = phase {
								cellPointer.location = point
							}
							let direction: GridAddDirection? = if case .active(let point) = phase { gridAddDirection(at: point, metrics: metrics) } else { nil }
							if direction != gridAddUnderPointer {
								gridAddUnderPointer = direction
								session.hint = direction != nil ? Strings.dragToAddItems : nil
							}
						}
						.onSecondaryClick { point in
							cellPointer.location = point
						}
						.pointerStyle(gridAddUnderPointer?.pointerStyle)
						.contextMenu {
							if session.formulaEditor == nil {
								CellMenu(session: session) {
									selectForMenu(coverage: coverage, metrics: metrics)
								} canCreateChart: {
									canCreateChartForMenu(coverage: coverage, metrics: metrics)
								}
							}
						}
						.accessibilityHidden(true)
					CellAccessibilityLayer(
						worksheet: worksheet, results: session.calculation.results(of: worksheet.id), layout: layout, metrics: metrics, selection: selection, coverage: coverage, marking: marking, revision: revision, locale: locale, styles: worksheet.styleSet(for: view), scroll: scroll,
						onSelect: { key in
							session.select(.cell(key))
							gridFocused = session.gridTakesFocus
						},
						onEdit: { _ in
							session.beginEditing()
						}
					)
						.allowsHitTesting(false)
				}
				.frame(width: size.width, height: size.height)
				.accessibilityElement(children: .contain)
			}
			// The scroll area is what VoiceOver names; the group inside stays
			// unnamed so the grid is not announced twice.
			.accessibilityLabel(Text(Strings.dataGrid))
			.scrollPosition($scrollPosition)
			.onScrollGeometryChange(for: ScrollGeometry.self, of: { $0 }) { _, geometry in
				scroll.offset = geometry.contentOffset
				scroll.viewport = geometry.containerSize
			}
			.onScrollPhaseChange { _, phase in
				scroll.isScrolling = phase.isScrolling
				if phase == .idle {
					storedScrollX = scroll.offset.x
					storedScrollY = scroll.offset.y
				}
			}
		}
		.clipped()
	}

	/// Before a context menu command: a cell under the pointer outside the
	/// selection becomes the selection. Returns whether the pointer was over
	/// a cell.
	private func selectForMenu(coverage: SelectionCoverage, metrics: GridMetrics) -> Bool {
		guard let point = cellPointer.location, let (row, column) = cell(at: point, metrics: metrics) else {
			return false
		}
		if !coverage.coversCell(row: row, column: column) {
			session.clickCell(row: row, column: column, modifiers: [])
		}
		gridFocused = session.gridTakesFocus
		return true
	}

	/// Whether `Chart` in the menu has something to chart: the selection,
	/// or the single cell the menu selects when the pointer is outside it.
	private func canCreateChartForMenu(coverage: SelectionCoverage, metrics: GridMetrics) -> Bool {
		if let point = cellPointer.location, let (row, column) = cell(at: point, metrics: metrics), !coverage.coversCell(row: row, column: column) {
			return session.canCreateHotview
		}
		return session.canCreateChart
	}

	private func cell(at location: CGPoint, metrics: GridMetrics) -> (row: Int, column: Int)? {
		guard let row = metrics.row(at: location.y), let column = metrics.column(at: location.x) else {
			return nil
		}
		return (row, column)
	}

	// MARK: Dragging over cells and the worksheet grid

	/// The first row of the worksheet grid below the last row and its first
	/// column past the last column: dragging from there adds items. Farther
	/// out the grid only shows where new items would go.
	private func gridAddDirection(at point: CGPoint, metrics: GridMetrics) -> GridAddDirection? {
		guard session.formulaEditor == nil else {
			return nil
		}
		let cells = metrics.contentSize
		// The corner where both strips meet is only one row high; around it a
		// larger patch past the cells takes both directions, so it is easy
		// to hit.
		if !layout.isRowAreaEmpty, !layout.isColumnAreaEmpty, point.x >= cells.width || point.y >= cells.height,
			(cells.width - Self.cornerReach.width..<cells.width + metrics.pastColumnWidth).contains(point.x),
			(cells.height - Self.cornerReach.height..<cells.height + Self.cornerReach.height).contains(point.y)
		{
			return .both
		}
		guard point.x >= 0, point.y >= 0, point.x < cells.width + metrics.pastColumnWidth, point.y < cells.height + metrics.pastRowHeight else {
			return nil
		}
		let belowRows = !layout.isRowAreaEmpty && point.y >= cells.height
		let pastColumns = !layout.isColumnAreaEmpty && point.x >= cells.width
		switch (belowRows, pastColumns) {
		case (true, true):
			return .both
		case (true, false):
			return .rows
		case (false, true):
			return .columns
		case (false, false):
			return nil
		}
	}

	/// How far the corner patch reaches into the strips along the cells,
	/// and above and below the bottom edge of the cells.
	private static let cornerReach = CGSize(width: 8, height: 8)

	private func isWorksheetGrid(_ point: CGPoint, metrics: GridMetrics) -> Bool {
		gridAddDirection(at: point, metrics: metrics) != nil
	}

	/// New rows and columns reached by a drag in the worksheet grid.
	private func gridAddCounts(_ location: CGPoint, metrics: GridMetrics) -> (rows: Int, columns: Int) {
		let cells = metrics.contentSize
		let rows = location.y > cells.height ? Int(((location.y - cells.height) / metrics.pastRowHeight).rounded(.up)) : 0
		let columns = location.x > cells.width ? Int(((location.x - cells.width) / metrics.pastColumnWidth).rounded(.up)) : 0
		return (layout.isRowAreaEmpty ? 0 : rows, layout.isColumnAreaEmpty ? 0 : columns)
	}

	/// Rows and columns at the end of the cells that a drag from the
	/// worksheet grid back into the cells passes. The edge of the cells goes
	/// to the boundary nearest the pointer, so a row goes once the pointer
	/// passes its middle, as the edge follows the pointer when adding. The
	/// session removes only empty ones.
	private func gridRemoveCounts(_ drag: DragGesture.Value, metrics: GridMetrics) -> (rows: Int, columns: Int) {
		// A drag from below the cells removes rows, one from past them
		// columns, one from the corner both.
		let direction = gridAddDirection(at: drag.startLocation, metrics: metrics)
		let location = drag.location
		let cells = metrics.contentSize
		var rows = 0
		if direction == .rows || direction == .both, !layout.isRowAreaEmpty, location.y < cells.height {
			// Lines of names in the outline layout have no row; the row
			// above them counts.
			let y = max(location.y, 0)
			let row = metrics.row(at: y) ?? (0..<metrics.rowCount).last { metrics.rowTop($0) <= y } ?? 0
			let kept = y < metrics.rowTop(row) + metrics.rowHeight(row) / 2 ? row : row + 1
			rows = metrics.rowCount - kept
		}
		var columns = 0
		if direction == .columns || direction == .both, !layout.isColumnAreaEmpty, location.x < cells.width {
			let x = max(location.x, 0)
			let column = metrics.column(at: x) ?? 0
			let kept = x < metrics.columnLeft(column) + metrics.columnWidth(column) / 2 ? column : column + 1
			columns = metrics.columnCount - kept
		}
		return (rows, columns)
	}

	/// A drag that starts on cells selects a rectangle; one that starts in
	/// the worksheet grid shows the items it would add, or back into the
	/// cells the empty ones it would remove.
	private func gridDragChanged(_ drag: DragGesture.Value, metrics: GridMetrics) {
		if isWorksheetGrid(drag.startLocation, metrics: metrics) {
			let removed = gridRemoveCounts(drag, metrics: metrics)
			if removed.rows > 0 || removed.columns > 0 {
				session.previewGridRemove(rows: removed.rows, columns: removed.columns)
			} else {
				session.cancelGridAdd()
				let counts = gridAddCounts(drag.location, metrics: metrics)
				session.previewGridAdd(rows: counts.rows, columns: counts.columns)
			}
		} else if let start = cell(at: drag.startLocation, metrics: metrics) {
			let cells = metrics.contentSize
			let clamped = CGPoint(x: min(max(drag.location.x, 0), cells.width - 1), y: min(max(drag.location.y, 0), cells.height - 1))
			if let end = cell(at: clamped, metrics: metrics) {
				session.dragCells(from: start, to: end, modifiers: .current)
			}
		}
	}

	private func gridDragEnded(_ drag: DragGesture.Value, metrics: GridMetrics) {
		if isWorksheetGrid(drag.startLocation, metrics: metrics) {
			let removed = gridRemoveCounts(drag, metrics: metrics)
			if removed.rows > 0 || removed.columns > 0 {
				session.commitGridRemove(rows: removed.rows, columns: removed.columns)
			} else {
				let counts = gridAddCounts(drag.location, metrics: metrics)
				session.commitGridAdd(rows: counts.rows, columns: counts.columns)
			}
		}
		gridFocused = session.gridTakesFocus
	}

	// MARK: Keyboard

	private func handle(_ press: KeyPress) -> Bool {
		if session.sortKeyPicking != nil, press.key == .escape {
			session.cancelSortKeyPicking()
			return true
		}
		if session.formulaEditor != nil, !session.formulaFieldFocused {
			// Keys that reach the grid while a formula is typed belong to it.
			switch press.key {
			case .return:
				session.commitFormula()
			case .escape:
				session.cancelFormula()
			default:
				guard Self.isTypedText(press) else {
					return false
				}
				session.typeIntoFormula(press.characters)
			}
			return true
		}
		if let editor = session.editor {
			// Keys of the editor's field pass through here too. The field
			// handles them itself: Option characters, dead keys and input
			// methods compose text only there.
			guard !session.editorFieldFocused else {
				return false
			}
			return handleBeforeEditorFocus(press, editor: editor)
		}
		let shift = press.modifiers.contains(.shift)
		let command = press.modifiers.contains(.command)
		let option = press.modifiers.contains(.option)
		switch press.key {
		case .leftArrow where command && option:
			session.stepPage(forward: false, extending: shift)
		case .rightArrow where command && option:
			session.stepPage(forward: true, extending: shift)
		case .upArrow where command:
			session.jump(.edge(.up))
		case .downArrow where command:
			session.jump(.edge(.down))
		case .leftArrow where command:
			session.jump(.edge(.left))
		case .rightArrow where command:
			session.jump(.edge(.right))
		case .upArrow:
			session.move(.up, extending: shift)
		case .downArrow:
			session.move(.down, extending: shift)
		case .leftArrow:
			session.move(.left, extending: shift)
		case .rightArrow:
			session.move(.right, extending: shift)
		case .tab:
			session.move(shift ? .left : .right)
		case .home:
			session.jump(.first, extending: shift)
		case .end:
			session.jump(.last, extending: shift)
		case .pageUp:
			session.scrollPage(horizontal: option, forward: false)
		case .pageDown:
			session.scrollPage(horizontal: option, forward: true)
		case .return:
			// A held Return would add item after item.
			guard press.phase != .repeat else {
				return false
			}
			if session.selectedCategory != nil {
				session.addCategory()
			} else if session.canAddItem {
				session.addItem(before: shift)
			} else {
				return false
			}
		// The Backspace key of a Mac keyboard arrives as U+007F, not as
		// `KeyEquivalent.delete` (U+0008).
		case .delete, .deleteForward, KeyEquivalent("\u{7F}"):
			session.deleteSelection()
		case Self.f2Key:
			session.beginEditing()
		case KeyEquivalent("a") where command && !option && !shift:
			session.selectAll()
		default:
			guard Self.isTypedText(press) else {
				return false
			}
			// `=` and `+` start a formula for the selection. Compared as
			// typed characters: `+` needs Shift on many keyboards.
			if press.characters == "=" || press.characters == "+" {
				session.beginFormulaFromSelection()
			} else {
				session.beginEditing(replacingWith: press.characters)
			}
		}
		return true
	}

	/// Keys reaching the grid while the editor is open but its text field has
	/// not taken focus yet. Without this, fast typing loses characters after
	/// the first one.
	private func handleBeforeEditorFocus(_ press: KeyPress, editor: EditorState) -> Bool {
		switch press.key {
		case .return:
			session.commitEditing()
		case .escape:
			session.cancelEditing()
		default:
			guard Self.isTypedText(press) else {
				return false
			}
			var editor = editor
			editor.text = editor.selectsAll ? press.characters : editor.text + press.characters
			editor.selectsAll = false
			editor.generation += 1
			session.editor = editor
		}
		return true
	}

	/// Characters that start or continue an entry, as opposed to commands and
	/// function keys.
	static func isTypedText(_ press: KeyPress) -> Bool {
		guard press.modifiers.isDisjoint(with: [.command, .control]), let character = press.characters.first else {
			return false
		}
		let isFunctionKey = character.unicodeScalars.first.map { (0xF700...0xF8FF).contains($0.value) } ?? false
		return !character.isNewline && !isFunctionKey
			&& character.unicodeScalars.allSatisfy { !CharacterSet.controlCharacters.contains($0) }
	}

	// MARK: Scrolling

	/// Scrolls the least needed to show the selection after keyboard moves.
	private func reveal(_ target: Selection, metrics: GridMetrics) {
		let offset = scroll.offset
		let viewport = scroll.viewport
		var rect: CGRect?
		switch target {
		case .cells(let active, _):
			if let (row, column) = layout.position(of: active) {
				rect = metrics.cellRect(row: row, column: column)
			}
		case .items(let items):
			if let (axis, level) = layout.level(of: items.category) {
				let start = layout.headerStart(axis, level: level, entry: items.occurrence)
				switch axis {
				case .columns:
					rect = CGRect(x: metrics.columnLeft(start), y: offset.y, width: metrics.columnWidth(start), height: 0)
				case .rows:
					rect = CGRect(x: offset.x, y: metrics.rowTop(start), width: 0, height: metrics.rowHeight(start))
				}
			}
		case .category:
			break
		}
		guard let rect, viewport.width > 0, viewport.height > 0 else {
			return
		}
		var point = offset
		if rect.minX < point.x {
			point.x = rect.minX
		} else if rect.maxX > point.x + viewport.width {
			point.x = rect.maxX - viewport.width
		}
		if rect.minY < point.y {
			point.y = rect.minY
		} else if rect.maxY > point.y + viewport.height {
			point.y = rect.maxY - viewport.height
		}
		if point != offset {
			scrollPosition.scrollTo(point: point)
		}
	}

	/// Page Up and Page Down: by the height of the pane, with Option by its
	/// width.
	private func scrollByPage(dx: Int, dy: Int, metrics: GridMetrics) {
		let content = metrics.scrollContentSize(viewport: scroll.viewport)
		let viewport = scroll.viewport
		var point = scroll.offset
		point.x = min(max(point.x + CGFloat(dx) * viewport.width, 0), max(content.width - viewport.width, 0))
		point.y = min(max(point.y + CGFloat(dy) * viewport.height, 0), max(content.height - viewport.height, 0))
		scrollPosition.scrollTo(point: point)
	}
}

/// Where a drag from under the pointer would add items; the pointer shows
/// the direction the table grows.
enum GridAddDirection {
	case rows
	case columns
	case both

	var pointerStyle: PointerStyle {
		switch self {
		case .rows:
			.rowResize
		case .columns:
			.columnResize
		case .both:
			.frameResize(position: .bottomTrailing)
		}
	}
}

/// The pointer over the cells, outside observation: moving the pointer
/// does not redraw the data pane.
final class CellPointer {
	var location: CGPoint?
}

/// Commands of the cells, for their context menu. `prepare` selects the
/// cell under the pointer when it is outside the selection and returns
/// `false` when the pointer is over no cell; `canCreateChart` answers for
/// the selection `prepare` would make.
struct CellMenu: View {
	let session: WorksheetSession
	let prepare: () -> Bool
	let canCreateChart: () -> Bool

	var body: some View {
		Button {
			if prepare() {
				session.cut()
			}
		} label: {
			Text(Strings.menuCut)
		}
		Button {
			if prepare() {
				session.copy()
			}
		} label: {
			Text(Strings.menuCopy)
		}
		Button {
			if prepare() {
				session.paste()
			}
		} label: {
			Text(Strings.menuPaste)
		}
		.disabled(!session.pasteboard.hasPastableContent)
		Button {
			if prepare(), session.canPasteSpecial {
				session.pasteSpecialRequested = true
			}
		} label: {
			Text(Strings.pasteSpecialCommand)
		}
		.disabled(!session.pasteboard.hasPastableContent)
		Button {
			if prepare(), session.canClear {
				session.clearRequested = true
			}
		} label: {
			Text(Strings.clearCommand)
		}
		Divider()
		Button {
			if prepare() {
				session.beginFormulaFromSelection()
			}
		} label: {
			Text(Strings.menuNewFormula)
		}
		Button {
			if prepare() {
				session.mark()
			}
		} label: {
			Text(Strings.markFormulas)
		}
		Button {
			if prepare() {
				session.hideItems()
			}
		} label: {
			Text(Strings.hideItems)
		}
		Button {
			if prepare() {
				session.requestChart()
			}
		} label: {
			Text(Strings.createChart)
		}
		.disabled(!canCreateChart())
		Divider()
		Menu {
			NumberFormatMenuItems(session: session, prepare: prepare)
		} label: {
			Text(Strings.numberFormatMenu)
		}
	}
}
