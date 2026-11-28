// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import MyrioramaCore
import MyrioramaDrawing
import SwiftUI
import UniformTypeIdentifiers

/// A presentation: white pages on a grey surround with the objects on
/// them. One drag gesture over the whole surface draws, selects, moves and
/// resizes; the kind of drag is decided where it starts.
struct PresentationPane: View {
	let document: MyrioramaDocument
	let session: WorksheetSession
	let presentation: PresentationSession
	let revision: Int

	/// Space around the pages.
	static let padding: CGFloat = 32
	static let coordinateSpace = "presentationSurface"
	private static let handleSize: CGFloat = 7

	@FocusState private var focused: Bool
	@Environment(\.colorSchemeContrast) private var contrast
	@FocusState private var textFocused: Bool
	@FocusState private var chartLabelFocused: Bool
	@GestureState private var gestureActive = false
	@State private var dragStart: CGPoint?
	@State private var dragMoved = false

	var body: some View {
		if let shown = presentation.presentation {
			surface(shown)
		} else {
			Color.clear
		}
	}

	private func surface(_ shown: Presentation) -> some View {
		let bounds = shown.surface
		let origin = CGPoint(x: Self.padding - bounds.minX, y: Self.padding - bounds.minY)
		let size = CGSize(width: bounds.width + 2 * Self.padding, height: bounds.height + 2 * Self.padding)
		let replaced = Dictionary(presentation.preview.objects.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
		let objects = shown.objects.map { replaced[$0.id] ?? $0 }
		return ScrollView([.horizontal, .vertical]) {
			ZStack(alignment: .topLeading) {
				Canvas { context, _ in
					drawPaper(shown.settings, origin: origin, in: &context)
				}
				.frame(width: size.width, height: size.height)
				ForEach(objects.flatMap(\.leaves) + (presentation.preview.drawing.map { [$0] } ?? [])) { object in
					ObjectView(object: object, linked: linkedContent)
						.offset(x: origin.x + object.frame.x - objectMargin, y: origin.y + object.frame.y - objectMargin)
				}
				if let editor = presentation.textEditor {
					textEditor(editor, origin: origin)
				}
				if let editor = presentation.chartLabelEditor {
					chartLabelEditor(editor, origin: origin)
				}
				Canvas { context, _ in
					drawSelection(objects, origin: origin, in: &context)
				}
				.frame(width: size.width, height: size.height)
				.allowsHitTesting(false)
				accessibilityLayer(objects, origin: origin)
			}
			.frame(width: size.width, height: size.height, alignment: .topLeading)
			.contentShape(Rectangle())
			.coordinateSpace(.named(Self.coordinateSpace))
			.gesture(surfaceDrag(origin: origin))
			.simultaneousGesture(SpatialTapGesture(count: 2, coordinateSpace: .named(Self.coordinateSpace)).onEnded { tap in
				open(at: pagePoint(tap.location, origin: origin), in: shown)
			})
			.onChange(of: gestureActive) { _, active in
				// A drag the system cancels never ends; nothing changes.
				if !active, dragStart != nil {
					presentation.cancelDrag()
					dragStart = nil
				}
			}
			// Light like paper in both appearances; the hotviews too.
			.environment(\.colorScheme, .light)
		}
		.background(Color(white: 0.55).opacity(0.35))
		.accessibilityLabel(Text(Strings.presentationSurface))
		.accessibilityIdentifier("presentationSurface")
		// Stays focusable while a text block is typed: the text field takes
		// the keyboard with a delay, and keys of that moment come here.
		.focusable()
		.focused($focused)
		.focusEffectDisabled()
		.onKeyPress(phases: [.down, .repeat]) { press in
			handle(press) ? .handled : .ignored
		}
		.onCopyCommand {
			session.copyObjects()
			return []
		}
		.onCutCommand {
			session.cutObjects()
			return []
		}
		.onPasteCommand(of: PresentationClipboard.pastableTypes) { _ in
			session.pasteIntoPresentation()
		}
		.onDeleteCommand {
			presentation.deleteSelection()
		}
		.onAppear {
			focused = true
		}
		.onChange(of: presentation.presentationID) {
			focused = true
		}
	}

	// MARK: Coordinates

	private func pagePoint(_ point: CGPoint, origin: CGPoint) -> PagePoint {
		PagePoint(x: point.x - origin.x, y: point.y - origin.y)
	}

	private func viewRect(_ rect: PageRect, origin: CGPoint) -> CGRect {
		CGRect(x: rect.x + origin.x, y: rect.y + origin.y, width: rect.width, height: rect.height)
	}

	// MARK: Input

	private func surfaceDrag(origin: CGPoint) -> some Gesture {
		DragGesture(minimumDistance: 0, coordinateSpace: .named(Self.coordinateSpace))
			.updating($gestureActive) { _, active, _ in
				active = true
			}
			.onChanged { drag in
				let shift = ClickModifiers.current.contains(.shift)
				if dragStart == nil {
					dragStart = drag.startLocation
					dragMoved = false
					focused = true
					presentation.beginDrag(at: pagePoint(drag.startLocation, origin: origin), shift: shift)
				}
				if hypot(drag.translation.width, drag.translation.height) >= 3 {
					dragMoved = true
				}
				if dragMoved {
					presentation.dragChanged(to: pagePoint(drag.location, origin: origin), shift: shift)
				}
			}
			.onEnded { drag in
				dragStart = nil
				presentation.endDrag(at: pagePoint(drag.location, origin: origin), shift: ClickModifiers.current.contains(.shift), moved: dragMoved)
				// The second click of a double click may end here after the
				// field for a chart label opened; the field keeps the keyboard.
				if presentation.chartLabelEditor != nil {
					chartLabelFocused = true
					return
				}
				focused = true
				if presentation.textEditor != nil {
					textFocused = true
				}
			}
	}

	/// A double click opens the text of a block, the title or a legend label
	/// of a chart, or shows the view of a hotview or chart.
	private func open(at point: PagePoint, in shown: Presentation) {
		guard presentation.tool == nil, let id = shown.object(at: point), let object = shown.object(id) else {
			return
		}
		switch object.kind {
		case .text:
			presentation.beginEditingText(id)
			textFocused = true
		case .hotview(let hotview):
			session.showSource(of: hotview)
		case .chart(let chart):
			if presentation.beginEditingChartLabel(at: point, in: id) {
				chartLabelFocused = true
			} else {
				session.showSource(of: chart.link)
			}
		default:
			break
		}
	}

	private func handle(_ press: KeyPress) -> Bool {
		if presentation.chartLabelEditor != nil {
			return false
		}
		guard presentation.textEditor == nil else {
			// Before the text field has the keyboard, typed characters
			// belong to the block; afterwards the field gets them itself.
			guard !textFocused, DataPane.isTypedText(press) else {
				return false
			}
			presentation.textEditor?.text += press.characters
			textFocused = true
			return true
		}
		let step: Double = press.modifiers.contains(.shift) ? 10 : 1
		switch press.key {
		case .leftArrow:
			presentation.nudge(dx: -step, dy: 0)
		case .rightArrow:
			presentation.nudge(dx: step, dy: 0)
		case .upArrow:
			presentation.nudge(dx: 0, dy: -step)
		case .downArrow:
			presentation.nudge(dx: 0, dy: step)
		// The Backspace key of a Mac keyboard arrives as U+007F.
		case .delete, .deleteForward, KeyEquivalent("\u{7F}"):
			presentation.deleteSelection()
		case .escape:
			if presentation.drag != nil {
				presentation.cancelDrag()
				dragStart = nil
			} else if presentation.tool != nil {
				presentation.choose(nil)
			} else {
				presentation.select([])
			}
		case KeyEquivalent("a") where press.modifiers.contains(.command):
			presentation.selectAll()
		case .tab:
			presentation.selectNext(backwards: press.modifiers.contains(.shift))
		case .return where presentation.tool != nil:
			presentation.drawAtDefaultPlace()
			if presentation.textEditor != nil {
				textFocused = true
			}
		case .return where presentation.canEditText:
			presentation.beginEditingText()
			textFocused = true
		case .return where presentation.selectedChart != nil:
			presentation.beginEditingChartTitle()
		default:
			if press.characters == Self.f2, presentation.canEditText {
				presentation.beginEditingText()
				textFocused = true
				return true
			}
			return false
		}
		return true
	}

	/// The function key F2 (its character in key events), which opens the
	/// text of a selected block as in the grid.
	private static let f2 = String(Character(UnicodeScalar(0xF705)!))

	// MARK: Parts

	private func linkedContent(_ object: PresentationObject, size: CGSize) -> AnyView? {
		if let chart = object.chart {
			guard let data = session.chartData(of: chart) else {
				return nil
			}
			let id = object.id
			return AnyView(
				ChartPicture(data: data, style: object.style, locale: session.locale) { layout in
					presentation.chartLayouts[id] = layout
				}
				.frame(width: size.width, height: size.height)
			)
		}
		guard let hotview = object.hotview, let sheet = document.model.worksheet(hotview.worksheet), let source = sheet.hotviewSource(hotview, pageItems: document.pageItems(of: hotview.view, in: sheet.id)) else {
			return nil
		}
		let natural = TablePicture.naturalSize(worksheet: sheet, source: source)
		let scale = min(size.width / max(natural.width, 1), size.height / max(natural.height, 1))
		return AnyView(
			TablePicture(worksheet: sheet, source: source, results: session.calculation.results(of: sheet.id))
				.frame(width: natural.width, height: natural.height, alignment: .topLeading)
				.scaleEffect(scale, anchor: .topLeading)
				.frame(width: size.width, height: size.height, alignment: .topLeading)
		)
	}

	/// A hotview or chart reads what it shows; a group names its members;
	/// other objects their text and place.
	private func accessibilityValue(of object: PresentationObject) -> Text {
		if let values = object.hotview.flatMap(hotviewValues) {
			return Text(verbatim: values)
		}
		if let chart = object.chart, let data = session.chartData(of: chart) {
			let type = String(localized: Strings.chartTypeName(chart.settings.type))
			let head = chart.settings.title.isEmpty ? type : String(localized: Strings.chartTypeAndTitle(type, chart.settings.title))
			let positions = data.positions.map(\.name).joined(separator: String(localized: Strings.listSeparator))
			return Text(Strings.chartDescription(head, positions: positions, series: chartValues(data), place: String(localized: Strings.objectDescription(object))))
		}
		if !object.members.isEmpty {
			let members = object.members.map { String(localized: Strings.objectKindName($0, model: document.model)) }.formatted(.list(type: .and))
			return Text(Strings.groupDescription(members, place: String(localized: Strings.objectDescription(object))))
		}
		return Text(Strings.objectDescription(object))
	}

	/// Rows read out of a hotview; the rest is counted.
	private static let readRows = 20

	/// What a hotview shows, for VoiceOver: the column names once, then
	/// each row's names and values.
	private func hotviewValues(_ hotview: Hotview) -> String? {
		guard let sheet = document.model.worksheet(hotview.worksheet), let source = sheet.hotviewSource(hotview, pageItems: document.pageItems(of: hotview.view, in: sheet.id)) else {
			return nil
		}
		let results = session.calculation.results(of: sheet.id)
		let resolver = StyleResolver(set: sheet.styleSet(for: source.view), worksheet: sheet)
		let formatter = ValueFormatter(locale: session.locale)
		let rows = source.rows.map { row in
			let values = source.columns.map { column in
				let key = source.layout.cellKey(row: row, column: column)
				return (sheet.cells[key] ?? results[key]).map { value in
					if case .number(let number) = value {
						return formatter.text(for: number, format: resolver.style(for: key).format ?? .general)
					}
					return CellEntry.displayText(for: value, locale: session.locale)
				} ?? ""
			}
			let names = source.layout.rows[row].compactMap { item in sheet.categories.lazy.compactMap { $0.item(item)?.name }.first }
			return String(localized: Strings.hotviewRow(names.joined(separator: ":"), values: values.joined(separator: String(localized: Strings.listSeparator))))
		}
		let columns = source.columns.map { column in
			source.layout.columns[column].compactMap { item in sheet.categories.lazy.compactMap { $0.item(item)?.name }.first }.joined(separator: ":")
		}.joined(separator: String(localized: Strings.listSeparator))
		var read = Array(rows.prefix(Self.readRows))
		if rows.count > Self.readRows {
			read.append(String(localized: Strings.moreRows(rows.count - Self.readRows)))
		}
		return String(localized: Strings.hotviewValues(columns: columns, rows: read.joined(separator: String(localized: Strings.listSeparator))))
	}

	/// Values read out per series, or per slice of a pie with its share;
	/// the rest of a long series is counted.
	private func chartValues(_ data: ChartData) -> String {
		let formatter = ValueFormatter(locale: session.locale)
		let format = data.settings.yAxis.format ?? .general
		if data.settings.type == .pie {
			return data.pieSlices.map { slice in
				let share = slice.share.formatted(.percent.precision(.fractionLength(1)).locale(session.locale))
				return String(localized: Strings.chartSliceValue(data.positions[slice.position].name, value: formatter.text(for: slice.value, format: format), share: share))
			}.joined(separator: String(localized: Strings.listSeparator))
		}
		return data.visibleSeries.map { series in
			var values = series.values.prefix(Self.readRows).map { $0.map { formatter.text(for: $0, format: format) } ?? "–" }
			if series.values.count > Self.readRows {
				values.append(String(localized: Strings.moreValues(series.values.count - Self.readRows)))
			}
			return String(localized: Strings.chartSeriesValues(series.name, values: values.joined(separator: String(localized: Strings.listSeparator))))
		}.joined(separator: String(localized: Strings.listSeparator))
	}

	/// The title or a legend label of a chart in a field over it.
	private func chartLabelEditor(_ editor: ChartLabelEditor, origin: CGPoint) -> some View {
		let text = Binding {
			presentation.chartLabelEditor?.text ?? ""
		} set: { text in
			presentation.chartLabelEditor?.text = text
		}
		return TextField(text: text) {
			Text(editor.target == .title ? Strings.chartTitleEditor : Strings.chartLabelEditor)
		}
		.textFieldStyle(.plain)
		.labelsHidden()
		// Paper is white in both appearances.
		.foregroundStyle(.black)
		.autocorrectionDisabled()
		.padding(.horizontal, 2)
		.frame(width: max(editor.frame.width + 40, 120), height: max(editor.frame.height, 18))
		.background(Color.white)
		.border(Color.accentColor, width: contrast == .increased ? 2 : 1)
		.focused($chartLabelFocused)
		.offset(x: origin.x + editor.frame.x, y: origin.y + editor.frame.y)
		.accessibilityIdentifier("chartLabelEditor")
		.onAppear {
			// Asked for while the field appears, the keyboard does not come:
			// the field is not yet in the window's responder chain.
			Task { @MainActor in
				chartLabelFocused = true
			}
		}
		.onSubmit {
			presentation.endChartLabelEditing()
			focused = true
		}
		.onExitCommand {
			presentation.cancelChartLabelEditing()
			focused = true
		}
		.onChange(of: chartLabelFocused) { _, isFocused in
			if !isFocused, presentation.chartLabelEditor != nil {
				presentation.endChartLabelEditing()
			}
		}
	}

	private func textEditor(_ editor: TextBlockEditor, origin: CGPoint) -> some View {
		let text = Binding {
			presentation.textEditor?.text ?? ""
		} set: { text in
			presentation.textEditor?.text = text
		}
		let cellStyle = Style(fontFamily: editor.style.font.family, fontSize: editor.style.font.size, bold: editor.style.bold, italic: editor.style.italic)
		return TextEditor(text: text)
			.font(StyleDrawing.font(cellStyle, fallback: editor.style.font))
			.foregroundStyle(ObjectDrawing.ink(editor.style.textColor))
			.multilineTextAlignment(ObjectDrawing.textAlignment(editor.style.alignment))
			.scrollContentBackground(.hidden)
			.scrollIndicators(.never)
			.autocorrectionDisabled()
			.frame(width: max(editor.frame.width, 24), height: max(editor.frame.height, 18))
			.border(Color.accentColor, width: contrast == .increased ? 2 : 1)
			.focused($textFocused)
			.offset(x: origin.x + editor.frame.x, y: origin.y + editor.frame.y)
			.accessibilityLabel(Text(Strings.textBlock))
			.accessibilityIdentifier("textBlockEditor")
			.onAppear {
				textFocused = true
			}
			.onExitCommand {
				presentation.cancelTextEditing()
				focused = true
			}
			.onChange(of: textFocused) { _, focused in
				// Clicking elsewhere ends the text.
				if !focused, presentation.textEditor != nil {
					presentation.endTextEditing()
				}
			}
	}

	/// White pages, the grid and the page breaks.
	private func drawPaper(_ settings: PresentationSettings, origin: CGPoint, in context: inout GraphicsContext) {
		let pages = viewRect(settings.pagesRect, origin: origin)
		context.fill(Path(pages), with: .color(.white))
		let increased = contrast == .increased
		context.stroke(Path(pages), with: .color(.black.opacity(increased ? 0.85 : 0.5)), lineWidth: 1)
		if settings.showGrid {
			var dots = Path()
			var x = pages.minX
			while x <= pages.maxX + 0.01 {
				var y = pages.minY
				while y <= pages.maxY + 0.01 {
					dots.addRect(CGRect(x: x - 0.5, y: y - 0.5, width: 1, height: 1))
					y += settings.gridHeight
				}
				x += settings.gridWidth
			}
			context.fill(dots, with: .color(.black.opacity(0.3)))
		}
		if settings.showPageBreaks {
			var breaks = Path()
			for column in 1..<max(settings.horizontalPages, 1) {
				let x = pages.minX + CGFloat(column) * settings.pageWidth
				breaks.move(to: CGPoint(x: x, y: pages.minY))
				breaks.addLine(to: CGPoint(x: x, y: pages.maxY))
			}
			for row in 1..<max(settings.verticalPages, 1) {
				let y = pages.minY + CGFloat(row) * settings.pageHeight
				breaks.move(to: CGPoint(x: pages.minX, y: y))
				breaks.addLine(to: CGPoint(x: pages.maxX, y: y))
			}
			context.stroke(breaks, with: .color(.black.opacity(increased ? 0.9 : 0.6)), style: StrokeStyle(lineWidth: increased ? 1.5 : 1, dash: [4, 3]))
		}
	}

	/// Frames of selected objects, handles of the one selected object and
	/// the selection rectangle.
	private func drawSelection(_ objects: [PresentationObject], origin: CGPoint, in context: inout GraphicsContext) {
		let selected = Set(presentation.selectedIDs)
		let shown = objects.filter { selected.contains($0.id) }
		let accent = Color.accentColor
		for object in shown where object.endPoints == nil {
			context.stroke(Path(viewRect(object.frame, origin: origin)), with: .color(accent), style: StrokeStyle(lineWidth: contrast == .increased ? 2 : 1, dash: [3, 2]))
		}
		if shown.count == 1, let object = shown.first {
			for handle in ObjectGeometry.handles(of: object) {
				let point = ObjectGeometry.position(of: handle, on: object)
				let rect = CGRect(x: point.x + origin.x - Self.handleSize / 2, y: point.y + origin.y - Self.handleSize / 2, width: Self.handleSize, height: Self.handleSize)
				context.fill(Path(rect), with: .color(.white))
				context.stroke(Path(rect), with: .color(accent), lineWidth: 1)
			}
		}
		if let marquee = presentation.preview.marquee {
			let rect = viewRect(marquee, origin: origin)
			context.fill(Path(rect), with: .color(accent.opacity(0.1)))
			context.stroke(Path(rect), with: .color(accent), lineWidth: 1)
		}
	}

	/// An element for each object, bottom to top, with commands VoiceOver
	/// reaches instead of dragging.
	private func accessibilityLayer(_ objects: [PresentationObject], origin: CGPoint) -> some View {
		let selected = Set(presentation.selectedIDs)
		return ForEach(Array(objects.enumerated()), id: \.element.id) { index, object in
			let rect = viewRect(object.frame, origin: origin).insetBy(dx: -2, dy: -2)
			Color.clear
				.frame(width: rect.width, height: rect.height)
				.accessibilityElement()
				.accessibilityLabel(Text(Strings.objectKindName(object, model: document.model)))
				.accessibilityValue(accessibilityValue(of: object))
				.accessibilityAddTraits(selected.contains(object.id) ? [.isSelected] : [])
				.accessibilityIdentifier("object:\(index + 1)")
				.accessibilityAction {
					presentation.select([object.id])
				}
				.accessibilityAction(named: Text(Strings.objectMoveLeft)) {
					presentation.move(object.id, dx: -10, dy: 0)
				}
				.accessibilityAction(named: Text(Strings.objectMoveRight)) {
					presentation.move(object.id, dx: 10, dy: 0)
				}
				.accessibilityAction(named: Text(Strings.objectMoveUp)) {
					presentation.move(object.id, dx: 0, dy: -10)
				}
				.accessibilityAction(named: Text(Strings.objectMoveDown)) {
					presentation.move(object.id, dx: 0, dy: 10)
				}
				.accessibilityActions {
					if object.isText {
						Button {
							presentation.beginEditingText(object.id)
							textFocused = true
						} label: {
							Text(Strings.editText)
						}
					}
					if object.chart != nil {
						Button {
							presentation.beginEditingChartTitle(object.id)
						} label: {
							Text(Strings.editChartTitle)
						}
					}
					if let hotview = object.hotview ?? object.chart?.link {
						Button {
							session.showSource(of: hotview)
						} label: {
							Text(Strings.showHotviewSource)
						}
					}
				}
				.accessibilityAction(named: Text(Strings.bringToFront)) {
					presentation.perform(on: object.id) { $0.bringToFront() }
				}
				.accessibilityAction(named: Text(Strings.sendToBack)) {
					presentation.perform(on: object.id) { $0.sendToBack() }
				}
				.accessibilityAction(named: Text(Strings.menuDelete)) {
					presentation.perform(on: object.id) { $0.deleteSelection() }
				}
				.allowsHitTesting(false)
				.position(x: rect.midX, y: rect.midY)
		}
	}
}
