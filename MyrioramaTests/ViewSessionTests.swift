// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation
import MyrioramaCore
import MyrioramaDrawing
import Testing
@testable import Myriorama

/// Views, the Browser's commands and hidden items in a window's session,
/// on the sample model bundled with the program.
@MainActor
struct ViewSessionTests {
	let document: MyrioramaDocument
	let undoManager = UndoManager()
	let session: WorksheetSession

	init() throws {
		document = MyrioramaDocument(model: try Self.sample())
		undoManager.groupsByEvent = false
		document.undoManager = undoManager
		session = WorksheetSession(document: document)
	}

	static func sample() throws -> Model {
		let url = try #require(Bundle.main.url(forResource: "Tutorial", withExtension: "myriorama"))
		return try FileFormat.decode(try Data(contentsOf: url))
	}

	private func action(_ body: () -> Void) {
		undoManager.beginUndoGrouping()
		body()
		undoManager.endUndoGrouping()
	}

	private var worksheet: Worksheet {
		session.worksheet
	}

	private func item(_ name: String) -> ItemID {
		worksheet.categories.lazy.flatMap(\.items).first { $0.name == name }!.id
	}

	private func categoryOf(_ name: String) -> CategoryID {
		worksheet.categories.first { $0.items.contains { $0.name == name } }!.id
	}

	private func click(_ name: String, modifiers: ClickModifiers = []) {
		let categoryID = categoryOf(name)
		session.clickItem(item(name), of: categoryID, occurrence: session.layout.firstOccurrence(of: item(name), in: categoryID) ?? 0, modifiers: modifiers)
	}

	@Test func theSampleOpensWithItsTwoViews() {
		#expect(worksheet.name == "Travel")
		#expect(session.view.name == "Full Report")
		#expect(worksheet.views.map(\.name) == ["Full Report", "View2"])
	}

	@Test func newViewIsShownAsACopyOfTheCurrentOne() {
		click("Japan")
		action {
			session.hideItems()
		}
		let first = session.viewID
		action {
			session.addView()
		}
		#expect(session.viewID != first)
		#expect(session.view.name == "View1")
		#expect(session.layout.rows.count == 12)
		#expect(undoManager.undoActionName == String(localized: Strings.actionAddView))
		undoManager.undo()
		session.documentDidChange()
		#expect(worksheet.views.count == 2)
	}

	@Test func hidingInOneViewLeavesTheOtherAndUndoBringsItBack() {
		let first = session.viewID
		click("Planes")
		action {
			session.hideItems()
		}
		#expect(session.layout.rows.count == 10)
		#expect(session.layout.markers(.rows).count == 1)
		// The selected name is gone; the first cell is selected.
		#expect(session.selectedItems == nil)
		let second = worksheet.views[1].id
		session.showView(second, of: worksheet.id)
		#expect(session.layout.rows.count == 9)
		session.showView(first, of: worksheet.id)
		undoManager.undo()
		#expect(session.layout.rows.count == 15)
	}

	@Test func hidingEveryItemIsRefusedWithAMessage() {
		click("Planes")
		click("Automobiles", modifiers: .shift)
		#expect(session.canHideItems)
		session.hideItems()
		#expect(session.message?.text.key == Strings.hidesEverything.key)
		#expect(session.layout.rows.count == 15)
	}

	@Test func showItemsAndShowAll() {
		let second = worksheet.views[1].id
		session.showView(second, of: worksheet.id)
		#expect(session.canShowAll)
		click("France")
		#expect(session.canShowItems)
		action {
			session.showItems()
		}
		#expect(session.layout.rows.count == 15)
		#expect(!session.canShowAll)
		#expect(undoManager.undoActionName == String(localized: Strings.actionShowItems))
	}

	@Test func eachViewKeepsItsSelection() {
		click("Trains")
		let first = session.viewID
		let second = worksheet.views[1].id
		session.showView(second, of: worksheet.id)
		click("France")
		session.showView(first, of: worksheet.id)
		#expect(session.selectionName == "Trains")
		session.showView(second, of: worksheet.id)
		#expect(session.selectionName == "France")
		#expect(!undoManager.canUndo)
	}

	@Test func deletingTheViewShownShowsAnotherAndUndoBringsItBack() {
		let second = worksheet.views[1].id
		session.showView(second, of: worksheet.id)
		action {
			session.deleteView(second, of: worksheet.id)
		}
		#expect(worksheet.views.count == 1)
		#expect(session.viewID == worksheet.views[0].id)
		undoManager.undo()
		#expect(worksheet.views.count == 2)
	}

	@Test func theLastWorksheetStays() {
		action {
			session.deleteView(worksheet.views[0].id, of: worksheet.id)
		}
		#expect(worksheet.views.count == 1)
		#expect(!session.canDeleteView(of: worksheet.id))
		session.deleteWorksheet(worksheet.id)
		#expect(session.message?.text.key == Strings.lastWorksheet.key)
		#expect(document.model.worksheets.count == 1)
	}

	@Test func renamingChecksNamesInTheModelAndTheWorksheet() {
		action {
			session.addWorksheet()
		}
		let travel = document.model.worksheets[0]
		action {
			#expect(!session.renameWorksheet(travel.id, to: "worksheet2"))
		}
		#expect(session.message?.text.key == Strings.worksheetNameInUse("worksheet2").key)
		action {
			#expect(session.renameWorksheet(travel.id, to: "Trips"))
		}
		#expect(document.model.worksheets[0].name == "Trips")
		action {
			#expect(!session.renameView(travel.views[1].id, of: travel.id, to: "full report"))
			#expect(session.renameView(travel.views[1].id, of: travel.id, to: "Data Entry"))
		}
		#expect(document.model.worksheets[0].views[1].name == "Data Entry")
	}

	@Test func duplicatingAWorksheetShowsTheCopy() {
		action {
			session.duplicateWorksheet(worksheet.id)
		}
		#expect(document.model.worksheets.map(\.name) == ["Travel", "Travel Copy"])
		#expect(session.worksheet.name == "Travel Copy")
		#expect(session.worksheet.views.count == 2)
	}

	@Test func viewSettingsAndNotesAreUndoableSteps() {
		var settings = session.viewSettings
		settings.rowLayout = .outline
		action {
			session.setViewSettings(settings)
		}
		#expect(session.view.settings.rowLayout == .outline)
		#expect(GridMetrics(layout: session.layout, settings: session.viewSettings).lineCount == 15 + 3 + 3)
		action {
			session.setNote("For the board", of: session.viewID, in: session.worksheetID)
		}
		#expect(session.view.note == "For the board")
		undoManager.undo()
		undoManager.undo()
		#expect(session.view.note.isEmpty)
		#expect(session.view.settings.rowLayout == .block)
	}

	@Test func theStateOfEveryViewSurvivesSavingAndOpening() throws {
		click("Trains")
		let second = worksheet.views[1].id
		session.showView(second, of: worksheet.id)
		click("Germany")
		let saved = try document.snapshot(contentType: .myrioramaDocument)
		let reopened = MyrioramaDocument(model: try FileFormat.decode(try FileFormat.encode(saved)))
		let window = WorksheetSession(document: reopened)
		#expect(window.selectionName == "Trains")
		window.showView(second, of: window.worksheetID)
		#expect(window.selectionName == "Germany")
		#expect(window.layout.rows.count == 9)
	}

	@Test func hiddenPagesAreSkipped() {
		let country = categoryOf("Japan")
		action {
			session.moveCategory(country, to: .pages)
		}
		session.showPage(item("Canada"), of: country)
		session.select(.items(ItemSelection(category: country, item: item("Japan"))))
		action {
			session.hideItems()
		}
		session.stepPage(forward: true, of: country)
		#expect(session.layout.pages == [item("France")])
		#expect(session.layout.pageChoices[0].count == 4)
	}
}
