// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import MyrioramaCore
import SwiftUI

@main
struct MyrioramaApp: App {
	init() {
		TextInputDefaults.register()
		#if os(macOS)
		DocumentTabbingDefaults.register()
		WindowRestorationDefaults.apply()
		#endif
	}

	var body: some Scene {
		#if os(macOS)
		documents
			// Room for a sizeable part of a worksheet; restored windows keep
			// their own size. Document windows ignore `defaultSize` alone, so
			// the placement gives the size directly, limited to the screen.
			.defaultSize(width: 1200, height: 800)
			.defaultWindowPlacement { _, context in
				let screen = context.defaultDisplay.visibleRect.size
				return WindowPlacement(size: CGSize(width: min(1200, screen.width), height: min(800, screen.height)))
			}
		partWindows
		functionsReference
		Settings {
			SettingsView()
		}
		about
		license
		#else
		documents
		partWindows
		functionsReference
		#endif
	}

	/// Further windows of open documents, each showing one part.
	private var partWindows: some Scene {
		WindowGroup(for: PartWindowValue.self) { $value in
			PartWindow(value: value)
		}
		.commandsRemoved()
	}

	#if os(macOS)
	/// Not restored after a restart and not listed in the Window menu.
	private var about: some Scene {
		Window(Text(Strings.aboutCommand), id: AboutWindow.windowID) {
			AboutWindow()
				.ignoresSafeArea()
				.containerBackground(.clear, for: .window)
				.modifier(AppearanceModifier())
		}
		.windowStyle(.hiddenTitleBar)
		.defaultSize(width: AboutWindow.size.width, height: AboutWindow.size.height)
		.restorationBehavior(.disabled)
		.defaultWindowPlacement { _, _ in
			WindowPlacement(.center)
		}
		.commandsRemoved()
	}

	private var license: some Scene {
		Window(Text(Strings.licenseTitle), id: LicenseWindow.windowID) {
			LicenseWindow()
				.modifier(AppearanceModifier())
		}
		.defaultSize(width: LicenseWindow.defaultSize.width, height: LicenseWindow.defaultSize.height)
		.windowResizability(.contentMinSize)
		.restorationBehavior(.disabled)
		.commandsRemoved()
	}
	#endif

	private var functionsReference: some Scene {
		Window(Text(Strings.functionsReference), id: FunctionsReference.windowID) {
			FunctionsReference()
				.modifier(AppearanceModifier())
		}
		.defaultSize(width: 620, height: 440)
		.windowResizability(.contentSize)
		.commandsRemoved()
	}

	private var documents: some Scene {
		DocumentGroup(newDocument: { MyrioramaDocument() }) { file in
			// Reverting to a saved version reads a new document object; the
			// window's session belongs to the old one, so it starts over.
			#if os(macOS)
			DocumentWindow(document: file.document)
				.id(ObjectIdentifier(file.document))
				.modifier(AppearanceModifier())
				.opensAsDocumentTab()
				.onChange(of: file.fileURL, initial: true) {
					file.document.directory = file.fileURL?.deletingLastPathComponent().path
					file.document.fileName = file.fileURL?.deletingPathExtension().lastPathComponent
				}
			#else
			DocumentWindow(document: file.document)
				.id(ObjectIdentifier(file.document))
				.modifier(AppearanceModifier())
				.onChange(of: file.fileURL, initial: true) {
					file.document.directory = file.fileURL?.deletingLastPathComponent().path
					file.document.fileName = file.fileURL?.deletingPathExtension().lastPathComponent
				}
			#endif
		}
		.commands {
			#if os(macOS)
			AboutCommands()
			#endif
			WorksheetCommands()
			FormatCommands()
			PresentationMenuCommands()
			FunctionsReferenceCommands()
			SampleModelCommands()
		}
	}
}

/// Menu commands acting on the selection of the focused window. Return,
/// Shift-Return and Delete reach the same actions from the grid's own key
/// handling; they are not menu key equivalents, which would take these keys
/// from text fields.
struct WorksheetCommands: Commands {
	@FocusedValue(\.worksheetSession) private var session
	@Environment(\.openWindow) private var openWindow

	/// The window's session while it shows a view; commands of cells,
	/// items and formulas are off in a presentation.
	private var viewSession: WorksheetSession? {
		session?.showsView == true ? session : nil
	}

	/// The presentation the window shows.
	private var presentation: PresentationSession? {
		session?.showsPresentation == true ? session?.presentation : nil
	}

	var body: some Commands {
		CommandGroup(replacing: .importExport) {
			Button {
				session?.importTextRequested = true
			} label: {
				Text(Strings.importTextCommand)
			}
			.disabled(session == nil)
			Button {
				session?.exportTextRequested = true
			} label: {
				Text(Strings.exportTextCommand)
			}
			.disabled(session == nil)
		}
		CommandGroup(replacing: .printItem) {
			#if os(macOS)
			Button {
				if let session {
					PrintPanels.pageSetup(for: session)
				}
			} label: {
				Text(Strings.pageSetupCommand)
			}
			.keyboardShortcut("p", modifiers: [.shift, .command])
			.disabled(session == nil)
			Button {
				if let session {
					PrintPanels.print(for: session)
				}
			} label: {
				Text(Strings.printCommand)
			}
			.keyboardShortcut("p", modifiers: .command)
			.disabled(session == nil)
			#endif
		}
		CommandGroup(after: .pasteboard) {
			Button {
				if let presentation {
					presentation.pasteSpecialRequested = true
				} else {
					viewSession?.pasteSpecialRequested = true
				}
			} label: {
				Text(Strings.pasteSpecialCommand)
			}
			.keyboardShortcut("v", modifiers: [.option, .command])
			.disabled(presentation != nil ? session?.canPasteIntoPresentation != true : viewSession?.canPasteSpecial != true)
			Button {
				viewSession?.clearRequested = true
			} label: {
				Text(Strings.clearCommand)
			}
			.keyboardShortcut(.delete, modifiers: [.option, .command])
			.disabled(viewSession?.canClear != true)
			Button {
				if let presentation {
					presentation.deleteSelection()
				} else {
					viewSession?.deleteSelection()
				}
			} label: {
				Text(presentation != nil ? Strings.menuDelete : viewSession?.deleteCommandName ?? Strings.deleteItem)
			}
			.disabled(presentation != nil ? presentation?.hasSelection != true : viewSession?.canDelete != true)
			Divider()
			Button {
				viewSession?.restrictItemSelection(to: .namesOnly)
			} label: {
				Text(Strings.selectItemNames)
			}
			.disabled(viewSession?.selectedItems == nil)
			Button {
				viewSession?.restrictItemSelection(to: .cellsOnly)
			} label: {
				Text(Strings.selectCellsOnly)
			}
			.disabled(viewSession?.selectedItems == nil)
			Divider()
			Button {
				viewSession?.addItem(before: false)
			} label: {
				Text(Strings.addItem)
			}
			.disabled(viewSession?.canAddItem != true)
			Button {
				viewSession?.addItem(before: true)
			} label: {
				Text(Strings.addItemBefore)
			}
			.disabled(viewSession?.canAddItem != true)
			Button {
				viewSession?.addCategory()
			} label: {
				Text(Strings.addCategory)
			}
			.disabled(viewSession?.canAddCategory != true)
			Button {
				viewSession?.beginEditing()
			} label: {
				Text(Strings.editSelection)
			}
			.disabled(viewSession == nil || viewSession?.editor != nil)
		}
		CommandMenu(Text(Strings.createMenu)) {
			Button {
				session?.addWorksheet()
			} label: {
				Text(Strings.createWorksheet)
			}
			.disabled(session == nil)
			Button {
				viewSession?.addView()
			} label: {
				Text(Strings.createView)
			}
			.disabled(viewSession?.canAddView != true)
			Button {
				viewSession?.beginFormulaFromSelection()
			} label: {
				Text(Strings.createFormula)
			}
			.keyboardShortcut("f", modifiers: [.shift, .command])
			.disabled(viewSession == nil || viewSession?.formulaEditor != nil)
			Button {
				viewSession?.addCategory()
			} label: {
				Text(Strings.createCategory)
			}
			.disabled(viewSession?.canAddCategory != true)
			Button {
				viewSession?.createItemGroup()
			} label: {
				Text(Strings.itemGroup)
			}
			.keyboardShortcut("g", modifiers: [.option, .command])
			.disabled(viewSession?.canCreateItemGroup != true)
			Button {
				viewSession?.createItemsRequested = true
			} label: {
				Text(Strings.createItems)
			}
			.disabled(viewSession?.canAddItem != true)
			Divider()
			Button {
				session?.addPresentation()
			} label: {
				Text(Strings.createPresentation)
			}
			.disabled(session == nil)
			Button {
				viewSession?.requestChart()
			} label: {
				Text(Strings.createChart)
			}
			.disabled(viewSession?.canCreateChart != true)
			Button {
				viewSession?.requestHotview()
			} label: {
				Text(Strings.createHotview)
			}
			.disabled(viewSession?.canCreateHotview != true)
			Menu {
				ForEach(DrawnKind.allCases, id: \.self) { kind in
					Button {
						presentation?.choose(kind)
					} label: {
						Text(Strings.drawCommand(kind))
					}
				}
			} label: {
				Text(Strings.drawMenu)
			}
			.disabled(presentation == nil)
		}
		CommandMenu(Text(Strings.worksheetMenu)) {
			Button {
				viewSession?.requestGroupSummary()
			} label: {
				Text(Strings.addGroupSummary)
			}
			.disabled(viewSession?.canAddGroupSummary != true)
			Button {
				viewSession?.setGroupCollapsed(true)
			} label: {
				Text(Strings.collapseGroup)
			}
			.disabled(viewSession?.canCollapseGroup != true)
			Button {
				viewSession?.setGroupCollapsed(false)
			} label: {
				Text(Strings.expandGroup)
			}
			.disabled(viewSession?.canExpandGroup != true)
			Button {
				viewSession?.ungroupItems()
			} label: {
				Text(Strings.ungroupItems)
			}
			.disabled(viewSession?.canUngroup != true)
			Divider()
			Button {
				viewSession?.hideItems()
			} label: {
				Text(Strings.hideItems)
			}
			.keyboardShortcut("h", modifiers: [.shift, .command])
			.disabled(viewSession?.canHideItems != true)
			Button {
				viewSession?.showItems()
			} label: {
				Text(Strings.showItems)
			}
			.disabled(viewSession?.canShowItems != true)
			Button {
				viewSession?.showAll()
			} label: {
				Text(Strings.showAll)
			}
			.disabled(viewSession?.canShowAll != true)
			Divider()
			Button {
				viewSession?.dataFillRequested = true
			} label: {
				Text(Strings.dataFillCommand)
			}
			.disabled(viewSession?.canDataFill != true)
			Button {
				viewSession?.beginSortItems()
			} label: {
				Text(Strings.sortItemsCommand)
			}
			.disabled(viewSession?.canSortItems != true)
			Divider()
			Button {
				viewSession?.checkFormulas()
			} label: {
				Text(Strings.checkFormulas)
			}
			.keyboardShortcut("k", modifiers: .command)
			.disabled(viewSession?.canCheckFormulas != true)
			Button {
				viewSession?.mark()
			} label: {
				Text(viewSession?.markCommandName ?? Strings.markFormulas)
			}
			.keyboardShortcut("m", modifiers: [.shift, .command])
			.disabled(viewSession?.canMark != true)
			Button {
				session?.recalculate()
			} label: {
				Text(Strings.recalculate)
			}
			.keyboardShortcut("=", modifiers: .command)
			.disabled(session == nil)
			Divider()
			Button {
				viewSession?.addPageBreak()
			} label: {
				Text(Strings.addPageBreak)
			}
			.disabled(viewSession?.canAddPageBreak != true)
			Button {
				viewSession?.clearPageBreak()
			} label: {
				Text(Strings.clearPageBreak)
			}
			.disabled(viewSession?.canClearPageBreak != true)
			Divider()
			Button {
				viewSession?.editFormatsRequested = true
			} label: {
				Text(Strings.editFormats)
			}
			.disabled(viewSession == nil)
		}
		CommandGroup(before: .windowArrangement) {
			Button {
				if let session {
					openWindow(value: PartWindowValue(document: session.document.identity, worksheet: session.worksheetID, view: session.viewID, presentation: session.presentation.presentationID))
				}
			} label: {
				Text(Strings.openInNewWindow)
			}
			.disabled(session == nil)
		}
		CommandGroup(after: .sidebar) {
			Button {
				viewSession?.formulaPaneVisible.toggle()
			} label: {
				Text(viewSession?.formulaPaneVisible == false ? Strings.showFormulaPane : Strings.hideFormulaPane)
			}
			.keyboardShortcut("p", modifiers: [.option, .command])
			.disabled(viewSession == nil)
			Button {
				withAnimation {
					session?.inspectorVisible.toggle()
				}
			} label: {
				Text(session?.inspectorVisible == true ? Strings.hideInspector : Strings.showInspector)
			}
			.keyboardShortcut("i", modifiers: [.option, .command])
			.disabled(session == nil)
		}
	}
}

/// The `Presentation` menu, after `Format`: always there, its commands
/// off while the window shows a view.
struct PresentationMenuCommands: Commands {
	@FocusedValue(\.worksheetSession) private var session

	private var presentation: PresentationSession? {
		session?.showsPresentation == true ? session?.presentation : nil
	}

	var body: some Commands {
		CommandMenu(Text(Strings.presentationMenu)) {
			Button {
				presentation?.bringToFront()
			} label: {
				Text(Strings.bringToFront)
			}
			.keyboardShortcut("]", modifiers: [.option, .command])
			.disabled(presentation?.canBringToFront != true)
			Button {
				presentation?.sendToBack()
			} label: {
				Text(Strings.sendToBack)
			}
			.keyboardShortcut("[", modifiers: [.option, .command])
			.disabled(presentation?.canSendToBack != true)
			Button {
				presentation?.group()
			} label: {
				Text(Strings.groupObjects)
			}
			.keyboardShortcut("g", modifiers: [.control, .command])
			.disabled(presentation?.canGroup != true)
			Button {
				presentation?.ungroup()
			} label: {
				Text(Strings.ungroupObjects)
			}
			.keyboardShortcut("g", modifiers: [.control, .shift, .command])
			.disabled(presentation?.canUngroup != true)
			Divider()
			Toggle(isOn: Binding {
				presentation?.settings.showGrid == true
			} set: { on in
				guard let presentation else {
					return
				}
				var settings = presentation.settings
				settings.showGrid = on
				presentation.setSettings(settings)
			}) {
				Text(Strings.showGrid)
			}
			.disabled(presentation == nil)
			Toggle(isOn: Binding {
				presentation?.settings.alignToGrid == true
			} set: { on in
				guard let presentation else {
					return
				}
				var settings = presentation.settings
				settings.alignToGrid = on
				presentation.setSettings(settings)
			}) {
				Text(Strings.alignToGrid)
			}
			.disabled(presentation == nil)
		}
	}
}

/// `Help > Open Sample Model`: a copy of the sample model as a new, unsaved
/// document.
struct SampleModelCommands: Commands {
	@Environment(\.newDocument) private var newDocument

	var body: some Commands {
		CommandGroup(after: .help) {
			Button {
				guard let model = Model.sample() else {
					return
				}
				newDocument { MyrioramaDocument(model: model) }
			} label: {
				Text(Strings.openSampleModel)
			}
		}
	}
}

extension Model {
	/// The sample model from the program's bundle.
	nonisolated static func sample() -> Model? {
		guard let url = Bundle.main.url(forResource: "Tutorial", withExtension: "myriorama"),
			let data = try? Data(contentsOf: url)
		else {
			return nil
		}
		return try? FileFormat.decode(data)
	}
}

/// A further window of a document showing one part. When the document is
/// no longer open (it was closed, or the window comes back after a
/// restart before its document), the window closes.
struct PartWindow: View {
	let value: PartWindowValue?
	@Environment(\.dismissWindow) private var dismissWindow

	var body: some View {
		if let value, let document = OpenDocuments.shared.document(value.document), document.hasDocumentWindow {
			DocumentWindow(document: document, part: value)
				.navigationTitle(value.presentation.flatMap(document.model.presentation).map { Text(verbatim: $0.name) } ?? Text(Strings.partTitle(
					worksheet: document.model.worksheet(value.worksheet)?.name ?? "",
					view: document.model.worksheet(value.worksheet)?.view(value.view)?.name ?? ""
				)))
				.modifier(AppearanceModifier())
		} else {
			Color.clear
				.onAppear {
					dismissWindow()
				}
		}
	}
}
