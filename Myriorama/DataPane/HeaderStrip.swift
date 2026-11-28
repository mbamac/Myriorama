// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import MyrioramaCore
import MyrioramaDrawing
import SwiftUI

/// Item names of the row or column area, one level per category, outermost
/// first; an outer name covers the names inside it. The names are drawn, so
/// a scrolled frame costs one drawing instead of laying out a view per name;
/// clicks are found by position, and accessibility elements come from a
/// separate layer that is not rebuilt while scrolling.
struct HeaderStrip: View {
	let axis: ViewLayout.Axis
	let worksheet: Worksheet
	let layout: ViewLayout
	let metrics: GridMetrics
	/// The styles the view shows.
	let styles: StyleSet
	let selection: Selection
	let coverage: SelectionCoverage
	/// Names of items a drag in the worksheet grid would add.
	let preview: [String]
	let revision: Int
	let scroll: GridScrollState
	let onSelect: (CategoryID, Member, Int, ClickModifiers) -> Void
	let onEdit: () -> Void
	/// Runs the commands of the context menu.
	let session: WorksheetSession

	/// Pointer and drag state, kept outside observation so that moving the
	/// pointer does not redraw the names.
	private final class Tracking {
		/// Last pointer position over the names, from hovering and from the
		/// secondary click itself; the context menu acts on the name under it.
		var pointer: CGPoint?
		var dragStart: CGPoint?
		var dragEntry: Int?
		/// The boundary being dragged to resize, and its size when the drag began.
		var resize: (boundary: Boundary, size: CGFloat)?
		/// Selected item names dragged with Option, to move them.
		var moving = false
	}

	/// A boundary that resizes: the end of an entry (column or row), or of a
	/// band of names.
	enum Boundary: Equatable {
		case entry(Int)
		case band(Int)
	}

	@State private var tracking = Tracking()
	/// Whether the pointer is over a boundary, for the resize cursor.
	@State private var overBoundary: Boundary?
	/// Where the dragged boundary would go, across or along the strip.
	@State private var resizeGuide: CGFloat?
	/// Where moved items would go: the line between two names.
	@State private var moveGuide: CGFloat?
	@Environment(\.selectionEmphasized) private var emphasized
	@Environment(\.colorSchemeContrast) private var contrast

	private var drawing: HeaderDrawing {
		HeaderDrawing(axis: axis, worksheet: worksheet, layout: layout, metrics: metrics, styles: styles, selection: selection, coverage: coverage, preview: preview, emphasized: emphasized, contrast: contrast)
	}

	private func range(offset: CGFloat, length: CGFloat) -> Range<Int> {
		drawing.range(offset: offset, length: length)
	}

	var body: some View {
		let offset = axis == .rows ? scroll.offset.y : scroll.offset.x
		let length = axis == .rows ? scroll.viewport.height : scroll.viewport.width
		let drawing = drawing
		Canvas(opaque: false, rendersAsynchronously: false) { context, size in
			drawing.draw(in: &context, size: size, range: drawing.range(offset: offset, length: length), offset: offset)
		}
		.background(GridStyle.headerFill)
		.contentShape(Rectangle())
		.gesture(SpatialTapGesture(count: 2).onEnded { tap in
			// A double click on an item marker shows its hidden items, on the
			// marker of a collapsed group expands it; markers stand on
			// boundaries, so they go first. Elsewhere on a boundary the size
			// fits the content.
			if let marker = marker(at: tap.location, offset: offset) {
				session.showItems(at: marker, axis: axis)
			} else if let collapsed = collapsedMarker(at: tap.location, offset: offset) {
				session.expandGroup(collapsed.group, in: collapsed.category)
			} else if let boundary = boundary(at: tap.location, offset: offset) {
				fit(boundary)
			} else if hit(tap.location, offset: offset, modifiers: []) {
				onEdit()
			}
		})
		.simultaneousGesture(SpatialTapGesture(count: 1).onEnded { tap in
			_ = hit(tap.location, offset: offset, modifiers: .current)
		})
		.simultaneousGesture(DragGesture(minimumDistance: 1).onChanged { drag in
			if !resizeChanged(drag, offset: offset), drag.translation.width.magnitude + drag.translation.height.magnitude >= 4 {
				dragChanged(drag, offset: offset)
			}
		}.onEnded { drag in
			resizeEnded(drag)
			if tracking.moving {
				moveEnded(drag, offset: offset)
			}
			tracking.dragStart = nil
			tracking.dragEntry = nil
			tracking.moving = false
			moveGuide = nil
		})
		.onContinuousHover { phase in
			// The last position is kept after the pointer leaves for the menu.
			if case .active(let point) = phase {
				tracking.pointer = point
				let boundary = boundary(at: point, offset: offset)
				if boundary != overBoundary {
					overBoundary = boundary
				}
			} else if overBoundary != nil {
				overBoundary = nil
			}
		}
		.onSecondaryClick { point in
			tracking.pointer = point
		}
		#if os(macOS)
		.pointerStyle(overBoundary.map { boundary in
			switch (axis, boundary) {
			case (.columns, .entry), (.rows, .band):
				return .columnResize
			default:
				return .rowResize
			}
		})
		#endif
		.overlay(alignment: .topLeading) {
			if let resizeGuide {
				Rectangle()
					.fill(GridStyle.accentLine)
					.frame(width: guideIsVertical ? 1 : nil, height: guideIsVertical ? nil : 1)
					.frame(maxWidth: guideIsVertical ? nil : .infinity, maxHeight: guideIsVertical ? .infinity : nil, alignment: .topLeading)
					.offset(x: guideIsVertical ? resizeGuide : 0, y: guideIsVertical ? 0 : resizeGuide)
					.allowsHitTesting(false)
			}
		}
		.overlay(alignment: .topLeading) {
			if let moveGuide {
				Rectangle()
					.fill(GridStyle.accentLine)
					.frame(width: axis == .columns ? 2 : nil, height: axis == .columns ? nil : 2)
					.frame(maxWidth: axis == .columns ? nil : .infinity, maxHeight: axis == .columns ? .infinity : nil, alignment: .topLeading)
					.offset(x: axis == .columns ? moveGuide - 1 : 0, y: axis == .columns ? 0 : moveGuide - 1)
					.allowsHitTesting(false)
			}
		}
		.contextMenu {
			HeaderMenu(session: session) { single in
				selectForMenu(offset: offset, single: single)
			} deleteName: {
				deleteNameForMenu(offset: offset)
			}
		}
		.overlay {
			DeferredAccessibility(
				wanted: HeaderAccessibility.Key(range: range(offset: offset, length: length), offset: offset, length: length, selection: selection, revision: revision),
				scroll: scroll
			) { key in
				HeaderAccessibility(axis: axis, worksheet: worksheet, layout: layout, metrics: metrics, coverage: coverage, key: key, onSelect: onSelect, onEdit: onEdit, session: session)
					.equatable()
			}
			.allowsHitTesting(false)
		}
		.clipped()
		.accessibilityElement(children: .contain)
		.accessibilityLabel(Text(axis == .rows ? Strings.rowHeaders : Strings.columnHeaders))
	}

	/// The line of an item marker, in strip coordinates: across the bands
	/// of its level and those inside it, at the boundary where the hidden
	/// items stand. In the outline layout it stands above the names of the
	/// shown item after it.
	private func markerLine(_ marker: ViewLayout.ItemMarker, offset: CGFloat) -> (start: CGPoint, end: CGPoint) {
		HeaderDrawing.markerLine(marker, axis: axis, layout: layout, metrics: metrics, offset: offset)
	}

	private var guideIsVertical: Bool {
		switch (axis, tracking.resize?.boundary) {
		case (.columns, .entry?), (.rows, .band?):
			true
		default:
			false
		}
	}

	/// The boundary under a point of the strip: a band's end across the
	/// strip first, else an entry's end along it.
	private func boundary(at location: CGPoint, offset: CGFloat) -> Boundary? {
		switch axis {
		case .columns:
			if let band = metrics.bandBoundary(.columns, at: location.y) {
				return .band(band)
			}
			return metrics.boundary(.columns, at: location.x + offset).map(Boundary.entry)
		case .rows:
			if let band = metrics.bandBoundary(.rows, at: location.x) {
				return .band(band)
			}
			return metrics.boundary(.rows, at: location.y + offset).map(Boundary.entry)
		}
	}

	private func size(of boundary: Boundary) -> CGFloat {
		switch (axis, boundary) {
		case (.columns, .entry(let entry)):
			metrics.columnWidth(entry)
		case (.rows, .entry(let entry)):
			metrics.rowHeight(entry)
		case (_, .band(let band)):
			metrics.bandEdge(axis, band + 1) - metrics.bandEdge(axis, band)
		}
	}

	/// Start of the dragged boundary's entry or band in strip coordinates.
	private func start(of boundary: Boundary, offset: CGFloat) -> CGFloat {
		switch (axis, boundary) {
		case (.columns, .entry(let entry)):
			metrics.columnLeft(entry) - offset
		case (.rows, .entry(let entry)):
			metrics.rowTop(entry) - offset
		case (_, .band(let band)):
			metrics.bandEdge(axis, band)
		}
	}

	/// Follows a drag that began on a boundary; returns whether it did.
	private func resizeChanged(_ drag: DragGesture.Value, offset: CGFloat) -> Bool {
		if tracking.dragStart != drag.startLocation {
			tracking.resize = boundary(at: drag.startLocation, offset: offset).map { ($0, size(of: $0)) }
			if tracking.resize == nil {
				return false
			}
			tracking.dragStart = drag.startLocation
		}
		guard let (boundary, original) = tracking.resize else {
			return false
		}
		let delta: CGFloat = switch (axis, boundary) {
		case (.columns, .entry), (.rows, .band): drag.translation.width
		default: drag.translation.height
		}
		let size = max(0, original + delta)
		resizeGuide = start(of: boundary, offset: offset) + size
		if case .band = boundary {
			session.showSize(max(size, CGFloat(StyleSet.minimumSize)), axis: guideIsVertical ? .columns : .rows)
		} else {
			session.showSize(size, axis: guideIsVertical ? .columns : .rows)
		}
		return true
	}

	private func resizeEnded(_ drag: DragGesture.Value) {
		defer {
			tracking.resize = nil
			resizeGuide = nil
			session.hint = nil
		}
		guard let (boundary, original) = tracking.resize else {
			return
		}
		let delta: CGFloat = switch (axis, boundary) {
		case (.columns, .entry), (.rows, .band): drag.translation.width
		default: drag.translation.height
		}
		let size = max(0, original + delta)
		switch boundary {
		case .entry(let entry):
			session.resize(axis, entry: entry, to: size)
		case .band(let band):
			if let category = category(ofBand: band) {
				session.resizeBand(of: category, axis: axis, to: max(size, CGFloat(StyleSet.minimumSize)))
			}
		}
	}

	private func category(ofBand band: Int) -> CategoryID? {
		let categories = layout.categories(axis)
		return categories.indices.first { layout.bands(axis, level: $0).contains(band) }.map { categories[$0] }
	}

	/// Double click on a boundary: the size that shows the widest text.
	private func fit(_ boundary: Boundary) {
		switch boundary {
		case .entry(let entry):
			session.fitSize(axis, entry: entry)
		case .band(let band):
			if let category = category(ofBand: band) {
				session.fitBand(of: category, axis: axis)
			}
		}
	}

	/// The collapsed group whose marker, on the leading edge of its summary
	/// item's name, is within a few points of `location`.
	private func collapsedMarker(at location: CGPoint, offset: CGFloat) -> (group: GroupID, category: CategoryID)? {
		guard metrics.showsMarkers, let target = target(at: location, offset: offset), case .item(let item) = target.name.member,
			let category = worksheet.category(target.category), let group = category.item(item)?.group,
			layout.collapsed.contains(group), category.group(group)?.summary == item
		else {
			return nil
		}
		let rect = metrics.headerRect(axis, name: target.name, offset: offset)
		let reach: CGFloat = 4
		switch axis {
		case .rows:
			let line = rect.minY + HeaderDrawing.markerInset(atStart: rect.minY + offset == 0)
			return abs(location.y - line) <= reach ? (group, category.id) : nil
		case .columns:
			let line = rect.minX + HeaderDrawing.markerInset(atStart: rect.minX + offset == 0)
			return abs(location.x - line) <= reach ? (group, category.id) : nil
		}
	}

	/// The item marker within a few points of `location`.
	private func marker(at location: CGPoint, offset: CGFloat) -> ViewLayout.ItemMarker? {
		guard metrics.showsMarkers else {
			return nil
		}
		let reach: CGFloat = 4
		return layout.markers(axis).first { marker in
			let line = markerLine(marker, offset: offset)
			switch axis {
			case .rows:
				return abs(location.y - line.start.y) <= reach && location.x >= line.start.x && location.x <= line.end.x
			case .columns:
				return abs(location.x - line.start.x) <= reach && location.y >= line.start.y && location.y <= line.end.y
			}
		}
	}

	/// The name under a point, with its category.
	private func target(at location: CGPoint, offset: CGFloat) -> (category: CategoryID, name: ViewLayout.HeaderName)? {
		if axis == .rows, let outline = metrics.outline {
			// Each line holds one name: one standing on its own, or the
			// innermost name of a row.
			guard location.x >= 0, let line = metrics.line(at: location.y + offset) else {
				return nil
			}
			let name: ViewLayout.HeaderName?
			switch outline.lines[line] {
			case .heading(let heading):
				name = heading
			case .row(let row):
				name = layout.headerName(.rows, band: layout.bandCount(.rows) - 1, entry: row)
			}
			return name.map { (layout.categories(.rows)[$0.level], $0) }
		}
		let entry: Int?
		switch axis {
		case .rows:
			entry = metrics.row(at: location.y + offset)
		case .columns:
			entry = metrics.column(at: location.x + offset)
		}
		guard let entry, location.x >= 0, location.y >= 0,
			let name = layout.headerName(axis, band: metrics.band(axis, at: location), entry: entry)
		else {
			return nil
		}
		return (layout.categories(axis)[name.level], name)
	}

	/// Selects the name under `location`; returns whether there was one.
	private func hit(_ location: CGPoint, offset: CGFloat, modifiers: ClickModifiers) -> Bool {
		guard let target = target(at: location, offset: offset) else {
			return false
		}
		onSelect(target.category, target.name.member, target.name.start, modifiers)
		return true
	}

	/// Dragging along the names of one band selects the range from the
	/// first name; with Shift it extends the selection as Shift-clicks do.
	private func dragChanged(_ drag: DragGesture.Value, offset: CGFloat) {
		guard let first = target(at: drag.startLocation, offset: offset) else {
			return
		}
		if tracking.dragStart != drag.startLocation {
			// A drag the system cancelled never ended; a new start begins anew.
			tracking.dragStart = drag.startLocation
			tracking.dragEntry = first.name.start
			// With Option a drag from a selected item name moves the items.
			tracking.moving = ClickModifiers.current.contains(.option) && coverage.mark(axis, name: first.name) == .selected
			if !tracking.moving, !ClickModifiers.current.contains(.shift) {
				onSelect(first.category, first.name.member, first.name.start, [])
			}
		}
		if tracking.moving {
			moveGuide = moveTarget(drag, offset: offset)?.edge
			return
		}
		// The band stays the one the drag started on.
		let point = axis == .rows
			? CGPoint(x: drag.startLocation.x, y: drag.location.y)
			: CGPoint(x: drag.location.x, y: drag.startLocation.y)
		guard let current = target(at: point, offset: offset), current.name.start != tracking.dragEntry else {
			return
		}
		tracking.dragEntry = current.name.start
		onSelect(current.category, current.name.member, current.name.start, .shift)
	}

	/// The item name of the dragged category under the pointer, outside the
	/// selection, and whether the items go before it; with the line where
	/// they would go.
	private func moveTarget(_ drag: DragGesture.Value, offset: CGFloat) -> (item: ItemID, before: Bool, edge: CGFloat)? {
		guard let first = target(at: drag.startLocation, offset: offset) else {
			return nil
		}
		let point = axis == .rows
			? CGPoint(x: drag.startLocation.x, y: drag.location.y)
			: CGPoint(x: drag.location.x, y: drag.startLocation.y)
		guard let current = target(at: point, offset: offset), current.category == first.category,
			case .item(let item) = current.name.member, coverage.mark(axis, name: current.name) != .selected
		else {
			return nil
		}
		let rect = metrics.headerRect(axis, name: current.name, offset: offset)
		let before = axis == .rows ? point.y < rect.midY : point.x < rect.midX
		let edge = axis == .rows ? (before ? rect.minY : rect.maxY) : (before ? rect.minX : rect.maxX)
		return (item, before, edge)
	}

	private func moveEnded(_ drag: DragGesture.Value, offset: CGFloat) {
		guard let target = moveTarget(drag, offset: offset) else {
			return
		}
		session.moveSelectedItems(to: target.item, before: target.before)
	}

	/// Before a context menu command: a name outside the selection becomes
	/// the selection, a selected one keeps it; `single` (Rename) always selects
	/// the name under the pointer. Returns whether the pointer was over a name.
	/// The name of Delete for the selection the menu makes: the name under
	/// the pointer alone when it is outside the selection.
	private func deleteNameForMenu(offset: CGFloat) -> LocalizedStringResource {
		if let point = tracking.pointer, let target = target(at: point, offset: offset), coverage.mark(axis, name: target.name) != .selected {
			return Self.deleteName(of: target.name.member)
		}
		return session.deleteCommandName
	}

	static func deleteName(of member: Member) -> LocalizedStringResource {
		if case .group = member {
			return Strings.deleteGroup
		}
		return Strings.deleteItem
	}

	private func selectForMenu(offset: CGFloat, single: Bool) -> Bool {
		guard let point = tracking.pointer, let target = target(at: point, offset: offset) else {
			return false
		}
		if single || coverage.mark(axis, name: target.name) != .selected {
			onSelect(target.category, target.name.member, target.name.start, [])
		}
		return true
	}
}

/// Commands of an item or group name, for its context menu.
struct HeaderMenu: View {
	let session: WorksheetSession
	/// Prepares the selection for a command and returns `false` when the
	/// pointer is over no name. With `true` (Rename) the name under the
	/// pointer becomes the whole selection.
	let prepare: (Bool) -> Bool
	/// `Delete Item`, `Delete Items` or `Delete Group`.
	let deleteName: () -> LocalizedStringResource

	var body: some View {
		Button {
			if prepare(false) {
				session.addItem(before: false)
			}
		} label: {
			Text(Strings.addItem)
		}
		Button {
			if prepare(false) {
				session.addItem(before: true)
			}
		} label: {
			Text(Strings.addItemBefore)
		}
		Button {
			if prepare(false) {
				session.deleteSelection()
			}
		} label: {
			Text(deleteName())
		}
		Button {
			if prepare(true) {
				session.beginEditing(selectingAll: true)
			}
		} label: {
			Text(Strings.rename)
		}
		Divider()
		// The name under the pointer is known only when a command runs, so
		// group commands stay available and explain a refusal.
		Button {
			if prepare(false) {
				session.createItemGroup()
			}
		} label: {
			Text(Strings.createItemGroup)
		}
		Button {
			if prepare(false) {
				session.ungroupItems()
			}
		} label: {
			Text(Strings.ungroupItems)
		}
		Button {
			if prepare(false) {
				session.requestGroupSummary()
			}
		} label: {
			Text(Strings.addGroupSummary)
		}
		Button {
			if prepare(false) {
				session.setGroupCollapsed(true)
			}
		} label: {
			Text(Strings.collapseGroup)
		}
		Button {
			if prepare(false) {
				session.setGroupCollapsed(false)
			}
		} label: {
			Text(Strings.expandGroup)
		}
		Button {
			if prepare(false) {
				session.hideItems()
			}
		} label: {
			Text(Strings.hideItems)
		}
		Button {
			if prepare(false) {
				session.showItems()
			}
		} label: {
			Text(Strings.showItems)
		}
		Button {
			if prepare(false) {
				session.beginSortItems()
			}
		} label: {
			Text(Strings.sortItemsCommand)
		}
		Divider()
		Button {
			if prepare(false) {
				session.beginFormulaFromSelection()
			}
		} label: {
			Text(Strings.menuNewFormula)
		}
	}
}

/// Accessibility elements of the item and group names in view, placed where
/// the names were drawn when the key was taken.
struct HeaderAccessibility: View, Equatable {
	struct Key: Equatable {
		var range: Range<Int>
		var offset: CGFloat
		/// Visible length of the strip along its axis.
		var length: CGFloat
		var selection: Selection
		var revision: Int
	}

	let axis: ViewLayout.Axis
	let worksheet: Worksheet
	let layout: ViewLayout
	let metrics: GridMetrics
	let coverage: SelectionCoverage
	let key: Key
	/// Not compared, as in `CellAccessibility`.
	let onSelect: (CategoryID, Member, Int, ClickModifiers) -> Void
	let onEdit: () -> Void
	let session: WorksheetSession

	nonisolated static func == (lhs: HeaderAccessibility, rhs: HeaderAccessibility) -> Bool {
		MainActor.assumeIsolated {
			lhs.key == rhs.key
		}
	}

	var body: some View {
		let categories = layout.categories(axis)
		ZStack(alignment: .topLeading) {
			ForEach(layout.headerNames(axis, entries: key.range), id: \.self) { header in
				let categoryID = categories[header.level]
				let category = worksheet.category(categoryID)
				let name = category?.name(of: header.member) ?? ""
				let frame = visiblePart(of: metrics.headerRect(axis, name: header, offset: key.offset))
				let mark = coverage.mark(axis, name: header)
				let selected = mark == .selected
				Color.clear
					.frame(width: frame.width, height: frame.height)
					.accessibilityElement()
					.accessibilityLabel(Text(verbatim: name))
					.accessibilityAddTraits(selected ? [.isHeader, .isSelected, .isStaticText] : [.isHeader, .isStaticText])
					// Refining names are told apart by tint on screen and group
					// names by their place, so they say it in words.
					.accessibilityValue(value(of: header, mark: mark))
					.accessibilityIdentifier(identifier(of: header.member, name: name))
					.accessibilityAction {
						onSelect(categoryID, header.member, header.start, [])
					}
					.accessibilityAction(named: Text(Strings.editAction)) {
						onSelect(categoryID, header.member, header.start, [])
						onEdit()
					}
					// The context menu follows the pointer, so its commands
					// are also actions of the name itself.
					.accessibilityAction(named: Text(Strings.addItem)) {
						prepare(categoryID, header, selected: selected)
						session.addItem(before: false)
					}
					.accessibilityAction(named: Text(Strings.addItemBefore)) {
						prepare(categoryID, header, selected: selected)
						session.addItem(before: true)
					}
					.accessibilityAction(named: Text(HeaderStrip.deleteName(of: header.member))) {
						prepare(categoryID, header, selected: selected)
						session.deleteSelection()
					}
					.accessibilityAction(named: Text(Strings.createItemGroup)) {
						prepare(categoryID, header, selected: selected)
						session.createItemGroup()
					}
					.accessibilityAction(named: Text(Strings.hideItems)) {
						prepare(categoryID, header, selected: selected)
						session.hideItems()
					}
					.accessibilityActions {
						if case .group(let group) = header.member {
							Button {
								prepare(categoryID, header, selected: selected)
								session.ungroupItems()
							} label: {
								Text(Strings.ungroupItems)
							}
							if category?.group(group)?.summary == nil {
								Button {
									prepare(categoryID, header, selected: selected)
									session.requestGroupSummary()
								} label: {
									Text(Strings.addGroupSummary)
								}
							} else {
								Button {
									prepare(categoryID, header, selected: selected)
									session.setGroupCollapsed(!layout.collapsed.contains(group))
								} label: {
									Text(layout.collapsed.contains(group) ? Strings.expandGroup : Strings.collapseGroup)
								}
							}
						}
					}
					.position(x: frame.midX, y: frame.midY)
			}
			if metrics.showsMarkers {
				ForEach(layout.markers(axis, boundaries: key.range.lowerBound...key.range.upperBound), id: \.self) { marker in
					let category = worksheet.category(layout.categories(axis)[marker.level])
					let names = marker.items.compactMap { category?.item($0)?.name }
					let frame = visiblePart(of: markerFrame(marker))
					Color.clear
						.frame(width: frame.width, height: frame.height)
						.accessibilityElement()
						.accessibilityLabel(Text(Strings.hiddenItems(names.joined(separator: ", "))))
						.accessibilityAddTraits(.isButton)
						.accessibilityIdentifier("marker:" + (category?.name ?? "") + ":" + names.joined(separator: ","))
						.accessibilityAction {
							session.showItems(at: marker, axis: axis)
						}
						.position(x: frame.midX, y: frame.midY)
				}
			}
		}
		.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
	}

	/// A marker's element: along its whole line, wide enough to point at.
	private func markerFrame(_ marker: ViewLayout.ItemMarker) -> CGRect {
		let line = HeaderDrawing.markerLine(marker, axis: axis, layout: layout, metrics: metrics, offset: key.offset)
		let reach: CGFloat = 8
		switch axis {
		case .rows:
			return CGRect(x: line.start.x, y: line.start.y - reach, width: max(line.end.x - line.start.x, 2 * reach), height: 2 * reach)
		case .columns:
			return CGRect(x: line.start.x - reach, y: line.start.y, width: 2 * reach, height: max(line.end.y - line.start.y, 2 * reach))
		}
	}

	private func identifier(of member: Member, name: String) -> String {
		switch member {
		case .item:
			"item:" + name
		case .group:
			"group:" + name
		}
	}

	private func value(of header: ViewLayout.HeaderName, mark: HeaderMark) -> Text {
		if mark == .refining {
			return Text(Strings.refiningValue)
		}
		let category = worksheet.category(layout.categories(axis)[header.level])
		switch header.member {
		case .group(let group):
			return Text(layout.collapsed.contains(group) ? Strings.collapsedGroupValue : Strings.groupValue)
		case .item(let item):
			// The dotted line before a collapsed group's summary is not seen
			// by VoiceOver; the summary says it.
			guard let group = category?.item(item)?.group, category?.group(group)?.summary == item else {
				return Text(verbatim: "")
			}
			return Text(layout.collapsed.contains(group) ? Strings.collapsedSummaryValue : Strings.summaryValue)
		}
	}

	/// As with the context menu: a name outside the selection becomes it.
	private func prepare(_ category: CategoryID, _ header: ViewLayout.HeaderName, selected: Bool) {
		if !selected {
			onSelect(category, header.member, header.start, [])
		}
	}

	/// The part of a name inside the strip: an outer name spans entries
	/// scrolled out of view, and its element must not reach past the strip.
	private func visiblePart(of rect: CGRect) -> CGRect {
		let strip = axis == .rows
			? CGRect(x: rect.minX, y: 0, width: rect.width, height: key.length)
			: CGRect(x: 0, y: rect.minY, width: key.length, height: rect.height)
		let visible = rect.intersection(strip)
		return visible.isNull ? rect : visible
	}
}
