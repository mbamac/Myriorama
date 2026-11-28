// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import AppKit
import Foundation
import MyrioramaCore
import Testing
import UniformTypeIdentifiers
@testable import Myriorama

@MainActor
struct AppearanceSettingTests {
	@Test func appearanceSettingMapsToApplicationAppearance() {
		#expect(AppearanceSetting.system.applicationAppearance == nil)
		#expect(AppearanceSetting.light.applicationAppearance?.name == .aqua)
		#expect(AppearanceSetting.dark.applicationAppearance?.name == .darkAqua)
		#expect(AppearanceSetting(rawValue: "system") == .system)
	}
}

/// Behaviour of a window's session: selection, typing, items and undo,
/// without drawing the interface.
@MainActor
struct WorksheetSessionTests {
	let document = MyrioramaDocument()
	let undoManager = UndoManager()
	let session: WorksheetSession

	init() {
		// Without a run loop each action is grouped explicitly below.
		undoManager.groupsByEvent = false
		document.undoManager = undoManager
		session = WorksheetSession(document: document)
	}

	private func action(_ body: () -> Void) {
		undoManager.beginUndoGrouping()
		body()
		undoManager.endUndoGrouping()
	}

	private var worksheet: Worksheet {
		session.worksheet
	}

	private func names(_ categoryIndex: Int) -> [String] {
		worksheet.categories[categoryIndex].items.map(\.name)
	}

	private func selectItem(_ categoryIndex: Int, _ itemIndex: Int) {
		let category = worksheet.categories[categoryIndex]
		let item = category.items[itemIndex].id
		session.clickItem(item, of: category.id, occurrence: session.layout.firstOccurrence(of: item, in: category.id) ?? 0, modifiers: [])
	}

	private func type(_ text: String) {
		action {
			session.beginEditing(replacingWith: text)
			session.commitEditing()
		}
	}

	private func value(row: Int, column: Int) -> CellValue? {
		worksheet.cells[session.layout.cellKey(row: row, column: column)]
	}

	@Test func newWindowSelectsTheOnlyCell() {
		guard case .cells(let key, _) = session.resolvedSelection else {
			Issue.record("Expected a cell selection")
			return
		}
		#expect(worksheet.cellName(key) == "Item B1:Item A1")
	}

	@Test func returnOnItemAddsNextItemAndStartsNamingIt() {
		selectItem(1, 0)
		type("This Year")
		action {
			session.addItem(before: false)
		}
		#expect(names(1) == ["This Year", "Item B2"])
		#expect(session.editor?.text == "Item B2")
		#expect(session.editor?.selectsAll == true)
		action {
			session.editor?.text = "Next Year"
			session.commitEditing()
		}
		#expect(names(1) == ["This Year", "Next Year"])
		#expect(session.editor == nil)
	}

	@Test func addItemBeforePutsItInFront() {
		selectItem(0, 0)
		action {
			session.addItem(before: true)
			session.cancelEditing()
		}
		#expect(names(0) == ["Item A2", "Item A1"])
	}

	@Test func typingNumbersAndMovingDownFillsColumn() {
		selectItem(0, 0)
		for _ in 0..<2 {
			action {
				session.addItem(before: false)
				session.cancelEditing()
			}
		}
		session.select(.cell(session.layout.cellKey(row: 0, column: 0)))
		for entry in ["740", "140", "640"] {
			action {
				session.beginEditing(replacingWith: entry)
				session.commitEditing(thenMove: .down)
			}
		}
		#expect([value(row: 0, column: 0), value(row: 1, column: 0), value(row: 2, column: 0)] == [.number(740), .number(140), .number(640)])
	}

	@Test func refusedNameKeepsEditorOpenWithMessage() {
		selectItem(0, 0)
		action {
			session.beginEditing(replacingWith: "Item B1")
			#expect(session.commitEditing() == false)
		}
		#expect(session.editor?.selectsAll == true)
		#expect(session.message?.kind == .refused)
		#expect(names(0) == ["Item A1"])
		// Selecting elsewhere does not drop the refused name.
		session.select(.cell(session.layout.cellKey(row: 0, column: 0)))
		#expect(session.editor != nil)
		session.cancelEditing()
		#expect(session.editor == nil)
	}

	@Test func deletingLastItemIsRefusedWithMessage() {
		selectItem(0, 0)
		action {
			session.deleteSelection()
		}
		#expect(names(0) == ["Item A1"])
		#expect(session.message?.kind == .refused)
	}

	@Test func deletingItemWithDataWarnsAndUndoRestores() {
		selectItem(0, 0)
		action {
			session.addItem(before: false)
			session.cancelEditing()
		}
		session.select(.cell(session.layout.cellKey(row: 1, column: 0)))
		type("5")
		selectItem(0, 1)
		action {
			session.deleteSelection()
		}
		#expect(names(0) == ["Item A1"])
		#expect(session.message?.kind == .warning)
		#expect(session.message?.offersUndo == true)
		session.undoFromMessage()
		#expect(names(0) == ["Item A1", "Item A2"])
		#expect(value(row: 1, column: 0) == .number(5))
		#expect(session.message == nil)
	}

	@Test func undoFromMenuClearsMessage() {
		selectItem(0, 0)
		action {
			session.addItem(before: false)
			session.cancelEditing()
		}
		session.select(.cell(session.layout.cellKey(row: 1, column: 0)))
		type("5")
		selectItem(0, 1)
		action {
			session.deleteSelection()
		}
		session.documentDidChange()
		#expect(session.message?.kind == .warning)
		undoManager.undo()
		session.documentDidChange()
		#expect(session.message == nil)
	}

	@Test func undoAndRedoStepThroughActions() {
		let original = document.model
		selectItem(1, 0)
		type("This Year")
		session.select(.cell(session.layout.cellKey(row: 0, column: 0)))
		type("740")
		let edited = document.model.worksheets[0]
		undoManager.undo()
		#expect(value(row: 0, column: 0) == nil)
		undoManager.undo()
		#expect(document.model.worksheets[0].categories == original.worksheets[0].categories)
		undoManager.redo()
		undoManager.redo()
		#expect(document.model.worksheets[0].cells == edited.cells)
		#expect(document.model.worksheets[0].categories == edited.categories)
	}

	@Test func selectionFallsBackWhenUndoRemovesSelectedItem() {
		selectItem(0, 0)
		action {
			session.addItem(before: false)
			session.cancelEditing()
		}
		undoManager.undo()
		guard case .cells = session.resolvedSelection else {
			Issue.record("Expected the selection to fall back to a cell")
			return
		}
	}

	@Test func arrowKeysReachItemNamesFromFirstCell() {
		session.move(.up)
		#expect(session.selectedItems?.active == worksheet.categories[1].items[0].id)
		session.move(.down)
		session.move(.left)
		#expect(session.selectedItems?.active == worksheet.categories[0].items[0].id)
		session.move(.right)
		guard case .cells = session.resolvedSelection else {
			Issue.record("Expected a cell selection")
			return
		}
	}

	@Test func emptyingCellWithDeleteKey() {
		type("12")
		action {
			session.deleteSelection()
		}
		#expect(value(row: 0, column: 0) == nil)
	}

	@Test func selectionIsSavedWithDocumentWithoutUndo() throws {
		selectItem(1, 0)
		let saved = try document.snapshot(contentType: .myrioramaDocument)
		#expect(saved.worksheets[0].views[0].selection == session.resolvedSelection)
		#expect(undoManager.canUndo == false)
		#expect(WorksheetSession(document: document).resolvedSelection == session.resolvedSelection)
	}
}
