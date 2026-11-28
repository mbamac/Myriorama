// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation
import MyrioramaCore
import SwiftUI
#if os(macOS)
import AppKit
#endif

/// Views, worksheets in the Browser, hidden items and view settings.
extension WorksheetSession {
	// MARK: Views

	var canAddView: Bool {
		worksheet.canAddView
	}

	/// `Create > View`: a copy of the view shown, shown in this window.
	func addView() {
		if editor != nil, !commitEditing() {
			return
		}
		var current = view
		current.selection = resolvedSelection
		do {
			let added = try worksheet.addView(copying: current)
			document.perform(ModelEdit(worksheet: worksheetID, edit: added.edit), actionName: Strings.actionAddView)
			showView(added.view, of: worksheetID)
		} catch {
			refuse(error)
		}
	}

	/// Renames a worksheet; returns whether the name was taken.
	@discardableResult
	func renameWorksheet(_ id: WorksheetID, to name: String) -> Bool {
		do {
			if let edit = try document.model.renamingWorksheet(id, to: name) {
				performModel(edit, Strings.actionRenameWorksheet)
			}
			clearMessage()
			return true
		} catch {
			refuse(error)
			return false
		}
	}

	/// Renames a view; returns whether the name was taken.
	@discardableResult
	func renameView(_ view: ViewID, of worksheetID: WorksheetID, to name: String) -> Bool {
		guard let sheet = document.model.worksheet(worksheetID) else {
			return false
		}
		do {
			if let edit = try sheet.renameView(view, to: name) {
				performModel(ModelEdit(worksheet: worksheetID, edit: edit), Strings.actionRenameView)
			}
			clearMessage()
			return true
		} catch {
			refuse(error)
			return false
		}
	}

	func canDeleteView(of worksheetID: WorksheetID) -> Bool {
		document.model.worksheets.count > 1 || (document.model.worksheet(worksheetID)?.views.count ?? 0) > 1
	}

	/// Deletes a view, or its worksheet when it is the only view.
	func deleteView(_ view: ViewID, of worksheetID: WorksheetID) {
		do {
			let onlyView = document.model.worksheet(worksheetID)?.views.count == 1
			let edit = try document.model.deleteView(view, of: worksheetID)
			let shownHere = view == viewID && showsView
			// Hotviews and charts of the view keep their last look as
			// pictures, in the same step.
			let pictures = linkedPictureEdits(of: worksheetID, view: onlyView ? nil : view)
			performModel(pictures.isEmpty ? edit : .sequence(pictures + [edit]), onlyView ? Strings.actionDeleteWorksheet : Strings.actionDeleteView)
			if shownHere {
				showNeighbour(of: worksheetID)
			}
			if !pictures.isEmpty {
				warn(Strings.linkedObjectsBecamePictures, offersUndo: true)
			}
		} catch {
			refuse(error)
		}
	}

	func deleteWorksheet(_ id: WorksheetID) {
		do {
			let edit = try document.model.deleteWorksheet(id)
			let shownHere = id == worksheetID && showsView
			let pictures = linkedPictureEdits(of: id, view: nil)
			performModel(pictures.isEmpty ? edit : .sequence(pictures + [edit]), Strings.actionDeleteWorksheet)
			if shownHere {
				showNeighbour(of: id)
			}
			if !pictures.isEmpty {
				warn(Strings.linkedObjectsBecamePictures, offersUndo: true)
			}
		} catch {
			refuse(error)
		}
	}

	/// After the part shown is deleted: the first view of its worksheet if
	/// it is left, otherwise of the first worksheet.
	private func showNeighbour(of worksheetID: WorksheetID) {
		let sheet = document.model.worksheet(worksheetID) ?? document.model.worksheets[0]
		formulaEditor = nil
		editor = nil
		showView(sheet.views[0].id, of: sheet.id)
	}

	func duplicateWorksheet(_ id: WorksheetID) {
		let duplicated = document.model.duplicateWorksheet(id)
		performModel(duplicated.edit, Strings.actionDuplicateWorksheet)
		if let sheet = document.model.worksheet(duplicated.worksheet) {
			showView(sheet.views[0].id, of: sheet.id)
		}
	}

	/// `Edit > Copy` on a view in the Browser.
	func copyView(_ view: ViewID, of worksheetID: WorksheetID) {
		guard let copy = document.model.copyOfView(view, of: worksheetID), let data = try? WorksheetPasteboard.encode(copy) else {
			return
		}
		pasteboard.writeWorksheet(data)
	}

	var canPasteWorksheet: Bool {
		pasteboard.worksheet() != nil
	}

	/// `Edit > Paste` in the Browser: the copied view as a new worksheet.
	func pasteWorksheet() {
		guard let data = pasteboard.worksheet(), let copied = WorksheetPasteboard.decode(data) else {
			return
		}
		let pasted = document.model.pasteWorksheet(copied)
		performModel(pasted.edit, Strings.actionPasteWorksheet)
		if let sheet = document.model.worksheet(pasted.worksheet) {
			showView(sheet.views[0].id, of: sheet.id)
		}
	}

	// MARK: Notes and settings

	func setNote(_ note: String, of view: ViewID, in worksheetID: WorksheetID) {
		guard let sheet = document.model.worksheet(worksheetID), let edit = sheet.settingNote(note, of: view) else {
			return
		}
		performModel(ModelEdit(worksheet: worksheetID, edit: edit), Strings.actionEditNote)
	}

	var viewSettings: ViewSettings {
		view.settings
	}

	func setViewSettings(_ settings: ViewSettings) {
		guard settings != viewSettings else {
			return
		}
		performModel(ModelEdit(worksheet: worksheetID, edit: .setViewSettings(viewID, settings)), Strings.actionChangeViewSettings)
	}

	// MARK: Hiding

	/// Hide Items is offered when the selection hides something, even if the
	/// result would be refused: the refusal says why.
	var canHideItems: Bool {
		formulaEditor == nil && !worksheet.itemsToHide(resolvedSelection, in: view).filter { !view.hidden.contains($0) }.isEmpty
	}

	func hideItems() {
		if editor != nil, !commitEditing() {
			return
		}
		do {
			perform(edit: try worksheet.hiding(resolvedSelection, in: view), Strings.actionHideItems)
		} catch {
			refuse(error)
		}
	}

	var canShowItems: Bool {
		formulaEditor == nil && !worksheet.markers(in: resolvedSelection, view: view).isEmpty
	}

	func showItems() {
		if let edit = worksheet.showing(worksheet.markers(in: resolvedSelection, view: view), in: view) {
			perform(edit: edit, Strings.actionShowItems)
		}
	}

	/// A double click on an item marker.
	func showItems(at marker: ViewLayout.ItemMarker, axis: ViewLayout.Axis) {
		if let edit = worksheet.showing([(marker, axis)], in: view) {
			perform(edit: edit, Strings.actionShowItems)
		}
	}

	var canShowAll: Bool {
		formulaEditor == nil && !view.hidden.isEmpty
	}

	func showAll() {
		if let edit = worksheet.showingAll(in: view) {
			perform(edit: edit, Strings.actionShowAll)
		}
	}

	private func perform(edit: WorksheetEdit, _ actionName: LocalizedStringResource) {
		document.perform(ModelEdit(worksheet: worksheetID, edit: edit), actionName: actionName)
		clearMessage()
		// The selection may have lost its names; keep what is left of it.
		let resolved = resolvedSelection
		if resolved != selection {
			select(resolved)
		}
	}
}
