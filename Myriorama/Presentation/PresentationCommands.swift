// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation
import MyrioramaCore
import MyrioramaDrawing
import SwiftUI
import UniformTypeIdentifiers
#if os(macOS)
import AppKit
#endif

extension WorksheetSession {
	/// Whether the window shows a presentation instead of a view.
	var showsPresentation: Bool {
		presentation.presentation != nil
	}

	/// Commands of views (cells, items, formulas) apply.
	var showsView: Bool {
		!showsPresentation
	}

	/// Shows a presentation in this window; ends typing in the view first.
	func showPresentation(_ id: PresentationID) {
		guard document.model.presentation(id) != nil, presentation.presentationID != id else {
			return
		}
		if formulaEditor != nil {
			commitFormula(returningFocus: false)
		}
		if editor != nil, !commitEditing() {
			return
		}
		clearMessage()
		presentation.show(id)
		document.window(windowID, showsPresentation: id)
	}

	/// The default paper of the system, in portrait.
	var paper: PageSize {
		#if os(macOS)
		let size = NSPrintInfo.shared.paperSize
		if size.width > 0, size.height > 0 {
			return PageSize(width: size.width, height: size.height)
		}
		#endif
		return PresentationSettings.letter
	}

	/// `Create > Presentation`: a new empty one, shown in this window.
	func addPresentation() {
		let added = document.model.addPresentation(paper: paper)
		performModel(added.edit, Strings.actionAddPresentation)
		showPresentation(added.presentation)
	}

	/// Renames a presentation; returns whether the name was taken.
	@discardableResult
	func renamePresentation(_ id: PresentationID, to name: String) -> Bool {
		do {
			if let edit = try document.model.renamePresentation(id, to: name) {
				performModel(edit, Strings.actionRenamePresentation)
			}
			clearMessage()
			return true
		} catch .inUse(let taken) {
			refuse(text: Strings.partNameInUse(taken))
			return false
		} catch {
			refuse(error)
			return false
		}
	}

	func deletePresentation(_ id: PresentationID) {
		guard let index = document.model.presentationIndex(id) else {
			return
		}
		let shownHere = presentation.presentationID == id
		performModel(.removePresentation(document.model.presentations[index].id), Strings.actionDeletePresentation)
		if shownHere {
			let sheet = document.model.worksheets[0]
			showView(sheet.views[0].id, of: sheet.id)
		}
	}

	// MARK: Hotviews

	var canCreateHotview: Bool {
		showsView && editor == nil && formulaEditor == nil
	}

	/// `Create > Hotview`: into a new presentation, or chosen in a sheet
	/// when the model has some.
	func requestHotview() {
		guard canCreateHotview else {
			return
		}
		if document.model.presentations.isEmpty {
			createHotview(in: nil)
		} else {
			hotviewRequested = true
		}
	}

	/// Makes a hotview of the selection in `target`, or in a new
	/// presentation when `nil`, and shows it there selected.
	func createHotview(in target: PresentationID?) {
		guard canCreateHotview else {
			return
		}
		let hotview = Hotview(worksheet: worksheetID, view: viewID, region: worksheet.hotviewRegion(for: resolvedSelection, layout: layout))
		var edits: [ModelEdit] = []
		var model = document.model
		let targetID: PresentationID
		if let target, model.presentation(target) != nil {
			targetID = target
		} else {
			let added = model.addPresentation(paper: paper)
			model.apply(added.edit)
			edits.append(added.edit)
			targetID = added.presentation
		}
		let shown = model.presentation(targetID)!
		let natural = naturalSize(of: hotview)
		let size = shown.fitted(width: natural.width, height: natural.height)
		let object = PresentationObject(kind: .hotview(hotview), frame: shown.placement(width: size.width, height: size.height), style: .plain(font: AppSettings.defaultFont()))
		edits.append(.setObjects(targetID, shown.adding([object])))
		performModel(.sequence(edits), Strings.actionCreateHotview)
		showPresentation(targetID)
		presentation.select([object.id])
	}

	/// Unscaled size of what a hotview draws.
	func naturalSize(of hotview: Hotview) -> CGSize {
		guard let sheet = document.model.worksheet(hotview.worksheet), let source = sheet.hotviewSource(hotview, pageItems: document.pageItems(of: hotview.view, in: sheet.id)) else {
			return CGSize(width: 144, height: 72)
		}
		return TablePicture.naturalSize(worksheet: sheet, source: source)
	}

	/// A double click on a hotview: its view, with the region selected.
	func showSource(of hotview: Hotview) {
		guard let sheet = document.model.worksheet(hotview.worksheet), sheet.view(hotview.view) != nil else {
			return
		}
		showView(hotview.view, of: hotview.worksheet)
		switch hotview.region {
		case .wholeView:
			break
		case .cells(let active, let corner):
			select(.cells(active: active, corner: corner), reveal: true)
		case .items(let category, let items, let refinements):
			let kept = items.filter { sheet.category(category)?.item($0) != nil }
			if let first = kept.first {
				select(.items(ItemSelection(category: category, items: kept, active: first, refinements: refinements)), reveal: true)
			}
		}
	}

	/// PNG of a hotview as it looks now, at twice its natural size.
	func picture(of hotview: Hotview) -> (data: Data, type: String)? {
		guard let sheet = document.model.worksheet(hotview.worksheet), let source = sheet.hotviewSource(hotview, pageItems: document.pageItems(of: hotview.view, in: sheet.id)) else {
			return nil
		}
		let content = TablePicture(worksheet: sheet, source: source, results: calculation.results(of: sheet.id))
			.environment(\.colorScheme, .light)
			.environment(\.locale, locale)
			.background(Color.white)
		let renderer = ImageRenderer(content: content)
		renderer.scale = 2
		guard let image = renderer.cgImage, let data = PictureCache.png(image) else {
			return nil
		}
		return (data, UTType.png.identifier)
	}

	// MARK: Clipboard

	/// The selected objects with pictures of their hotviews and charts, and
	/// a picture of them all for other programs.
	func copyObjects() {
		let objects = presentation.selectedObjects
		guard let id = presentation.presentationID, !objects.isEmpty, presentation.textEditor == nil else {
			return
		}
		clearMessage()
		var pictures: [ObjectID: Data] = [:]
		for object in objects.flatMap(\.allObjects) {
			if object.linkedView != nil, let picture = picture(ofLinked: object) {
				pictures[object.id] = picture.data
			}
		}
		let clip = PresentationClipboard(document: document.identity, presentation: id, objects: objects, pictures: pictures)
		pasteboard.writeObjects(clip.encoded(), picture: picture(of: objects))
	}

	func cutObjects() {
		guard presentation.hasSelection else {
			return
		}
		copyObjects()
		guard let id = presentation.presentationID, let objects = presentation.presentation?.deleting(Set(presentation.selectedIDs)) else {
			return
		}
		performModel(.setObjects(id, objects), Strings.actionCut)
		presentation.select([])
	}

	/// PNG of objects together, as they are drawn.
	private func picture(of objects: [PresentationObject]) -> Data? {
		let bounds = objects.dropFirst().reduce(objects[0].frame) { $0.union($1.frame) }
		let content = ZStack(alignment: .topLeading) {
			ForEach(objects.flatMap(\.leaves)) { object in
				ObjectView(object: object) { linked, size in
					guard let picture = self.picture(ofLinked: linked), let image = PictureCache.decode(picture.data, type: picture.type) else {
						return nil
					}
					return AnyView(Image(decorative: image, scale: 2).resizable().frame(width: size.width, height: size.height))
				}
				.offset(x: object.frame.x - bounds.minX, y: object.frame.y - bounds.minY)
			}
		}
		.frame(width: bounds.width + 2 * objectMargin, height: bounds.height + 2 * objectMargin, alignment: .topLeading)
		.environment(\.colorScheme, .light)
		let renderer = ImageRenderer(content: content)
		renderer.scale = 2
		return renderer.cgImage.flatMap(PictureCache.png)
	}

	var canPasteIntoPresentation: Bool {
		showsPresentation && presentation.textEditor == nil && pasteboard.hasPresentationContent
	}

	/// What the clipboard offers for a presentation.
	enum PresentationPaste: CaseIterable {
		case picture
		case text
	}

	var presentationPasteKinds: [PresentationPaste] {
		var kinds: [PresentationPaste] = []
		if pasteboard.picture() != nil || pasteboard.objects() != nil {
			kinds.append(.picture)
		}
		if pasteboard.text() != nil {
			kinds.append(.text)
		}
		return kinds
	}

	/// `Edit > Paste` in a presentation: the program's objects, else a
	/// picture, else text; `as` picks one (`Paste Special…`).
	func pasteIntoPresentation(as kind: PresentationPaste? = nil) {
		guard let shown = presentation.presentation, presentation.textEditor == nil else {
			return
		}
		clearMessage()
		if kind == nil, let data = pasteboard.objects(), let clip = PresentationClipboard.decode(data) {
			presentation.add(pastedObjects(clip, into: shown), Strings.actionPaste)
			return
		}
		if kind != .text, let picture = pasteboard.picture() ?? pasteboard.objects().flatMap(PresentationClipboard.decode).flatMap(\.picture) {
			let natural = PictureCache.size(picture.data, type: picture.type) ?? CGSize(width: 144, height: 144)
			let size = shown.fitted(width: natural.width, height: natural.height)
			let object = PresentationObject(kind: .image(data: picture.data, type: picture.type), frame: shown.placement(width: size.width, height: size.height), style: .plain(font: AppSettings.defaultFont()))
			presentation.add([object], Strings.actionPaste)
			return
		}
		if kind != .picture, let text = pasteboard.text(), !text.isEmpty {
			let font = AppSettings.defaultFont()
			let lines = Double(text.split(separator: "\n", omittingEmptySubsequences: false).count)
			let rect = shown.placement(width: 288, height: lines * font.size * 1.25 + 4)
			let object = PresentationObject(kind: .text(text), frame: rect, style: .plain(font: font))
			presentation.add([object], Strings.actionPaste)
		}
	}

	/// Objects from the clipboard with new identifiers. Hotviews and charts
	/// keep their link in the model they came from while their view is
	/// there; else they become their pictures. Pasted back where they
	/// came from, they move down and right.
	private func pastedObjects(_ clip: PresentationClipboard, into shown: Presentation) -> [PresentationObject] {
		let model = document.model
		let sameModel = clip.document == document.identity
		let offset = sameModel && clip.presentation == shown.id ? 12.0 : 0
		return clip.objects.map { object in
			let linked = object.replacingLinkedObjects { linked in
				if sameModel, let view = linked.linkedView, model.worksheet(view.worksheet)?.view(view.view) != nil {
					return nil
				}
				return clip.pictures[linked.id].map { ($0, UTType.png.identifier) }
			} ?? object
			return linked.withNewIdentifiers().moved(dx: offset, dy: offset)
		}
	}
}

extension UTType {
	nonisolated static let myrioramaObjects = UTType(exportedAs: PresentationClipboard.typeIdentifier, conformingTo: .json)
}

/// Objects of a presentation on the clipboard: where they came from, and
/// pictures of their hotviews for pasting elsewhere.
struct PresentationClipboard: Codable {
	nonisolated static let typeIdentifier = "org.bartosiak.Myriorama.objects"
	/// What a presentation pastes: its own objects, pictures, text.
	static let pastableTypes: [UTType] = [.myrioramaObjects, .png, .tiff, .pdf, .jpeg, .heic, .utf8PlainText, .plainText]
	/// Picture types read from the clipboard, preferred first.
	static let pictureTypes: [UTType] = [.png, .tiff, .pdf, .jpeg, .heic]

	var formatVersion = FileFormat.currentVersion
	var document: UUID
	var presentation: PresentationID
	var objects: [PresentationObject]
	/// PNG of each hotview and chart by its identifier.
	var pictures: [ObjectID: Data]

	init(document: UUID, presentation: PresentationID, objects: [PresentationObject], pictures: [ObjectID: Data]) {
		self.document = document
		self.presentation = presentation
		self.objects = objects
		self.pictures = pictures
	}

	/// A single picture among the objects, pasted as a picture.
	var picture: (data: Data, type: String)? {
		guard objects.count == 1, case .image(let data, let type) = objects[0].kind else {
			return nil
		}
		return (data, type)
	}

	func encoded() -> Data {
		(try? JSONEncoder().encode(self)) ?? Data()
	}

	/// Content from a newer version or that cannot be read is ignored.
	static func decode(_ data: Data) -> PresentationClipboard? {
		guard let clip = try? JSONDecoder().decode(PresentationClipboard.self, from: data), clip.formatVersion <= FileFormat.currentVersion, !clip.objects.isEmpty else {
			return nil
		}
		return clip
	}
}

extension Emphasis {
	/// The same emphasis in the style of a text block.
	var objectKeyPath: WritableKeyPath<ObjectStyle, Bool> {
		switch self {
		case .bold: \.bold
		case .italic: \.italic
		case .underline: \.underline
		case .strikethrough: \.strikethrough
		}
	}
}
