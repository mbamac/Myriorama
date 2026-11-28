// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation
import MyrioramaCore
import Observation
import SwiftUI

/// Text typed into a text block: a new block (no object yet) or an
/// existing one.
struct TextBlockEditor: Equatable {
	var object: ObjectID?
	var frame: PageRect
	var text: String
	var style: ObjectStyle
}

/// The title or a legend label of a chart typed after a double click.
struct ChartLabelEditor: Equatable {
	enum Target: Equatable {
		case title
		/// The label of the series or slice of these items.
		case entry([ItemID])
	}

	var object: ObjectID
	var target: Target
	var frame: PageRect
	var text: String
}

/// What a drag on the surface does, decided where it starts.
enum SurfaceDrag: Equatable {
	case draw(DrawnKind, start: PagePoint)
	/// Moves the selected objects.
	case move(start: PagePoint)
	case resize(ObjectID, ObjectHandle)
	/// Selects the objects inside a rectangle; with Shift it toggles them
	/// in the selection it started with.
	case marquee(start: PagePoint, toggling: [ObjectID]?)
	/// Moves a slice of a selected pie out or back in.
	case explode(ObjectID, slice: PieSlice, items: [ItemID], start: PagePoint)
}

/// What the surface shows while a drag goes on, before the drag ends in
/// an edit.
struct SurfacePreview: Equatable {
	/// Objects drawn in place of those with the same identifiers.
	var objects: [PresentationObject] = []
	var drawing: PresentationObject?
	var marquee: PageRect?
}

/// Interface state of a presentation shown in a window: the selection,
/// the tool, the text typed into a block and the drag in progress. All
/// changes of the presentation go through here.
@Observable
final class PresentationSession {
	@ObservationIgnored let document: MyrioramaDocument
	/// The window's session, for messages and the clipboard.
	@ObservationIgnored weak var owner: WorksheetSession?
	/// The presentation shown; `nil` while the window shows a view.
	var presentationID: PresentationID?
	/// Selected top-level objects, the first chosen first: the inspector
	/// shows its style.
	private(set) var selection: [ObjectID] = []
	/// The drawing tool; `nil` selects.
	private(set) var tool: DrawnKind?
	/// The tool stays after drawing (chosen with Option).
	private(set) var keepsTool = false
	var textEditor: TextBlockEditor?
	var chartLabelEditor: ChartLabelEditor?
	/// Where the parts of each drawn chart lie, as last laid out.
	@ObservationIgnored var chartLayouts: [ObjectID: ChartLayout] = [:]
	private(set) var preview = SurfacePreview()
	@ObservationIgnored private(set) var drag: SurfaceDrag?
	/// `Paste Special…` sheet of a presentation.
	var pasteSpecialRequested = false

	init(document: MyrioramaDocument) {
		self.document = document
	}

	var presentation: Presentation? {
		presentationID.flatMap(document.model.presentation)
	}

	/// The selection, without objects that undo or deletion took away.
	var selectedIDs: [ObjectID] {
		guard let presentation else {
			return []
		}
		return selection.filter { presentation.object($0) != nil }
	}

	var selectedObjects: [PresentationObject] {
		guard let presentation else {
			return []
		}
		return selectedIDs.compactMap(presentation.object)
	}

	/// Shows a presentation with nothing selected.
	func show(_ id: PresentationID?) {
		endTextEditing()
		endChartLabelEditing()
		cancelDrag()
		presentationID = id
		selection = []
		tool = nil
		keepsTool = false
		owner?.hint = nil
	}

	// MARK: Editing

	private func perform(_ objects: [PresentationObject], _ actionName: LocalizedStringResource) {
		guard let id = presentationID else {
			return
		}
		owner?.clearMessage()
		document.perform(.setObjects(id, objects), actionName: actionName)
		// VoiceOver users hear what changed without looking for it.
		AccessibilityNotification.Announcement(String(localized: actionName)).post()
	}

	private func performSettings(_ settings: PresentationSettings) {
		guard let presentation, presentation.settings != settings else {
			return
		}
		owner?.clearMessage()
		document.perform(.setPresentationSettings(presentation.id, settings), actionName: Strings.actionChangePresentationSettings)
	}

	var settings: PresentationSettings {
		presentation?.settings ?? PresentationSettings()
	}

	func setSettings(_ settings: PresentationSettings) {
		var settings = settings
		settings.horizontalPages = min(max(settings.horizontalPages, PresentationSettings.pageRange.lowerBound), PresentationSettings.pageRange.upperBound)
		settings.verticalPages = min(max(settings.verticalPages, PresentationSettings.pageRange.lowerBound), PresentationSettings.pageRange.upperBound)
		settings.gridWidth = min(max(settings.gridWidth, PresentationSettings.gridRange.lowerBound), PresentationSettings.gridRange.upperBound)
		settings.gridHeight = min(max(settings.gridHeight, PresentationSettings.gridRange.lowerBound), PresentationSettings.gridRange.upperBound)
		performSettings(settings)
	}

	func setNote(_ note: String, of id: PresentationID? = nil) {
		guard let presentation = (id ?? presentationID).flatMap(document.model.presentation), presentation.note != note else {
			return
		}
		document.perform(.setPresentationNote(presentation.id, note), actionName: Strings.actionEditNote)
	}

	// MARK: Selection

	func select(_ ids: [ObjectID]) {
		endTextEditing()
		endChartLabelEditing()
		selection = ids
	}

	var canSelectAll: Bool {
		presentation?.objects.isEmpty == false && textEditor == nil
	}

	func selectAll() {
		select(presentation?.objects.map(\.id) ?? [])
	}

	/// The name shown in the status bar: the kind of the one selected
	/// object, the number of objects, or the presentation's name.
	var selectionName: String {
		let objects = selectedObjects
		switch objects.count {
		case 0:
			return presentation?.name ?? ""
		case 1:
			return String(localized: Strings.objectKindName(objects[0]))
		default:
			return String(localized: Strings.objectCount(objects.count))
		}
	}

	/// Tab and Shift-Tab: the next or previous object, bottom to top,
	/// round from the last to the first.
	func selectNext(backwards: Bool = false) {
		guard let objects = presentation?.objects, !objects.isEmpty else {
			return
		}
		let current = selectedIDs.last.flatMap { id in objects.firstIndex { $0.id == id } }
		let index: Int
		if let current {
			index = (current + (backwards ? objects.count - 1 : 1)) % objects.count
		} else {
			index = backwards ? objects.count - 1 : 0
		}
		select([objects[index].id])
	}

	/// Return with a tool: an object of the default size near the top left
	/// corner of the first page, as a click there would make.
	func drawAtDefaultPlace() {
		guard tool != nil else {
			return
		}
		let point = PagePoint(x: 24, y: 24)
		beginDrag(at: point, shift: false)
		endDrag(at: point, shift: false, moved: false)
	}

	// MARK: Tools

	/// Chooses a tool; with `keep` it stays after drawing.
	func choose(_ tool: DrawnKind?, keep: Bool = false) {
		endTextEditing()
		self.tool = tool
		keepsTool = tool != nil && keep
		owner?.hint = tool.map(Strings.drawHint)
	}

	// MARK: Dragging on the surface

	/// The handle of the one selected object under `point`.
	func handle(at point: PagePoint, tolerance: Double = 5) -> (ObjectID, ObjectHandle)? {
		let objects = selectedObjects
		guard objects.count == 1, let object = objects.first else {
			return nil
		}
		for handle in ObjectGeometry.handles(of: object) where ObjectGeometry.position(of: handle, on: object).distance(to: point) <= tolerance {
			return (object.id, handle)
		}
		return nil
	}

	/// A press on the surface: draws with a tool, takes a handle, selects
	/// and moves an object, or starts a selection rectangle.
	func beginDrag(at point: PagePoint, shift: Bool) {
		endTextEditing()
		endChartLabelEditing()
		guard let presentation else {
			return
		}
		if let tool {
			drag = .draw(tool, start: snapped(point))
			return
		}
		if let (id, handle) = handle(at: point) {
			drag = .resize(id, handle)
			return
		}
		if !shift, let explode = sliceDrag(at: point, in: presentation) {
			drag = explode
			return
		}
		if let hit = presentation.object(at: point) {
			if shift {
				if selection.contains(hit) {
					selection.removeAll { $0 == hit }
					drag = nil
					return
				}
				selection.append(hit)
			} else if !selection.contains(hit) {
				selection = [hit]
			}
			drag = .move(start: point)
			return
		}
		drag = .marquee(start: point, toggling: shift ? selectedIDs : nil)
		if !shift {
			selection = []
		}
	}

	func dragChanged(to point: PagePoint, shift: Bool) {
		guard let presentation, let drag else {
			return
		}
		switch drag {
		case .draw(let kind, let start):
			let drawn = ObjectGeometry.drawn(kind, from: start, to: snapped(point), constrained: shift)
			preview = SurfacePreview(drawing: newObject(kind, frame: drawn.frame, start: drawn.start))
		case .move(let start):
			let offset = moveOffset(from: start, to: point, shift: shift, presentation: presentation)
			preview = SurfacePreview(objects: selectedObjects.map { $0.moved(dx: offset.dx, dy: offset.dy) })
		case .resize(let id, let handle):
			guard let object = presentation.object(id) else {
				return
			}
			preview = SurfacePreview(objects: [ObjectGeometry.resized(object, handle: handle, to: snapped(point), keepAspect: shift)])
		case .marquee(let start, _):
			preview = SurfacePreview(marquee: PageRect(start, point))
			updateMarqueeSelection(PageRect(start, point), presentation: presentation)
		case .explode:
			break
		}
	}

	func endDrag(at point: PagePoint, shift: Bool, moved: Bool) {
		guard let presentation, let drag else {
			return
		}
		self.drag = nil
		preview = SurfacePreview()
		switch drag {
		case .draw(let kind, let start):
			let frame: PageRect
			var corner = Corner.topLeft
			if moved {
				let drawn = ObjectGeometry.drawn(kind, from: start, to: snapped(point), constrained: shift)
				frame = drawn.frame
				corner = drawn.start
			} else {
				frame = ObjectGeometry.clicked(kind, at: start)
			}
			if !keepsTool {
				tool = nil
				owner?.hint = nil
			}
			if kind == .text {
				textEditor = TextBlockEditor(object: nil, frame: frame, text: "", style: .plain(font: defaultFont))
				return
			}
			let object = newObject(kind, frame: frame, start: corner)
			perform(presentation.adding([object]), Strings.actionDraw(kind))
			selection = [object.id]
		case .move(let start):
			guard moved else {
				return
			}
			let offset = moveOffset(from: start, to: point, shift: shift, presentation: presentation)
			if let objects = presentation.moving(Set(selectedIDs), dx: offset.dx, dy: offset.dy) {
				perform(objects, Strings.actionMove)
			}
		case .resize(let id, let handle):
			guard moved, let object = presentation.object(id), let objects = presentation.replacing(ObjectGeometry.resized(object, handle: handle, to: snapped(point), keepAspect: shift)) else {
				return
			}
			perform(objects, Strings.actionResize)
		case .marquee:
			break
		case .explode(let id, let slice, let items, let start):
			guard moved else {
				return
			}
			let outward = slice.dragsOutward(from: start, to: point)
			changeChart(id) { settings in
				settings.change(items) { $0.exploded = outward ? true : nil }
			}
		}
	}

	/// A press on a slice of the one selected pie chart.
	private func sliceDrag(at point: PagePoint, in presentation: Presentation) -> SurfaceDrag? {
		guard let object = selectedObjects.first, selectedObjects.count == 1, let chart = object.chart, chart.settings.type == .pie,
			let layout = chartLayouts[object.id], let center = layout.pieCenter,
			let data = owner?.chartData(of: chart)
		else {
			return nil
		}
		let pageCenter = PagePoint(x: object.frame.x + center.x, y: object.frame.y + center.y)
		guard let slice = PieSlice.slice(at: point, center: pageCenter, radius: layout.pieRadius, in: data.pieSlices) else {
			return nil
		}
		return .explode(object.id, slice: slice, items: data.positions[slice.position].items, start: point)
	}

	/// Esc while dragging: nothing changes.
	func cancelDrag() {
		drag = nil
		preview = SurfacePreview()
	}

	private var defaultFont: FontSpec {
		AppSettings.defaultFont()
	}

	private func newObject(_ kind: DrawnKind, frame: PageRect, start: Corner) -> PresentationObject {
		switch kind {
		case .line:
			PresentationObject(kind: .line(start: start), frame: frame, style: .shape(font: defaultFont))
		case .oval:
			PresentationObject(kind: .oval, frame: frame, style: .shape(font: defaultFont))
		case .rectangle, .text:
			PresentationObject(kind: .rectangle, frame: frame, style: .shape(font: defaultFont))
		}
	}

	private func snapped(_ point: PagePoint) -> PagePoint {
		settings.alignToGrid ? settings.snapped(point) : point
	}

	/// How far a drag moves the selection: along one axis with Shift, and
	/// with the grid, so that the first object's top left corner lands on
	/// a node.
	private func moveOffset(from start: PagePoint, to point: PagePoint, shift: Bool, presentation: Presentation) -> (dx: Double, dy: Double) {
		var offset = (dx: point.x - start.x, dy: point.y - start.y)
		if shift {
			offset = ObjectGeometry.axisConstrained(dx: offset.dx, dy: offset.dy)
		}
		if presentation.settings.alignToGrid, let first = selectedObjects.first {
			let origin = PagePoint(x: first.frame.x + offset.dx, y: first.frame.y + offset.dy)
			let node = presentation.settings.snapped(origin)
			offset = (node.x - first.frame.x, node.y - first.frame.y)
		}
		return offset
	}

	private func updateMarqueeSelection(_ rect: PageRect, presentation: Presentation) {
		guard case .marquee(_, let toggling) = drag else {
			return
		}
		let inside = presentation.objects(within: rect)
		if let toggling {
			selection = toggling.filter { !inside.contains($0) } + inside.filter { !toggling.contains($0) }
		} else {
			selection = inside
		}
	}

	// MARK: Commands on the selection

	var hasSelection: Bool {
		!selectedIDs.isEmpty && textEditor == nil
	}

	/// Arrow keys: by 1 pt, with Shift by 10 pt; the grid does not apply.
	func nudge(dx: Double, dy: Double) {
		guard let presentation, hasSelection, let objects = presentation.moving(Set(selectedIDs), dx: dx, dy: dy) else {
			return
		}
		perform(objects, Strings.actionMove)
	}

	func deleteSelection() {
		guard let presentation, hasSelection, let objects = presentation.deleting(Set(selectedIDs)) else {
			return
		}
		perform(objects, Strings.actionDeleteObjects)
		selection = []
	}

	var canBringToFront: Bool {
		hasSelection && presentation?.bringingToFront(Set(selectedIDs)) != nil
	}

	var canSendToBack: Bool {
		hasSelection && presentation?.sendingToBack(Set(selectedIDs)) != nil
	}

	func bringToFront() {
		guard let objects = presentation?.bringingToFront(Set(selectedIDs)), hasSelection else {
			return
		}
		perform(objects, Strings.actionBringToFront)
	}

	func sendToBack() {
		guard let objects = presentation?.sendingToBack(Set(selectedIDs)), hasSelection else {
			return
		}
		perform(objects, Strings.actionSendToBack)
	}

	var canGroup: Bool {
		hasSelection && selectedIDs.count >= 2
	}

	var canUngroup: Bool {
		hasSelection && selectedObjects.contains { !$0.members.isEmpty }
	}

	func group() {
		guard canGroup, let grouped = presentation?.grouping(Set(selectedIDs)) else {
			return
		}
		perform(grouped.objects, Strings.actionGroupObjects)
		selection = [grouped.group]
	}

	func ungroup() {
		guard canUngroup, let ungrouped = presentation?.ungrouping(Set(selectedIDs)) else {
			return
		}
		perform(ungrouped.objects, Strings.actionUngroupObjects)
		selection = ungrouped.members
	}

	/// The object whose style the inspector shows.
	var styleSource: PresentationObject? {
		selectedObjects.first?.styleSource
	}

	/// Changes the style of every selected object.
	func setStyle(_ change: (inout ObjectStyle) -> Void) {
		guard let presentation, hasSelection else {
			return
		}
		let ids = Set(selectedIDs)
		let objects = presentation.objects.map { ids.contains($0.id) ? $0.restyledOwnFields(change) : $0 }
		guard objects != presentation.objects else {
			return
		}
		perform(objects, Strings.actionChangeStyle)
	}

	/// The first selected text block, inside groups too: the toolbar's
	/// emphasis shows its style.
	var textStyleSource: PresentationObject? {
		selectedObjects.flatMap(\.leaves).first(where: \.isText)
	}

	/// Changes the style of the selected text blocks only.
	func setTextStyle(_ change: (inout ObjectStyle) -> Void) {
		guard let presentation, hasSelection else {
			return
		}
		let ids = Set(selectedIDs)
		let objects = presentation.objects.map { ids.contains($0.id) ? $0.restyledText(change) : $0 }
		if objects != presentation.objects {
			perform(objects, Strings.actionChangeStyle)
		}
	}

	/// Position and size of the first selected object, from the inspector.
	func setFrame(_ frame: PageRect) {
		guard let presentation, let object = selectedObjects.first, frame != object.frame else {
			return
		}
		let sized = frame.width != object.frame.width || frame.height != object.frame.height
		var rect = frame
		rect.width = max(rect.width, object.endPoints == nil ? PresentationObject.minimumSize : 0)
		rect.height = max(rect.height, object.endPoints == nil ? PresentationObject.minimumSize : 0)
		let changed = sized ? object.reframed(rect) : object.moved(dx: rect.x - object.frame.x, dy: rect.y - object.frame.y)
		if let objects = presentation.replacing(changed) {
			perform(objects, sized ? Strings.actionResize : Strings.actionMove)
		}
	}

	/// Accessibility actions on one object.
	func move(_ id: ObjectID, dx: Double, dy: Double) {
		guard let objects = presentation?.moving([id], dx: dx, dy: dy) else {
			return
		}
		perform(objects, Strings.actionMove)
	}

	func perform(on id: ObjectID, _ command: (PresentationSession) -> Void) {
		select([id])
		command(self)
	}

	// MARK: Text blocks

	/// Opens the text of a selected text block (double click, F2).
	func beginEditingText(_ id: ObjectID? = nil) {
		guard let presentation, let id = id ?? selectedIDs.first, let object = presentation.object(id), case .text(let text) = object.kind else {
			return
		}
		selection = [id]
		textEditor = TextBlockEditor(object: id, frame: object.frame, text: text, style: object.style)
	}

	var canEditText: Bool {
		selectedObjects.count == 1 && selectedObjects[0].isText && textEditor == nil
	}

	/// Ends typing: a new block with text is drawn, a changed one is
	/// edited, an emptied one deleted.
	func endTextEditing() {
		guard let editor = textEditor else {
			return
		}
		textEditor = nil
		guard let presentation else {
			return
		}
		let text = editor.text
		guard let id = editor.object else {
			if !text.isEmpty {
				let object = PresentationObject(kind: .text(text), frame: editor.frame, style: editor.style)
				perform(presentation.adding([object]), Strings.actionDraw(.text))
				selection = [object.id]
			}
			return
		}
		guard var object = presentation.object(id) else {
			return
		}
		if text.isEmpty {
			if let objects = presentation.deleting([id]) {
				perform(objects, Strings.actionDeleteObjects)
				selection = []
			}
			return
		}
		object.kind = .text(text)
		if let objects = presentation.replacing(object) {
			perform(objects, Strings.actionEditText)
		}
	}

	/// Esc while typing: the text as it was.
	func cancelTextEditing() {
		textEditor = nil
	}

	// MARK: Charts

	/// The one selected object when it is a chart.
	var selectedChart: PresentationObject? {
		let objects = selectedObjects
		guard objects.count == 1, objects[0].chart != nil else {
			return nil
		}
		return objects[0]
	}

	/// Changes the settings of a chart; one Undo step.
	func changeChart(_ id: ObjectID, _ change: (inout ChartSettings) -> Void) {
		guard let presentation, var object = presentation.object(id), var chart = object.chart else {
			return
		}
		change(&chart.settings)
		object.kind = .chart(chart)
		if let objects = presentation.replacing(object) {
			perform(objects, Strings.actionChangeChart)
		}
	}

	/// A double click on a chart: the title or a legend label under
	/// `point` opens for typing. `false` when neither is there.
	func beginEditingChartLabel(at point: PagePoint, in id: ObjectID) -> Bool {
		guard let object = presentation?.object(id), let chart = object.chart, let layout = chartLayouts[id] else {
			return false
		}
		let local = CGPoint(x: point.x - object.frame.x, y: point.y - object.frame.y)
		func page(_ rect: CGRect) -> PageRect {
			PageRect(x: object.frame.x + rect.minX, y: object.frame.y + rect.minY, width: rect.width, height: rect.height)
		}
		if let title = layout.title, title.insetBy(dx: -2, dy: -2).contains(local) {
			selection = [id]
			chartLabelEditor = ChartLabelEditor(object: id, target: .title, frame: page(title), text: chart.settings.title)
			return true
		}
		if let entry = layout.legend.first(where: { $0.frame.contains(local) }), let data = owner?.chartData(of: chart) {
			let name = data.series.first { $0.items == entry.items }?.name ?? data.positions.first { $0.items == entry.items }?.name ?? ""
			selection = [id]
			chartLabelEditor = ChartLabelEditor(object: id, target: .entry(entry.items), frame: page(entry.frame), text: name)
			return true
		}
		return false
	}

	/// Return on a selected chart and the accessibility action: its title
	/// opens for typing, where it is drawn or, without one, at the top.
	func beginEditingChartTitle(_ id: ObjectID? = nil) {
		guard let id = id ?? selectedChart?.id, let object = presentation?.object(id), let chart = object.chart else {
			return
		}
		endTextEditing()
		let title = chartLayouts[id]?.title.map { PageRect(x: object.frame.x + $0.minX, y: object.frame.y + $0.minY, width: $0.width, height: $0.height) }
		selection = [id]
		chartLabelEditor = ChartLabelEditor(object: id, target: .title, frame: title ?? PageRect(x: object.frame.x + object.frame.width / 4, y: object.frame.y + 4, width: object.frame.width / 2, height: 20), text: chart.settings.title)
	}

	/// Return or a click elsewhere: the typed title or label is kept; an
	/// empty label gives back the names.
	func endChartLabelEditing() {
		guard let editor = chartLabelEditor else {
			return
		}
		chartLabelEditor = nil
		guard let object = presentation?.object(editor.object), let chart = object.chart else {
			return
		}
		switch editor.target {
		case .title:
			if chart.settings.title != editor.text {
				changeChart(editor.object) { $0.title = editor.text }
			}
		case .entry(let items):
			let shown = owner?.chartData(of: chart).flatMap { data in
				data.series.first { $0.items == items }?.name ?? data.positions.first { $0.items == items }?.name
			}
			guard shown != editor.text else {
				return
			}
			changeChart(editor.object) { settings in
				settings.change(items) { $0.label = editor.text.isEmpty ? nil : editor.text }
			}
		}
	}

	/// Esc while typing: the title or label as it was.
	func cancelChartLabelEditing() {
		chartLabelEditor = nil
	}

	// MARK: Adding objects

	/// Adds objects on top and selects them.
	func add(_ objects: [PresentationObject], _ actionName: LocalizedStringResource) {
		guard let presentation, !objects.isEmpty else {
			return
		}
		perform(presentation.adding(objects), actionName)
		selection = objects.map(\.id)
	}
}

extension PresentationObject {
	/// The style of text blocks changed, inside a group too.
	func restyledText(_ change: (inout ObjectStyle) -> Void) -> PresentationObject {
		var object = self
		switch kind {
		case .group(let members):
			object.kind = .group(members.map { $0.restyledText(change) })
		case .text:
			change(&object.style)
		default:
			break
		}
		return object
	}
}

extension PresentationObject {
	/// The style changed only in fields the object has: a line has no fill,
	/// only text blocks have text, only lines have arrowheads. In a group,
	/// each member by its own kind.
	func restyledOwnFields(_ change: (inout ObjectStyle) -> Void) -> PresentationObject {
		var object = self
		if case .group(let members) = kind {
			object.kind = .group(members.map { $0.restyledOwnFields(change) })
			return object
		}
		var changed = style
		change(&changed)
		if endPoints != nil {
			changed.fill = style.fill
		} else {
			changed.arrows = style.arrows
		}
		if !isText {
			changed.font = style.font
			changed.bold = style.bold
			changed.italic = style.italic
			changed.underline = style.underline
			changed.strikethrough = style.strikethrough
			changed.textColor = style.textColor
			changed.alignment = style.alignment
		}
		object.style = changed
		return object
	}
}
