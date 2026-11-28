// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import CoreGraphics
import Foundation
import MyrioramaCore
import PDFKit
import Testing
@testable import Myriorama

/// Page setup, page breaks and printed pages through a window's session.
@MainActor
struct PrintingSessionTests {
	let document: MyrioramaDocument
	let undoManager = UndoManager()
	let session: WorksheetSession

	init() throws {
		document = MyrioramaDocument(model: try ViewSessionTests.sample())
		document.fileName = "Tutorial"
		undoManager.groupsByEvent = false
		document.undoManager = undoManager
		session = WorksheetSession(document: document)
		session.settings = UserDefaults(suiteName: "MyrioramaTests.\(UUID().uuidString)")!
		session.locale = Locale(identifier: "en_US")
	}

	private func step(_ body: () -> Void) {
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

	private func selectItem(_ name: String) {
		let category = worksheet.categories.first { $0.items.contains { $0.name == name } }!.id
		session.clickItem(item(name), of: category, occurrence: session.layout.firstOccurrence(of: item(name), in: category) ?? 0, modifiers: [])
	}

	private func pdf(_ pages: PrintPages) throws -> PDFDocument {
		let data = try #require(pages.pdf())
		return try #require(PDFDocument(data: data))
	}

	/// Letter, whatever the system's default paper is.
	private func useLetter() {
		var setup = session.pageSetup
		setup.paper = PageSize(width: 612, height: 792)
		step { session.setPageSetup(setup) }
	}

	@Test func aBreakAfterThisYearPrintsTwoDataPagesAndTheFormulas() throws {
		useLetter()
		selectItem("This Year")
		#expect(session.canAddPageBreak)
		step { session.addPageBreak() }
		#expect(undoManager.undoActionName == "Add Page Break")
		#expect(!session.canAddPageBreak)
		let pages = try #require(session.printPages())
		#expect(pages.count == 3)
		let document = try pdf(pages)
		#expect(document.pageCount == 3)
		for index in 0..<3 {
			#expect(document.page(at: index)?.string?.contains("Page \(index + 1)") == true)
			#expect(document.page(at: index)?.string?.contains("Tutorial") == true)
		}
		#expect(session.canClearPageBreak)
		step { session.clearPageBreak() }
		#expect(session.view.manualBreaks.isEmpty)
	}

	@Test func fitToPagePrintsOneDataPageAndOneFormulaPage() throws {
		var setup = session.pageSetup
		setup.paper = PageSize(width: 612, height: 792)
		setup.fitToPage = true
		step { session.setPageSetup(setup) }
		#expect(undoManager.undoActionName == "Change Page Setup")
		let pages = try #require(session.printPages())
		#expect(pages.count == 2)
		#expect(try pdf(pages).pageCount == 2)
	}

	@Test func anUnchangedPageSetupIsNoStep() {
		let revision = document.revision
		session.setPageSetup(session.pageSetup)
		#expect(document.revision == revision)
	}

	@Test func printingTheSelectionLeavesTheRestOut() throws {
		selectItem("Planes")
		#expect(session.canPrintSelection)
		let pages = try #require(session.printPages(selectionOnly: true))
		#expect(pages.count == 1)
		let text = try pdf(pages).page(at: 0)?.string ?? ""
		#expect(text.contains("Planes"))
		#expect(!text.contains("Trains"))
		#expect(!text.contains("Next Year = This Year"))
	}

	@Test func aPresentationWithAHotviewPrintsOnOnePage() throws {
		selectItem("Total")
		step { session.createHotview(in: nil) }
		#expect(session.showsPresentation)
		let pages = try #require(session.printPages())
		#expect(pages.count == 1)
		let document = try pdf(pages)
		#expect(document.pageCount == 1)
		let text = document.page(at: 0)?.string ?? ""
		#expect(text.contains("894"))
		#expect(text.contains("Page 1"))
	}

	@Test func aPresentationPrintsEachOfItsPagesInRows() throws {
		step { session.addPresentation() }
		var settings = try #require(session.presentation.presentation?.settings)
		settings.horizontalPages = 2
		settings.verticalPages = 2
		step { session.presentation.setSettings(settings) }
		// A text block on the second page of the first row.
		let block = PresentationObject(kind: .text("Second"), frame: PageRect(x: settings.pageWidth + 10, y: 10, width: 144, height: 36), style: .plain())
		step { session.presentation.add([block], Strings.actionPaste) }
		let pages = try #require(session.printPages())
		#expect(pages.count == 4)
		let document = try pdf(pages)
		#expect(document.pageCount == 4)
		#expect(document.page(at: 0)?.string?.contains("Second") == false)
		#expect(document.page(at: 1)?.string?.contains("Second") == true)
		#expect(document.page(at: 3)?.string?.contains("Page 4") == true)
	}

	@Test func thePageSetupOfAPresentationSetsItsPage() throws {
		selectItem("Total")
		step { session.createHotview(in: nil) }
		var setup = session.pageSetup
		#expect(setup.margins == .presentation)
		setup.paper = PageSize(width: 612, height: 792)
		setup.landscape = true
		setup.margins = .view
		setup.scaling = 50
		step { session.setPageSetup(setup) }
		let settings = try #require(session.presentation.presentation?.settings)
		#expect(settings.pageWidth == 720 && settings.pageHeight == 468)
		#expect(undoManager.undoActionName == "Change Page Setup")
		undoManager.undo()
		#expect(session.presentation.presentation?.settings.pageSetup.margins == .presentation)
	}
}
