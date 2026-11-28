// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation
import MyrioramaCore
import Testing
import UniformTypeIdentifiers
@testable import Myriorama

/// `Import Text…` and `Export Text…` through a window's session.
@MainActor
struct ImportExportSessionTests {
	let document: MyrioramaDocument
	let undoManager = UndoManager()
	let session: WorksheetSession

	static let example = "XXX*Jan*Feb*Mar\nSales*$6,000*$6,500*$7,000\nCosts*$4,000*$4,000*$5,000\nProfits\n"

	init() {
		var sheet = Worksheet.makeNew(name: "Sales")
		sheet.apply(.renameCategory(sheet.categories[0].id, "Product"))
		sheet.apply(.renameItem(sheet.categories[0].id, sheet.categories[0].items[0].id, "Cola"))
		let first = sheet.views[0]
		sheet.views.append(SheetView(name: "View2", rows: first.rows, columns: first.columns))
		document = MyrioramaDocument(model: Model(worksheets: [sheet, Worksheet.makeNew(name: "Notes")]))
		undoManager.groupsByEvent = false
		document.undoManager = undoManager
		session = WorksheetSession(document: document)
		session.settings = UserDefaults(suiteName: "MyrioramaTests.\(UUID().uuidString)")!
		session.locale = Locale(identifier: "en_US")
	}

	private var exampleRecords: [[TextFileField]] {
		TextFile.records(of: Self.example, delimiter: .other("*"))
	}

	@Test func importAsNewModelMakesAnUnsavedDocumentWithWorksheet1() {
		let imported = session.importedDocument(exampleRecords, options: TextImportOptions(firstRowNames: true, firstColumnNames: true))
		#expect(imported.model.worksheets.map(\.name) == ["Worksheet1"])
		#expect(imported.model.worksheets[0].categories[0].items.map(\.name) == ["Sales", "Costs", "Profits"])
		#expect(imported.openingMessage == nil)
		#expect(document.model.worksheets.count == 2)
	}

	@Test func renamedItemsShowAMessageInTheNewWindow() {
		let records = TextFile.records(of: "x,a,a\nb,1,2\n", delimiter: .comma)
		let imported = session.importedDocument(records, options: TextImportOptions(firstRowNames: true, firstColumnNames: true))
		#expect(imported.openingMessage == Strings.importRenamed)
		let window = WorksheetSession(document: imported)
		#expect(window.message?.text == Strings.importRenamed)
		#expect(imported.openingMessage == nil)
	}

	@Test func importIntoCurrentModelAddsAWorksheetShownInTheWindowAsOneStep() {
		undoManager.beginUndoGrouping()
		session.importTextAsWorksheet(exampleRecords, options: TextImportOptions(firstRowNames: true, firstColumnNames: true))
		undoManager.endUndoGrouping()
		#expect(document.model.worksheets.map(\.name) == ["Sales", "Notes", "Worksheet3"])
		#expect(session.worksheet.name == "Worksheet3")
		#expect(session.selection == .cell(session.layout.cellKey(row: 0, column: 0)))
		#expect(undoManager.undoActionName == String(localized: Strings.actionImportText))
		undoManager.undo()
		#expect(document.model.worksheets.count == 2)
	}

	@Test func exportScopesChooseTheirViews() {
		#expect(session.exportedViews(.currentView).map(\.view.name) == ["View1"])
		#expect(session.exportedViews(.openViews).map(\.view.name) == ["View1"])
		document.window(UUID(), shows: document.model.worksheets[0].views[1].id)
		#expect(session.exportedViews(.openViews).map(\.view.name) == ["View1", "View2"])
		#expect(session.exportedViews(.entireModel).map(\.worksheet.name) == ["Sales", "Notes"])
	}

	@Test func exportedFileIsNamedAfterTheDocumentWithTheDelimitersExtension() {
		document.fileName = "Budget"
		let file = session.exportedText(.currentView, options: TextExportOptions(delimiter: .comma))
		#expect(file.defaultFileName == "Budget.csv")
		#expect(file.contentType == .commaSeparatedText)
		#expect(file.text == "Product,Item B1\nCola,\n")
		#expect(undoManager.canUndo == false)
	}

	@Test func delimiterChoicesNeedOneOtherCharacter() {
		#expect(DelimiterChoice.other.delimiter(other: "*") == .other("*"))
		#expect(DelimiterChoice.other.delimiter(other: "") == nil)
		#expect(DelimiterChoice.semicolon.delimiter(other: "") == .semicolon)
		#expect(DelimiterChoice(.space) == .space)
	}

	@Test func everyEncodingHasAName() {
		for encoding in TextEncoding.allCases {
			#expect(!String(localized: Strings.encoding(encoding)).hasPrefix("encoding."), "\(encoding)")
		}
	}
}
