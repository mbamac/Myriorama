// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation
import MyrioramaCore

/// Every command of the program that acts on a document: whether it changes
/// it, and the name of its Undo step when it does. Each changing command
/// is one Undo step; the test of Undo and Redo goes through this table.
nonisolated enum DocumentCommand: String, CaseIterable, Sendable {
	// Cells and the clipboard
	case enterData
	case clear
	case cut
	case copy
	case paste
	case pasteSpecial
	case dataFill
	// Items and categories
	case addItem
	case addItems
	case renameItem
	case deleteItem
	case moveItems
	case sortItems
	case addCategory
	case renameCategory
	case deleteCategory
	case moveCategory
	// Groups
	case groupItems
	case renameGroup
	case deleteGroup
	case ungroupItems
	case addGroupSummary
	case collapseGroup
	case expandGroup
	// Formulas and calculation
	case editFormula
	case insertFormulaLine
	case deleteFormulas
	case moveFormula
	case checkFormulas
	case changeSettings
	case recalculate
	case markFormulas
	// Worksheets and views
	case addWorksheet
	case renameWorksheet
	case deleteWorksheet
	case duplicateWorksheet
	case copyView
	case pasteWorksheet
	case importText
	case exportText
	case addView
	case renameView
	case deleteView
	case hideItems
	case showItems
	case showAll
	case changeViewSettings
	case editNote
	// Printing
	case changePageSetup
	case addPageBreak
	case clearPageBreak
	case print
	// Styles and formats
	case changeStyle
	case changeFormat
	case resize
	case editFormats
	// Presentations
	case addPresentation
	case renamePresentation
	case deletePresentation
	case drawShape
	case drawTextBlock
	case editText
	case moveObjects
	case resizeObject
	case deleteObjects
	case bringToFront
	case sendToBack
	case groupObjects
	case ungroupObjects
	case changeObjectStyle
	case changePresentationSettings
	case editPresentationNote
	case createHotview
	case createChart
	case changeChart
	case cutObjects
	case copyObjects
	case pasteObjects
	case deleteViewWithHotview
	// Selection and windows
	case select
	case showPage
	case showPresentation

	/// Whether the command changes the document, and so is an Undo step.
	var modifiesDocument: Bool {
		actionName != nil
	}

	/// The name of the Undo step; `nil` for a command that changes nothing
	/// saved (the selection and the page shown are saved without being
	/// changes).
	var actionName: LocalizedStringResource? {
		switch self {
		case .enterData: Strings.actionEnterData
		case .clear: Strings.actionClear
		case .cut: Strings.actionCut
		case .paste: Strings.actionPaste
		case .pasteSpecial: Strings.actionPasteSpecial
		case .dataFill: Strings.actionDataFill
		case .addItem: Strings.actionAddItem
		case .addItems: Strings.actionAddItems
		case .renameItem: Strings.actionRenameItem
		case .deleteItem: Strings.actionDeleteItem
		case .moveItems: Strings.actionMoveItems
		case .sortItems: Strings.actionSortItems
		case .addCategory: Strings.actionAddCategory
		case .renameCategory: Strings.actionRenameCategory
		case .deleteCategory: Strings.actionDeleteCategory
		case .moveCategory: Strings.actionMoveCategory
		case .groupItems: Strings.actionGroupItems
		case .renameGroup: Strings.actionRenameGroup
		case .deleteGroup: Strings.actionDeleteGroup
		case .ungroupItems: Strings.actionUngroupItems
		case .addGroupSummary: Strings.actionAddGroupSummary
		case .collapseGroup: Strings.actionCollapseGroup
		case .expandGroup: Strings.actionExpandGroup
		case .editFormula: Strings.actionEditFormula
		case .insertFormulaLine: Strings.actionInsertFormulaLine
		case .deleteFormulas: Strings.actionDeleteFormulas
		case .moveFormula: Strings.actionMoveFormula
		case .checkFormulas: Strings.actionCheckFormulas
		case .changeSettings: Strings.actionChangeSettings
		case .addWorksheet: Strings.actionAddWorksheet
		case .renameWorksheet: Strings.actionRenameWorksheet
		case .deleteWorksheet: Strings.actionDeleteWorksheet
		case .duplicateWorksheet: Strings.actionDuplicateWorksheet
		case .pasteWorksheet: Strings.actionPasteWorksheet
		case .importText: Strings.actionImportText
		case .addView: Strings.actionAddView
		case .renameView: Strings.actionRenameView
		case .deleteView: Strings.actionDeleteView
		case .hideItems: Strings.actionHideItems
		case .showItems: Strings.actionShowItems
		case .showAll: Strings.actionShowAll
		case .changeViewSettings: Strings.actionChangeViewSettings
		case .editNote: Strings.actionEditNote
		case .changePageSetup: Strings.actionChangePageSetup
		case .addPageBreak: Strings.actionAddPageBreak
		case .clearPageBreak: Strings.actionClearPageBreak
		case .changeStyle: Strings.actionChangeStyle
		case .changeFormat: Strings.actionChangeFormat
		case .resize: Strings.actionResize
		case .editFormats: Strings.actionEditFormats
		case .addPresentation: Strings.actionAddPresentation
		case .renamePresentation: Strings.actionRenamePresentation
		case .deletePresentation: Strings.actionDeletePresentation
		case .drawShape: Strings.actionDraw(.rectangle)
		case .drawTextBlock: Strings.actionDraw(.text)
		case .editText: Strings.actionEditText
		case .moveObjects: Strings.actionMove
		case .resizeObject: Strings.actionResize
		case .deleteObjects: Strings.actionDeleteObjects
		case .bringToFront: Strings.actionBringToFront
		case .sendToBack: Strings.actionSendToBack
		case .groupObjects: Strings.actionGroupObjects
		case .ungroupObjects: Strings.actionUngroupObjects
		case .changeObjectStyle: Strings.actionChangeStyle
		case .changePresentationSettings: Strings.actionChangePresentationSettings
		case .editPresentationNote: Strings.actionEditNote
		case .createHotview: Strings.actionCreateHotview
		case .createChart: Strings.actionCreateChart
		case .changeChart: Strings.actionChangeChart
		case .cutObjects: Strings.actionCut
		case .pasteObjects: Strings.actionPaste
		case .deleteViewWithHotview: Strings.actionDeleteView
		case .copy, .recalculate, .markFormulas, .copyView, .exportText, .select, .showPage, .copyObjects, .showPresentation, .print: nil
		}
	}
}
