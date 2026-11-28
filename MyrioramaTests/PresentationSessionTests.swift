// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import CoreGraphics
import Foundation
import ImageIO
import MyrioramaCore
import Testing
import UniformTypeIdentifiers
@testable import Myriorama

/// Drawing, selecting, moving, text blocks, the clipboard and hotviews
/// through a window's session.
@MainActor
struct PresentationSessionTests {
	let document: MyrioramaDocument
	let undoManager = UndoManager()
	let session: WorksheetSession
	let pasteboard = MemoryPasteboard()

	init() {
		var sheet = Worksheet.makeNew(name: "Sales")
		let rows = sheet.categories[0].id
		sheet.apply(.renameItem(rows, sheet.categories[0].items[0].id, "Cola"))
		sheet.apply(.insertItem(rows, Item(name: "Rootbeer"), index: 1, cells: [:]))
		sheet.apply(.insertView(SheetView(name: "View2", rows: [sheet.categories[1].id], columns: [rows]), index: 1))
		document = MyrioramaDocument(model: Model(worksheets: [sheet]))
		undoManager.groupsByEvent = false
		document.undoManager = undoManager
		session = WorksheetSession(document: document)
		session.pasteboard = pasteboard
		session.settings = UserDefaults(suiteName: "MyrioramaTests.\(UUID().uuidString)")!
		session.locale = Locale(identifier: "en_US")
	}

	private var presentation: PresentationSession {
		session.presentation
	}

	private var objects: [PresentationObject] {
		presentation.presentation?.objects ?? []
	}

	private func step(_ body: () -> Void) {
		undoManager.beginUndoGrouping()
		body()
		undoManager.endUndoGrouping()
	}

	private func drag(_ from: PagePoint, _ to: PagePoint, shift: Bool = false) {
		step {
			presentation.beginDrag(at: from, shift: shift)
			presentation.dragChanged(to: to, shift: shift)
			presentation.endDrag(at: to, shift: shift, moved: from != to)
		}
	}

	private func addPresentation() {
		step { session.addPresentation() }
	}

	@Test func addingAPresentationShowsItEmpty() {
		addPresentation()
		#expect(session.showsPresentation)
		#expect(document.model.presentations.map(\.name) == ["Presentation1"])
		#expect(session.selectionName == "Presentation1")
		#expect(undoManager.undoActionName == String(localized: Strings.actionAddPresentation))
		session.showView(document.model.worksheets[0].views[0].id, of: document.model.worksheets[0].id)
		#expect(session.showsView)
	}

	@Test func aToolDrawsOnceUnlessKept() {
		addPresentation()
		presentation.choose(.rectangle)
		drag(PagePoint(x: 10, y: 10), PagePoint(x: 110, y: 60))
		#expect(objects.count == 1)
		#expect(objects[0].kind == .rectangle)
		#expect(objects[0].frame == PageRect(x: 10, y: 10, width: 100, height: 50))
		#expect(presentation.selectedIDs == [objects[0].id])
		#expect(presentation.tool == nil)
		#expect(undoManager.undoActionName == String(localized: Strings.actionDraw(.rectangle)))
		presentation.choose(.oval, keep: true)
		drag(PagePoint(x: 200, y: 200), PagePoint(x: 200, y: 200))
		#expect(objects.last?.frame == PageRect(x: 200, y: 200, width: 72, height: 72))
		#expect(presentation.tool == .oval)
	}

	@Test func textBlockAppearsOnlyWithText() {
		addPresentation()
		presentation.choose(.text)
		drag(PagePoint(x: 0, y: 0), PagePoint(x: 0, y: 0))
		#expect(presentation.textEditor != nil)
		#expect(objects.isEmpty)
		presentation.cancelTextEditing()
		#expect(objects.isEmpty)
		presentation.choose(.text)
		drag(PagePoint(x: 0, y: 0), PagePoint(x: 0, y: 0))
		presentation.textEditor?.text = "Agenda"
		step { presentation.endTextEditing() }
		#expect(objects.map(\.kind) == [.text("Agenda")])
		presentation.beginEditingText()
		presentation.textEditor?.text = ""
		step { presentation.endTextEditing() }
		#expect(objects.isEmpty)
		undoManager.undo()
		#expect(objects.map(\.kind) == [.text("Agenda")])
	}

	@Test func draggingMovesAndTheGridCatchesTheCorner() {
		addPresentation()
		presentation.choose(.rectangle)
		drag(PagePoint(x: 10, y: 10), PagePoint(x: 50, y: 50))
		drag(PagePoint(x: 20, y: 20), PagePoint(x: 31, y: 22))
		#expect(objects[0].frame.origin == PagePoint(x: 21, y: 12))
		var settings = presentation.settings
		settings.alignToGrid = true
		step { presentation.setSettings(settings) }
		drag(PagePoint(x: 30, y: 30), PagePoint(x: 32, y: 31))
		#expect(objects[0].frame.origin == PagePoint(x: 24, y: 12))
		step { presentation.nudge(dx: 1, dy: 0) }
		#expect(objects[0].frame.origin == PagePoint(x: 25, y: 12))
	}

	@Test func selectionRectangleAndShiftClick() {
		addPresentation()
		for x in [0.0, 100, 200] {
			presentation.choose(.rectangle)
			drag(PagePoint(x: x, y: 0), PagePoint(x: x + 50, y: 50))
		}
		drag(PagePoint(x: -10, y: -10), PagePoint(x: 160, y: 60))
		#expect(presentation.selectedIDs == [objects[0].id, objects[1].id])
		drag(PagePoint(x: 225, y: 25), PagePoint(x: 225, y: 25), shift: true)
		#expect(presentation.selectedIDs.count == 3)
		#expect(session.selectionName == "3 objects")
		drag(PagePoint(x: 25, y: 25), PagePoint(x: 25, y: 25), shift: true)
		#expect(presentation.selectedIDs == [objects[1].id, objects[2].id])
		step { presentation.group() }
		#expect(objects.count == 2)
		#expect(session.selectionName == "Group")
	}

	@Test func hotviewGoesIntoANewPresentationThenTheChosenOne() {
		step { session.requestHotview() }
		#expect(!session.hotviewRequested)
		#expect(document.model.presentations.count == 1)
		#expect(objects.first?.hotview?.view == document.model.worksheets[0].views[0].id)
		#expect(undoManager.undoActionName == String(localized: Strings.actionCreateHotview))
		session.showView(document.model.worksheets[0].views[0].id, of: document.model.worksheets[0].id)
		session.requestHotview()
		#expect(session.hotviewRequested)
		step { session.createHotview(in: document.model.presentations[0].id) }
		#expect(document.model.presentations.count == 1)
		#expect(objects.count == 2)
		#expect(objects[1].frame.origin == PagePoint(x: objects[0].frame.x + 12, y: objects[0].frame.y + 12))
		undoManager.undo()
		undoManager.undo()
		#expect(document.model.presentations.isEmpty)
	}

	@Test func deletingTheViewOfAHotviewLeavesAPictureWithUndo() {
		let sheet = document.model.worksheets[0]
		session.showView(sheet.views[1].id, of: sheet.id)
		step { session.createHotview(in: nil) }
		session.showView(sheet.views[0].id, of: sheet.id)
		step { session.deleteView(sheet.views[1].id, of: sheet.id) }
		guard case .image(let data, let type) = document.model.presentations[0].objects[0].kind else {
			Issue.record("No picture")
			return
		}
		#expect(type == UTType.png.identifier)
		#expect(PictureCache.decode(data, type: type) != nil)
		#expect(session.message?.text.key == Strings.linkedObjectsBecamePictures.key)
		undoManager.undo()
		#expect(document.model.worksheets[0].views.count == 2)
		#expect(document.model.presentations[0].objects[0].hotview != nil)
	}

	@Test func copiedObjectsPasteAsideInTheSamePresentationAndAsPicturesElsewhere() throws {
		step { session.createHotview(in: nil) }
		presentation.choose(.oval)
		drag(PagePoint(x: 300, y: 300), PagePoint(x: 340, y: 340))
		presentation.selectAll()
		session.copyObjects()
		step { session.pasteIntoPresentation() }
		#expect(objects.count == 4)
		#expect(objects[2].frame.origin == PagePoint(x: objects[0].frame.x + 12, y: objects[0].frame.y + 12))
		#expect(objects[2].hotview != nil)
		#expect(Set(objects.map(\.id)).count == 4)

		let other = MyrioramaDocument(model: Model.makeNew())
		let otherSession = WorksheetSession(document: other)
		otherSession.pasteboard = pasteboard
		otherSession.addPresentation()
		otherSession.pasteIntoPresentation()
		let pasted = otherSession.presentation.presentation!.objects
		#expect(pasted.count == 2)
		#expect(pasted[0].frame == objects[0].frame)
		guard case .image = pasted[0].kind else {
			Issue.record("The hotview did not become a picture")
			return
		}
	}

	@Test func picturesAndTextFromOtherProgramsBecomeObjects() throws {
		addPresentation()
		let tiff = try #require(sampleTIFF())
		let image = try #require(PictureCache.decode(tiff, type: UTType.tiff.identifier))
		let data = try #require(PictureCache.png(image))
		pasteboard.setPicture(data, type: .png)
		#expect(session.presentationPasteKinds == [.picture])
		step { session.pasteIntoPresentation() }
		#expect(objects.last?.frame == PageRect(x: 24, y: 24, width: 4, height: 2))
		pasteboard.setText("One\nTwo")
		step { session.pasteIntoPresentation(as: .text) }
		#expect(objects.last?.kind == .text("One\nTwo"))
		#expect(objects.last?.frame.width == 288)
	}

	/// A 4 × 2 picture at 72 per inch.
	private func sampleTIFF() -> Data? {
		guard let context = CGContext(data: nil, width: 4, height: 2, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue),
			let image = context.makeImage()
		else {
			return nil
		}
		let data = NSMutableData()
		guard let destination = CGImageDestinationCreateWithData(data, UTType.tiff.identifier as CFString, 1, nil) else {
			return nil
		}
		CGImageDestinationAddImage(destination, image, nil)
		CGImageDestinationFinalize(destination)
		return data as Data
	}

	@Test func deletingTheShownPresentationShowsTheFirstView() {
		addPresentation()
		step { session.deletePresentation(presentation.presentationID!) }
		#expect(session.showsView)
		#expect(document.model.presentations.isEmpty)
		undoManager.undo()
		#expect(document.model.presentations.count == 1)
	}

	@Test func presentationNameCollidingWithAWorksheetIsRefused() {
		addPresentation()
		var accepted = true
		step { accepted = session.renamePresentation(presentation.presentationID!, to: "sales") }
		#expect(!accepted)
		#expect(session.message?.kind == .refused)
		step { accepted = session.renamePresentation(presentation.presentationID!, to: "Slides") }
		#expect(accepted)
		#expect(document.model.presentations[0].name == "Slides")
	}
}

private extension PageRect {
	var origin: PagePoint {
		PagePoint(x: x, y: y)
	}
}
