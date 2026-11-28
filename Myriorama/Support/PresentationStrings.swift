// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation
import MyrioramaCore

/// Interface texts of presentations. The words are in
/// `Localizable.xcstrings`.
nonisolated extension Strings {
	// Commands and menus
	static let createPresentation = LocalizedStringResource("command.createPresentation")
	static let createHotview = LocalizedStringResource("command.createHotview")
	static let drawMenu = LocalizedStringResource("command.drawMenu")
	static let presentationMenu = LocalizedStringResource("command.presentationMenu")
	static let bringToFront = LocalizedStringResource("command.bringToFront")
	static let sendToBack = LocalizedStringResource("command.sendToBack")
	static let groupObjects = LocalizedStringResource("command.groupObjects")
	static let ungroupObjects = LocalizedStringResource("command.ungroupObjects")
	static let showGrid = LocalizedStringResource("command.showGrid")
	static let alignToGrid = LocalizedStringResource("command.alignToGrid")
	static let newPresentation = LocalizedStringResource("sidebar.newPresentation")
	static let presentations = LocalizedStringResource("sidebar.presentations")
	static let objectMoveLeft = LocalizedStringResource("object.moveLeft")
	static let objectMoveRight = LocalizedStringResource("object.moveRight")
	static let objectMoveUp = LocalizedStringResource("object.moveUp")
	static let objectMoveDown = LocalizedStringResource("object.moveDown")

	static func drawCommand(_ kind: DrawnKind) -> LocalizedStringResource {
		switch kind {
		case .line: LocalizedStringResource("command.drawLine")
		case .oval: LocalizedStringResource("command.drawOval")
		case .rectangle: LocalizedStringResource("command.drawRectangle")
		case .text: LocalizedStringResource("command.drawTextBlock")
		}
	}

	// Toolbar
	static let toolbarHotview = LocalizedStringResource("toolbar.hotview")
	static let toolSelect = LocalizedStringResource("toolbar.toolSelect")
	static let toolLine = LocalizedStringResource("command.drawLine")
	static let toolOval = LocalizedStringResource("command.drawOval")
	static let toolRectangle = LocalizedStringResource("command.drawRectangle")
	static let toolTextBlock = LocalizedStringResource("command.drawTextBlock")

	// Undo steps
	static let actionAddPresentation = LocalizedStringResource("action.addPresentation")
	static let actionRenamePresentation = LocalizedStringResource("action.renamePresentation")
	static let actionDeletePresentation = LocalizedStringResource("action.deletePresentation")
	static let actionEditText = LocalizedStringResource("action.editText")
	static let actionMove = LocalizedStringResource("action.move")
	static let actionDeleteObjects = LocalizedStringResource("action.deleteObjects")
	static let actionBringToFront = LocalizedStringResource("command.bringToFront")
	static let actionSendToBack = LocalizedStringResource("command.sendToBack")
	static let actionGroupObjects = LocalizedStringResource("action.groupObjects")
	static let actionUngroupObjects = LocalizedStringResource("action.ungroupObjects")
	static let actionChangePresentationSettings = LocalizedStringResource("action.changePresentationSettings")
	static let actionCreateHotview = LocalizedStringResource("action.createHotview")

	static func actionDraw(_ kind: DrawnKind) -> LocalizedStringResource {
		switch kind {
		case .line: LocalizedStringResource("action.drawLine")
		case .oval: LocalizedStringResource("action.drawOval")
		case .rectangle: LocalizedStringResource("action.drawRectangle")
		case .text: LocalizedStringResource("action.drawTextBlock")
		}
	}

	// Status bar
	static func partNameInUse(_ name: String) -> LocalizedStringResource {
		LocalizedStringResource("status.partNameInUse \(name)")
	}

	static func drawHint(_ kind: DrawnKind) -> LocalizedStringResource {
		switch kind {
		case .line: LocalizedStringResource("hint.drawLine")
		case .oval: LocalizedStringResource("hint.drawOval")
		case .rectangle: LocalizedStringResource("hint.drawRectangle")
		case .text: LocalizedStringResource("hint.drawTextBlock")
		}
	}

	static func objectCount(_ count: Int) -> LocalizedStringResource {
		LocalizedStringResource("object.count \(count)")
	}

	// Objects
	static let presentationSurface = LocalizedStringResource("presentation.surface")
	static let textBlock = LocalizedStringResource("object.textBlock")
	static let hotviewMissing = LocalizedStringResource("object.hotviewMissing")

	/// The kind of an object, for the status bar and VoiceOver; a hotview
	/// names its view when the model is given.
	static func objectKindName(_ object: PresentationObject, model: Model? = nil) -> LocalizedStringResource {
		switch object.kind {
		case .line: LocalizedStringResource("object.line")
		case .oval: LocalizedStringResource("object.oval")
		case .rectangle: LocalizedStringResource("object.rectangle")
		case .text: LocalizedStringResource("object.textBlock")
		case .image: LocalizedStringResource("object.picture")
		case .group: LocalizedStringResource("object.group")
		case .hotview(let hotview):
			if let sheet = model?.worksheet(hotview.worksheet), let view = sheet.view(hotview.view) {
				LocalizedStringResource("object.hotviewOf \(sheet.name) \(view.name)")
			} else {
				LocalizedStringResource("object.hotview")
			}
		case .chart(let chart):
			if let sheet = model?.worksheet(chart.worksheet), let view = sheet.view(chart.view) {
				chartOf(sheet.name, view.name)
			} else {
				chartObject
			}
		}
	}

	/// The text of a block and where the object lies, in points.
	static func objectDescription(_ object: PresentationObject) -> LocalizedStringResource {
		let frame = object.frame
		let (x, y, width, height) = (Int(frame.x.rounded()), Int(frame.y.rounded()), Int(frame.width.rounded()), Int(frame.height.rounded()))
		if case .text(let text) = object.kind {
			return LocalizedStringResource("object.textAndPosition \(text) \(x) \(y) \(width) \(height)")
		}
		return LocalizedStringResource("object.position \(x) \(y) \(width) \(height)")
	}

	/// Between values and rows of a hotview read out.
	static let listSeparator = LocalizedStringResource("object.listSeparator")
	static let editText = LocalizedStringResource("object.editText")
	static let showHotviewSource = LocalizedStringResource("object.showView")

	static func groupDescription(_ members: String, place: String) -> LocalizedStringResource {
		LocalizedStringResource("object.groupOf \(members) \(place)")
	}

	/// One row of a hotview read out: its names, then its values.
	static func hotviewRow(_ names: String, values: String) -> LocalizedStringResource {
		LocalizedStringResource("object.hotviewRow \(names) \(values)")
	}

	/// What a hotview shows: its column names, then its rows.
	static func hotviewValues(columns: String, rows: String) -> LocalizedStringResource {
		LocalizedStringResource("object.hotviewValues \(columns) \(rows)")
	}

	static func moreRows(_ count: Int) -> LocalizedStringResource {
		LocalizedStringResource("object.moreRows \(count)")
	}

	// Sheets
	static let addHotviewTitle = LocalizedStringResource("hotview.title")
	static let addTo = LocalizedStringResource("hotview.addTo")
	static let newPresentationChoice = LocalizedStringResource("hotview.newPresentation")
	static let addButton = LocalizedStringResource("hotview.add")
	static let pasteAsPicture = LocalizedStringResource("presentationPaste.picture")
	static let pasteAsText = LocalizedStringResource("presentationPaste.text")
	static let pasteButton = LocalizedStringResource("pasteSpecial.paste")

	// Inspector
	static let inspectorPresentation = LocalizedStringResource("inspector.presentation")
	static let positionAndSize = LocalizedStringResource("objectStyle.positionAndSize")
	static let objectX = LocalizedStringResource("objectStyle.x")
	static let objectY = LocalizedStringResource("objectStyle.y")
	static let objectWidth = LocalizedStringResource("objectStyle.width")
	static let objectHeight = LocalizedStringResource("objectStyle.height")
	static let blackColor = LocalizedStringResource("objectStyle.black")
	static let arrowsLabel = LocalizedStringResource("objectStyle.arrows")
	static let shadowLabel = LocalizedStringResource("objectStyle.shadow")
	static let textLabel = LocalizedStringResource("objectStyle.text")
	static let gridSection = LocalizedStringResource("presentation.grid")
	static let gridWidth = LocalizedStringResource("presentation.gridWidth")
	static let gridHeight = LocalizedStringResource("presentation.gridHeight")
	static let alignObjectsToGrid = LocalizedStringResource("presentation.alignObjectsToGrid")
	static let pagesSection = LocalizedStringResource("presentation.pages")
	static let horizontalPages = LocalizedStringResource("presentation.horizontalPages")
	static let verticalPages = LocalizedStringResource("presentation.verticalPages")
	static let showPageBreaks = LocalizedStringResource("presentation.showPageBreaks")

	static func arrows(_ placement: ArrowPlacement) -> LocalizedStringResource {
		switch placement {
		case .none: LocalizedStringResource("objectStyle.arrowsNone")
		case .end: LocalizedStringResource("objectStyle.arrowsEnd")
		case .both: LocalizedStringResource("objectStyle.arrowsBoth")
		}
	}

	static func shadow(_ shadow: ObjectShadow) -> LocalizedStringResource {
		switch shadow {
		case .none: LocalizedStringResource("objectStyle.shadowNone")
		case .small: LocalizedStringResource("objectStyle.shadowSmall")
		case .large: LocalizedStringResource("objectStyle.shadowLarge")
		}
	}
}
