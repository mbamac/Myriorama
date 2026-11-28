// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import MyrioramaCore
import OSLog
import SwiftUI
import UniformTypeIdentifiers

/// The window of a model: Browser sidebar, the data pane over the formula
/// pane, and the status bar.
struct DocumentWindow: View {
	let document: MyrioramaDocument
	/// A further window of the document (`Open in New Window`) showing this
	/// part; `nil` for the document's own window.
	let part: PartWindowValue?
	@Environment(\.undoManager) private var undoManager
	@Environment(\.appearsActive) private var appearsActive
	@State private var session: WorksheetSession
	@SceneStorage("formulaPaneHeight") private var formulaPaneHeight = 120.0
	@SceneStorage("formulaPaneVisible") private var formulaPaneVisible = true
	@SceneStorage("inspectorVisible") private var inspectorVisible = false
	/// The part shown, by identifier, so a restored window shows it again.
	@SceneStorage("partWorksheet") private var storedWorksheet = ""
	@SceneStorage("partView") private var storedView = ""
	/// The presentation shown instead of the view; empty for none.
	@SceneStorage("partPresentation") private var storedPresentation = ""

	init(document: MyrioramaDocument, part: PartWindowValue? = nil) {
		self.document = document
		self.part = part
		_session = State(initialValue: WorksheetSession(document: document))
	}

	var body: some View {
		let worksheet = session.worksheet
		let view = session.view
		NavigationSplitView {
			BrowserSidebar(document: document, session: session)
				.navigationSplitViewColumnWidth(min: 160, ideal: 200)
		} detail: {
			VStack(spacing: 0) {
				if session.showsPresentation {
					PresentationPane(document: document, session: session, presentation: session.presentation, revision: document.revision)
				} else {
					PaneSplit(bottomHeight: $formulaPaneHeight, bottomVisible: $session.formulaPaneVisible) {
						DataPane(worksheet: worksheet, view: view, layout: session.layout, revision: document.revision, session: session)
					} bottom: {
						FormulaPane(worksheet: worksheet, revision: document.revision, session: session)
					}
				}
				Divider()
				StatusBar(session: session)
			}
			.inspector(isPresented: $session.inspectorVisible) {
				Group {
					if session.showsPresentation {
						PresentationInspector(session: session)
					} else {
						ModelInspector(session: session)
					}
				}
			}
		}
		.navigationSubtitle(session.presentation.presentation.map { Text(verbatim: $0.name) } ?? Text(Strings.partTitle(worksheet: worksheet.name, view: view.name)))
		// Not customizable: with `.toolbar(id:)` a second document window
		// (a tab) threw inside AppKit while laying out its toolbar, with the
		// system sidebar toggle as well as without it.
		.toolbar {
			if session.showsPresentation {
				presentationToolbar
			} else {
				viewToolbar
			}
		}
		.sheet(isPresented: $session.createItemsRequested) {
			CreateItemsSheet(session: session)
		}
		.sheet(item: $session.groupSummaryRequest) { request in
			GroupSummarySheet(session: session, request: request)
		}
		.sheet(isPresented: $session.functionsRequested, onDismiss: session.functionsClosed) {
			FunctionsSheet(session: session)
		}
		.sheet(isPresented: $session.clearRequested) {
			ClearSheet(session: session)
		}
		.sheet(isPresented: $session.editFormatsRequested) {
			EditFormatsSheet(session: session)
		}
		.sheet(isPresented: $session.pasteSpecialRequested) {
			PasteSpecialSheet(session: session)
		}
		.sheet(isPresented: $session.dataFillRequested) {
			DataFillSheet(session: session)
		}
		.sheet(isPresented: $session.sortItemsRequested) {
			SortItemsSheet(session: session)
		}
		.fileImporter(isPresented: $session.importTextRequested, allowedContentTypes: [.plainText, .commaSeparatedText, .tabSeparatedText, .text]) { result in
			session.openTextFile(result)
		}
		.sheet(item: $session.textImport) { request in
			ImportTextSheet(session: session, request: request)
		}
		.sheet(isPresented: $session.exportTextRequested) {
			ExportTextSheet(session: session)
		}
		.sheet(isPresented: $session.hotviewRequested) {
			HotviewTargetSheet(session: session, makesChart: false)
		}
		.sheet(isPresented: $session.chartRequested) {
			HotviewTargetSheet(session: session, makesChart: true)
		}
		.sheet(isPresented: Binding { session.presentation.pasteSpecialRequested } set: { session.presentation.pasteSpecialRequested = $0 }) {
			PresentationPasteSheet(session: session)
		}
		.focusedSceneValue(\.worksheetSession, session)
		.sharesUndo(of: part == nil ? nil : document)
		.onAppear {
			if part == nil {
				// Edits register with the document's window; further
				// windows take its manager (`sharesUndo`).
				document.undoManager = undoManager
				document.hasDocumentWindow = true
				OpenDocuments.shared.register(document)
			}
			session.formulaPaneVisible = formulaPaneVisible
			session.inspectorVisible = inspectorVisible
			showStoredPart()
			document.window(session.windowID, shows: session.viewID, of: session.worksheetID)
		}
		.onChange(of: appearsActive) { _, active in
			// The view of the window used last is the one previews of the
			// saved file show.
			if active, session.showsView {
				document.window(session.windowID, shows: session.viewID, of: session.worksheetID)
			}
		}
		.onDisappear {
			document.window(session.windowID, shows: nil)
			if part == nil {
				document.hasDocumentWindow = false
			}
		}
		.onChange(of: session.viewID) {
			storedWorksheet = session.worksheetID.uuid.uuidString
			storedView = session.viewID.uuid.uuidString
		}
		.onChange(of: session.presentation.presentationID) { _, presentation in
			storedPresentation = presentation?.uuid.uuidString ?? ""
		}
		// Restored scene values may arrive after the window appeared; the
		// window's own writes name the part already shown.
		.onChange(of: storedView) {
			showStoredPart()
		}
		.onChange(of: storedPresentation) {
			showStoredPart()
		}
		.onChange(of: formulaPaneVisible) { _, visible in
			session.formulaPaneVisible = visible
		}
		.onChange(of: inspectorVisible) { _, visible in
			session.inspectorVisible = visible
		}
		.onChange(of: document.revision) {
			session.documentDidChange()
		}
		.onChange(of: undoManager) { _, manager in
			if part == nil {
				document.undoManager = manager
			}
		}
		.onChange(of: session.formulaPaneVisible) { _, visible in
			formulaPaneVisible = visible
		}
		.onChange(of: session.inspectorVisible) { _, visible in
			inspectorVisible = visible
		}
	}
}

extension DocumentWindow {
	/// Restoring the window's part, read with `log show --predicate
	/// 'subsystem == "org.bartosiak.Myriorama" AND category == "Window"' --debug`.
	private static let log = Logger(subsystem: "org.bartosiak.Myriorama", category: "Window")

	/// Shows the part the window was opened for or last showed, if it is
	/// still in the model.
	private func showStoredPart() {
		if let part {
			session.showView(part.view, of: part.worksheet)
			if let presentation = part.presentation {
				session.showPresentation(presentation)
			}
			return
		}
		if let presentation = UUID(uuidString: storedPresentation).map({ PresentationID(uuid: $0) }), document.model.presentation(presentation) != nil {
			if let worksheet = UUID(uuidString: storedWorksheet).map({ WorksheetID(uuid: $0) }),
				let view = UUID(uuidString: storedView).map({ ViewID(uuid: $0) }),
				document.model.worksheet(worksheet)?.view(view) != nil
			{
				session.showView(view, of: worksheet)
			}
			session.showPresentation(presentation)
			return
		}
		guard let worksheet = UUID(uuidString: storedWorksheet).map({ WorksheetID(uuid: $0) }),
			let view = UUID(uuidString: storedView).map({ ViewID(uuid: $0) }),
			document.model.worksheet(worksheet)?.view(view) != nil
		else {
			Self.log.debug("stored part not shown: \(storedView, privacy: .public)")
			return
		}
		Self.log.debug("stored part shown: \(storedView, privacy: .public)")
		session.showView(view, of: worksheet)
	}
}

extension DocumentWindow {
	/// Toolbar of a view: commands of the selection in the data pane.
	@ToolbarContentBuilder
	fileprivate var viewToolbar: some ToolbarContent {
		Group {
			ToolbarItem {
				Button {
					session.beginFormulaFromSelection()
				} label: {
					Label {
						Text(Strings.toolbarNewFormula)
					} icon: {
						Image(systemName: "function")
					}
				}
				.help(Text(Strings.toolbarNewFormula))
				.accessibilityIdentifier("toolbar.newFormula")
				.disabled(session.formulaEditor != nil)
			}
			ToolbarItem {
				Button {
					session.addItem(before: false)
				} label: {
					Label {
						Text(Strings.addItem)
					} icon: {
						Image(systemName: "plus.rectangle")
					}
				}
				.help(Text(Strings.addItem))
				.accessibilityIdentifier("toolbar.addItem")
				.disabled(!session.canAddItem)
			}
			ToolbarItem {
				Button {
					session.addCategory()
				} label: {
					Label {
						Text(Strings.addCategory)
					} icon: {
						Image(systemName: "rectangle.stack.badge.plus")
					}
				}
				.help(Text(Strings.addCategory))
				.accessibilityIdentifier("toolbar.addCategory")
				.disabled(!session.canAddCategory)
			}
			ToolbarItem {
				Button {
					session.createItemGroup()
				} label: {
					Label {
						Text(Strings.toolbarGroup)
					} icon: {
						Image(systemName: "square.on.square")
					}
				}
				.help(Text(Strings.toolbarGroup))
				.accessibilityIdentifier("toolbar.group")
				.disabled(!session.canCreateItemGroup)
			}
			ToolbarItem {
				Button {
					session.requestGroupSummary()
				} label: {
					Label {
						Text(Strings.toolbarGroupSummary)
					} icon: {
						Image(systemName: "sum")
					}
				}
				.help(Text(Strings.toolbarGroupSummary))
				.accessibilityIdentifier("toolbar.groupSummary")
				.disabled(!session.canAddGroupSummary)
			}
			ToolbarSpacer(.fixed)
			ToolbarItem {
				emphasisButton(.bold, Strings.bold, image: "bold")
			}
			ToolbarItem {
				emphasisButton(.italic, Strings.italic, image: "italic")
			}
			ToolbarItem {
				emphasisButton(.underline, Strings.underline, image: "underline")
			}
			ToolbarItem {
				Menu {
					NumberFormatMenuItems(session: session)
				} label: {
					Label {
						Text(Strings.numberFormatMenu)
					} icon: {
						Image(systemName: "number")
					}
				}
				.help(Text(Strings.numberFormatMenu))
				.accessibilityIdentifier("toolbar.numberFormat")
				.disabled(!session.canStyle)
			}
		}
		ToolbarSpacer(.fixed)
		ToolbarItem {
			Button {
				session.hideItems()
			} label: {
				Label {
					Text(Strings.hideItems)
				} icon: {
					Image(systemName: "eye.slash")
				}
			}
			.help(Text(Strings.hideItems))
			.accessibilityIdentifier("toolbar.hideItems")
			.disabled(!session.canHideItems)
		}
		ToolbarItem {
			Button {
				session.showAll()
			} label: {
				Label {
					Text(Strings.showAll)
				} icon: {
					Image(systemName: "eye")
				}
			}
			.help(Text(Strings.showAll))
			.accessibilityIdentifier("toolbar.showAll")
			.disabled(!session.canShowAll)
		}
		ToolbarItem {
			Button {
				session.addView()
			} label: {
				Label {
					Text(Strings.newView)
				} icon: {
					Image(systemName: "rectangle.on.rectangle")
				}
			}
			.help(Text(Strings.newView))
			.accessibilityIdentifier("toolbar.newView")
			.disabled(!session.canAddView)
		}
		ToolbarItem {
			Button {
				session.requestHotview()
			} label: {
				Label {
					Text(Strings.toolbarHotview)
				} icon: {
					Image(systemName: "rectangle.inset.filled.and.person.filled")
				}
			}
			.help(Text(Strings.createHotview))
			.accessibilityIdentifier("toolbar.hotview")
			.disabled(!session.canCreateHotview)
		}
		inspectorItem
	}

	@ToolbarContentBuilder
	fileprivate var inspectorItem: some ToolbarContent {
		ToolbarItem {
			Button {
				// The inspector slides in and out as the system's do.
				withAnimation {
					session.inspectorVisible.toggle()
				}
			} label: {
				Label {
					Text(Strings.toolbarInspector)
				} icon: {
					Image(systemName: "sidebar.trailing")
				}
			}
			.help(Text(session.inspectorVisible ? Strings.hideInspector : Strings.showInspector))
			.accessibilityIdentifier("toolbar.inspector")
		}
	}

	/// Toolbar of a presentation: the drawing tools and the commands of
	/// the selected objects.
	@ToolbarContentBuilder
	fileprivate var presentationToolbar: some ToolbarContent {
		Group {
			ToolbarItem {
				toolToggle(nil, Strings.toolSelect, image: "cursorarrow")
			}
			ToolbarItem {
				toolToggle(.line, Strings.toolLine, image: "line.diagonal")
			}
			ToolbarItem {
				toolToggle(.oval, Strings.toolOval, image: "circle")
			}
			ToolbarItem {
				toolToggle(.rectangle, Strings.toolRectangle, image: "rectangle")
			}
			ToolbarItem {
				toolToggle(.text, Strings.toolTextBlock, image: "character.textbox")
			}
		}
		ToolbarSpacer(.fixed)
		ToolbarItem {
			objectButton(Strings.bringToFront, image: "square.3.layers.3d.top.filled", identifier: "bringToFront", enabled: session.presentation.canBringToFront) {
				session.presentation.bringToFront()
			}
		}
		ToolbarItem {
			objectButton(Strings.sendToBack, image: "square.3.layers.3d.bottom.filled", identifier: "sendToBack", enabled: session.presentation.canSendToBack) {
				session.presentation.sendToBack()
			}
		}
		ToolbarItem {
			objectButton(Strings.groupObjects, image: "square.on.square", identifier: "groupObjects", enabled: session.presentation.canGroup) {
				session.presentation.group()
			}
		}
		ToolbarItem {
			objectButton(Strings.ungroupObjects, image: "square.on.square.dashed", identifier: "ungroupObjects", enabled: session.presentation.canUngroup) {
				session.presentation.ungroup()
			}
		}
		ToolbarSpacer(.fixed)
		Group {
			ToolbarItem {
				textEmphasisToggle(\.bold, Strings.bold, image: "bold", identifier: "bold")
			}
			ToolbarItem {
				textEmphasisToggle(\.italic, Strings.italic, image: "italic", identifier: "italic")
			}
			ToolbarItem {
				textEmphasisToggle(\.underline, Strings.underline, image: "underline", identifier: "underline")
			}
		}
		inspectorItem
	}

	/// A drawing tool; chosen with Option it stays after drawing.
	fileprivate func toolToggle(_ tool: DrawnKind?, _ title: LocalizedStringResource, image: String) -> some View {
		Toggle(isOn: Binding {
			session.presentation.tool == tool
		} set: { _ in
			session.presentation.choose(tool, keep: ClickModifiers.current.contains(.option))
		}) {
			Label {
				Text(title)
			} icon: {
				Image(systemName: image)
			}
		}
		.help(Text(title))
		.accessibilityIdentifier("toolbar.tool.\(tool?.rawValue ?? "select")")
	}

	fileprivate func objectButton(_ title: LocalizedStringResource, image: String, identifier: String, enabled: Bool, action: @escaping () -> Void) -> some View {
		Button(action: action) {
			Label {
				Text(title)
			} icon: {
				Image(systemName: image)
			}
		}
		.help(Text(title))
		.accessibilityIdentifier("toolbar.\(identifier)")
		.disabled(!enabled)
	}

	/// Bold, Italic and Underline of the selected text blocks.
	fileprivate func textEmphasisToggle(_ field: WritableKeyPath<ObjectStyle, Bool>, _ title: LocalizedStringResource, image: String, identifier: String) -> some View {
		let presentation = session.presentation
		return Toggle(isOn: Binding {
			presentation.textStyleSource?.style[keyPath: field] == true
		} set: { on in
			presentation.setTextStyle { $0[keyPath: field] = on }
		}) {
			Label {
				Text(title)
			} icon: {
				Image(systemName: image)
			}
		}
		.help(Text(title))
		.accessibilityIdentifier("toolbar.text.\(identifier)")
		.disabled(presentation.textStyleSource == nil)
	}
}

extension FocusedValues {
	@Entry var worksheetSession: WorksheetSession?
}

/// Message area of the status bar.
extension DocumentWindow {
	fileprivate func emphasisButton(_ emphasis: Emphasis, _ title: LocalizedStringResource, image: String) -> some View {
		Toggle(isOn: Binding { session.isOn(emphasis) } set: { _ in session.toggle(emphasis) }) {
			Label {
				Text(title)
			} icon: {
				Image(systemName: image)
			}
		}
		.help(Text(title))
		.accessibilityIdentifier("toolbar.\(emphasis)")
		.disabled(!session.canStyle)
	}
}

struct StatusBar: View {
	let session: WorksheetSession

	/// Extra space after the last control: the window's corner is rounded
	/// and resizes the window there.
	static let resizeCornerClearance: CGFloat = 14

	var body: some View {
		HStack(spacing: 8) {
			Text(verbatim: session.selectionName)
				.lineLimit(1)
				.truncationMode(.middle)
				.frame(minWidth: 80, maxWidth: 240, alignment: .leading)
				.accessibilityLabel(Text(Strings.selectionName))
				.accessibilityValue(Text(verbatim: session.selectionName))
				.accessibilityIdentifier("selectionName")
			Divider()
				.frame(height: 14)
			if session.showsView {
				StatusStyleMenus(session: session)
				Divider()
					.frame(height: 14)
			}
			if let pages = session.printedPageCount {
				// Read by the interface test of printing only.
				Text(verbatim: String(pages))
					.frame(width: 1, height: 1)
					// Fully transparent views leave accessibility.
					.opacity(0.01)
					.accessibilityIdentifier("printedPages")
			}
			if let message = session.message {
				Text(message.text)
					.lineLimit(1)
					.accessibilityIdentifier("statusMessage")
				if message.offersUndo {
					Button {
						session.undoFromMessage()
					} label: {
						Text(Strings.undo)
					}
					.controlSize(.small)
				}
			} else if let hint = session.hint {
				Text(hint)
					.lineLimit(1)
					.foregroundStyle(.secondary)
			}
			Spacer(minLength: 0)
			let cycles = session.cycleWorksheetNames
			if !cycles.isEmpty {
				let label = Strings.cycleIn(cycles.joined(separator: ", "))
				Button {
					session.showFirstCircularFormula()
				} label: {
					Label {
						Text(label)
					} icon: {
						Image(systemName: "arrow.triangle.2.circlepath")
							.foregroundStyle(.orange)
					}
					.labelStyle(.iconOnly)
				}
				.buttonStyle(.borderless)
				.help(Text(label))
				.accessibilityLabel(Text(label))
				.accessibilityIdentifier("cycleIndicator")
			}
			if session.calculation.hasWarnings(session.worksheet) {
				Button {
					session.showFirstFormulaWarning()
				} label: {
					Image(systemName: "exclamationmark.triangle.fill")
						.foregroundStyle(.yellow)
				}
				.buttonStyle(.borderless)
				.help(Text(Strings.formulaWarnings))
				.accessibilityLabel(Text(Strings.formulaWarnings))
				.accessibilityIdentifier("formulaWarnings")
			}
			if session.overlappingFormula != nil {
				FormulaOverlapButton(session: session)
			}
			CalcButton(session: session)
				// Clear of the window's rounded corner, where the pointer
				// resizes the window.
				.padding(.trailing, Self.resizeCornerClearance)
		}
		.font(.callout)
		.padding(.horizontal, 8)
		.frame(height: 22)
		// VoiceOver users hear the result of the last action without
		// moving to the status bar.
		.onChange(of: session.message) { _, message in
			if let message {
				AccessibilityNotification.Announcement(AttributedString(localized: message.text)).post()
			}
		}
		.accessibilityElement(children: .contain)
		.accessibilityLabel(Text(Strings.statusBar))
	}
}

/// Top and bottom panes with a draggable divider. Dragging the divider to
/// the edge collapses the bottom pane; double-clicking it collapses or
/// restores the pane.
struct PaneSplit<Top: View, Bottom: View>: View {
	@Binding var bottomHeight: Double
	@Binding var bottomVisible: Bool
	@ViewBuilder let top: Top
	@ViewBuilder let bottom: Bottom

	private static var minimumHeight: Double { 40 }
	@State private var dragStart: Double?

	var body: some View {
		GeometryReader { geometry in
			VStack(spacing: 0) {
				top
					.frame(maxHeight: .infinity)
				divider(total: geometry.size.height)
				if bottomVisible {
					bottom
						.frame(height: min(bottomHeight, max(geometry.size.height - Self.minimumHeight, 0)))
				}
			}
		}
	}

	private func divider(total: CGFloat) -> some View {
		Rectangle()
			.fill(.separator)
			.frame(height: 1)
			.frame(maxWidth: .infinity)
			.padding(.vertical, 3)
			.contentShape(Rectangle())
			.pointerStyle(.rowResize)
			.gesture(TapGesture(count: 2).onEnded {
				bottomVisible.toggle()
			})
			.gesture(DragGesture(minimumDistance: 2, coordinateSpace: .global).onChanged { drag in
				let start = dragStart ?? (bottomVisible ? bottomHeight : 0)
				dragStart = start
				let proposed = start - drag.translation.height
				if proposed < Self.minimumHeight {
					bottomVisible = false
				} else {
					bottomVisible = true
					bottomHeight = min(proposed, total - Self.minimumHeight)
				}
			}.onEnded { _ in
				dragStart = nil
			})
			.accessibilityElement()
			.accessibilityLabel(Text(Strings.paneDivider))
			.accessibilityAddTraits(.isButton)
			.accessibilityAction {
				bottomVisible.toggle()
			}
	}
}
