// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import MyrioramaCore
import SwiftUI
import UniformTypeIdentifiers

extension UTType {
	/// A view copied in the Browser, pasted as a new worksheet.
	nonisolated static let myrioramaWorksheet = UTType(exportedAs: WorksheetPasteboard.typeIdentifier, conformingTo: .json)
}

/// Browser: the worksheets of the model and their views. A worksheet with
/// one view is a single line, `Worksheet · View`; with more, a line of its
/// own above its views.
struct BrowserSidebar: View {
	let document: MyrioramaDocument
	let session: WorksheetSession

	/// A part whose name is being typed.
	enum Part: Hashable {
		case worksheet(WorksheetID)
		case view(WorksheetID, ViewID)
		case presentation(PresentationID)
	}

	/// A line of the list that can be chosen.
	enum Choice: Hashable {
		case view(ViewID)
		case presentation(PresentationID)
	}

	@State private var renaming: Part?
	@State private var renameText = ""
	@State private var expanded: Set<WorksheetID> = []
	@FocusState private var renameFocused: Bool
	@Environment(\.openWindow) private var openWindow

	private var model: Model {
		document.model
	}

	/// Choosing a view or a presentation shows it in this window.
	private var selection: Binding<Choice?> {
		Binding {
			session.presentation.presentationID.map { .presentation($0) } ?? .view(session.viewID)
		} set: { choice in
			switch choice {
			case .view(let view):
				guard let worksheet = model.worksheets.first(where: { $0.view(view) != nil }) else {
					return
				}
				session.showView(view, of: worksheet.id)
			case .presentation(let presentation):
				session.showPresentation(presentation)
			case nil:
				break
			}
		}
	}

	var body: some View {
		List(selection: selection) {
			Section {
				ForEach(model.worksheets) { worksheet in
					if worksheet.views.count == 1 {
						viewRow(worksheet, worksheet.views[0], title: Text(Strings.partTitle(worksheet: worksheet.name, view: worksheet.views[0].name)), renames: .worksheet(worksheet.id))
					} else {
						DisclosureGroup(isExpanded: expansion(of: worksheet.id)) {
							ForEach(worksheet.views) { view in
								viewRow(worksheet, view, title: Text(verbatim: view.name), renames: .view(worksheet.id, view.id))
							}
						} label: {
							worksheetRow(worksheet)
						}
					}
				}
			} header: {
				Text(Strings.worksheets)
			}
			if !model.presentations.isEmpty {
				Section {
					ForEach(model.presentations) { presentation in
						presentationRow(presentation)
					}
				} header: {
					Text(Strings.presentations)
				}
			}
		}
		.onKeyPress(.return) {
			guard renaming == nil, let part = selectedPart else {
				return .ignored
			}
			beginRenaming(part)
			return .handled
		}
		.onDeleteCommand {
			guard renaming == nil else {
				return
			}
			if let presentation = session.presentation.presentationID {
				session.deletePresentation(presentation)
				return
			}
			guard let worksheet = session.document.model.worksheet(session.worksheetID) else {
				return
			}
			session.deleteView(session.viewID, of: worksheet.id)
		}
		.onCopyCommand {
			if session.showsView {
				session.copyView(session.viewID, of: session.worksheetID)
			}
			return []
		}
		.onPasteCommand(of: [.myrioramaWorksheet]) { _ in
			session.pasteWorksheet()
		}
		.contextMenu {
			Button {
				session.addWorksheet()
			} label: {
				Text(Strings.newWorksheet)
			}
			Button {
				session.addPresentation()
			} label: {
				Text(Strings.newPresentation)
			}
			pasteButton
		}
		.safeAreaInset(edge: .bottom) {
			HStack {
				Button {
					session.addWorksheet()
				} label: {
					Label {
						Text(Strings.newWorksheet)
					} icon: {
						Image(systemName: "plus")
					}
					.labelStyle(.iconOnly)
				}
				.buttonStyle(.borderless)
				.help(Text(Strings.newWorksheet))
				.accessibilityIdentifier("sidebar.newWorksheet")
				Spacer()
			}
			.padding(8)
		}
		.onChange(of: session.worksheetID, initial: true) { _, worksheet in
			// The worksheet of the view shown stays open in the list.
			expanded.insert(worksheet)
		}
	}

	/// The part Return renames: the view shown, or its worksheet when that
	/// is a single line.
	private var selectedPart: Part? {
		if let presentation = session.presentation.presentationID {
			return .presentation(presentation)
		}
		guard let worksheet = model.worksheet(session.worksheetID) else {
			return nil
		}
		return worksheet.views.count == 1 ? .worksheet(worksheet.id) : .view(worksheet.id, session.viewID)
	}

	private func expansion(of worksheet: WorksheetID) -> Binding<Bool> {
		Binding {
			expanded.contains(worksheet)
		} set: { open in
			if open {
				expanded.insert(worksheet)
			} else {
				expanded.remove(worksheet)
			}
		}
	}

	/// Whether another window of the document shows `view`.
	private func isOpenElsewhere(_ view: ViewID) -> Bool {
		document.openViews.contains { $0.key != session.windowID && $0.value == view }
	}

	@ViewBuilder
	private func viewRow(_ worksheet: Worksheet, _ view: SheetView, title: Text, renames part: Part) -> some View {
		// A single line `Worksheet · View` names both: Return and a double
		// click rename the worksheet, the menu either.
		let ownPart = Part.view(worksheet.id, view.id)
		Group {
			if let renaming, renaming == part || renaming == ownPart {
				renameField(renaming)
			} else {
				Label {
					HStack {
						title
						if isOpenElsewhere(view.id) {
							Spacer(minLength: 4)
							Image(systemName: "macwindow")
								.foregroundStyle(.secondary)
								.help(Text(Strings.openInAnotherWindow))
								.accessibilityLabel(Text(Strings.openInAnotherWindow))
						}
					}
				} icon: {
					Image(systemName: "tablecells")
				}
				.simultaneousGesture(TapGesture(count: 2).onEnded {
					beginRenaming(part)
				})
				.simultaneousGesture(TapGesture().modifiers(.command).onEnded {
					openInNewWindow(view.id, of: worksheet.id)
				})
				// The gestures' commands for VoiceOver.
				.accessibilityAction(named: Text(Strings.rename)) {
					beginRenaming(part)
				}
				.accessibilityAction(named: Text(Strings.openInNewWindow)) {
					openInNewWindow(view.id, of: worksheet.id)
				}
				.accessibilityActions {
					if part != ownPart {
						Button {
							beginRenaming(ownPart)
						} label: {
							Text(Strings.renameView)
						}
					}
				}
				// On the label only: on the row it would cover the name field's.
				.accessibilityIdentifier("view:" + worksheet.name + ":" + view.name)
			}
		}
		.tag(Choice.view(view.id))
		.contextMenu {
			Button {
				openInNewWindow(view.id, of: worksheet.id)
			} label: {
				Text(Strings.openInNewWindow)
			}
			Divider()
			Button {
				session.showView(view.id, of: worksheet.id)
				session.addView()
			} label: {
				Text(Strings.newView)
			}
			.disabled(!worksheet.canAddView)
			Button {
				session.duplicateWorksheet(worksheet.id)
			} label: {
				Text(Strings.duplicateWorksheet)
			}
			if part == ownPart {
				Button {
					beginRenaming(part)
				} label: {
					Text(Strings.rename)
				}
			} else {
				Button {
					beginRenaming(part)
				} label: {
					Text(Strings.renameWorksheet)
				}
				Button {
					beginRenaming(ownPart)
				} label: {
					Text(Strings.renameView)
				}
			}
			Divider()
			Button {
				session.copyView(view.id, of: worksheet.id)
			} label: {
				Text(Strings.menuCopy)
			}
			pasteButton
			Divider()
			Button {
				session.deleteView(view.id, of: worksheet.id)
			} label: {
				Text(Strings.menuDelete)
			}
			.disabled(!session.canDeleteView(of: worksheet.id))
		}
	}

	@ViewBuilder
	private func worksheetRow(_ worksheet: Worksheet) -> some View {
		Group {
			if renaming == .worksheet(worksheet.id) {
				renameField(.worksheet(worksheet.id))
			} else {
				Label {
					Text(verbatim: worksheet.name)
				} icon: {
					Image(systemName: "square.stack.3d.up")
				}
				.simultaneousGesture(TapGesture(count: 2).onEnded {
					beginRenaming(.worksheet(worksheet.id))
				})
				// The row cannot be selected, so its commands are actions too.
				.accessibilityAction(named: Text(Strings.rename)) {
					beginRenaming(.worksheet(worksheet.id))
				}
				.accessibilityAction(named: Text(Strings.menuDelete)) {
					session.deleteWorksheet(worksheet.id)
				}
				.accessibilityIdentifier("worksheet:" + worksheet.name)
			}
		}
		.contextMenu {
			Button {
				session.showView(worksheet.views[0].id, of: worksheet.id)
				session.addView()
			} label: {
				Text(Strings.newView)
			}
			.disabled(!worksheet.canAddView)
			Button {
				session.duplicateWorksheet(worksheet.id)
			} label: {
				Text(Strings.duplicateWorksheet)
			}
			Button {
				beginRenaming(.worksheet(worksheet.id))
			} label: {
				Text(Strings.rename)
			}
			pasteButton
			Divider()
			Button {
				session.deleteWorksheet(worksheet.id)
			} label: {
				Text(Strings.menuDelete)
			}
			.disabled(model.worksheets.count < 2)
		}
	}

	private func presentationRow(_ presentation: Presentation) -> some View {
		Group {
			if renaming == .presentation(presentation.id) {
				renameField(.presentation(presentation.id))
			} else {
				Label {
					HStack {
						Text(verbatim: presentation.name)
						if isOpenElsewhere(presentation: presentation.id) {
							Spacer(minLength: 4)
							Image(systemName: "macwindow")
								.foregroundStyle(.secondary)
								.help(Text(Strings.openInAnotherWindow))
								.accessibilityLabel(Text(Strings.openInAnotherWindow))
						}
					}
				} icon: {
					Image(systemName: "rectangle.on.rectangle.angled")
				}
				.simultaneousGesture(TapGesture(count: 2).onEnded {
					beginRenaming(.presentation(presentation.id))
				})
				.simultaneousGesture(TapGesture().modifiers(.command).onEnded {
					openInNewWindow(presentation: presentation.id)
				})
				.accessibilityAction(named: Text(Strings.rename)) {
					beginRenaming(.presentation(presentation.id))
				}
				.accessibilityAction(named: Text(Strings.openInNewWindow)) {
					openInNewWindow(presentation: presentation.id)
				}
				.accessibilityIdentifier("presentation:" + presentation.name)
			}
		}
		.tag(Choice.presentation(presentation.id))
		.contextMenu {
			Button {
				openInNewWindow(presentation: presentation.id)
			} label: {
				Text(Strings.openInNewWindow)
			}
			Divider()
			Button {
				session.addPresentation()
			} label: {
				Text(Strings.newPresentation)
			}
			Button {
				beginRenaming(.presentation(presentation.id))
			} label: {
				Text(Strings.rename)
			}
			Divider()
			Button {
				session.deletePresentation(presentation.id)
			} label: {
				Text(Strings.menuDelete)
			}
		}
	}

	private func isOpenElsewhere(presentation: PresentationID) -> Bool {
		document.openPresentations.contains { $0.key != session.windowID && $0.value == presentation }
	}

	private func openInNewWindow(presentation: PresentationID) {
		openWindow(value: PartWindowValue(document: document.identity, worksheet: session.worksheetID, view: session.viewID, presentation: presentation))
	}

	private var pasteButton: some View {
		Button {
			session.pasteWorksheet()
		} label: {
			Text(Strings.menuPaste)
		}
		.disabled(!session.canPasteWorksheet)
	}

	private func renameField(_ part: Part) -> some View {
		TextField(text: $renameText) {
			Text(Strings.rename)
		}
		.labelsHidden()
		.focused($renameFocused)
		.autocorrectionDisabled()
		.onSubmit {
			commitRenaming(part)
		}
		.onExitCommand {
			renaming = nil
		}
		.onChange(of: renameFocused) { _, focused in
			// Clicking elsewhere ends the name as Return does.
			if !focused, renaming == part {
				commitRenaming(part)
			}
		}
		.accessibilityIdentifier("browser.rename")
	}

	private func beginRenaming(_ part: Part) {
		switch part {
		case .worksheet(let id):
			renameText = model.worksheet(id)?.name ?? ""
		case .view(let worksheet, let view):
			renameText = model.worksheet(worksheet)?.view(view)?.name ?? ""
		case .presentation(let id):
			renameText = model.presentation(id)?.name ?? ""
		}
		renaming = part
		renameFocused = true
	}

	/// A taken name keeps the field open, as for item names.
	private func commitRenaming(_ part: Part) {
		let accepted = switch part {
		case .worksheet(let id):
			session.renameWorksheet(id, to: renameText)
		case .view(let worksheet, let view):
			session.renameView(view, of: worksheet, to: renameText)
		case .presentation(let id):
			session.renamePresentation(id, to: renameText)
		}
		if accepted {
			renaming = nil
		} else {
			renameFocused = true
		}
	}

	private func openInNewWindow(_ view: ViewID, of worksheet: WorksheetID) {
		openWindow(value: PartWindowValue(document: document.identity, worksheet: worksheet, view: view))
	}
}
