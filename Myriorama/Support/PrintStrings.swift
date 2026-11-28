// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation

/// Texts of page setup, page breaks and printing.
nonisolated extension Strings {
	static let pageSetupCommand = LocalizedStringResource("command.pageSetup")
	static let printCommand = LocalizedStringResource("command.print")
	static let addPageBreak = LocalizedStringResource("command.addPageBreak")
	static let clearPageBreak = LocalizedStringResource("command.clearPageBreak")
	static let actionChangePageSetup = LocalizedStringResource("action.changePageSetup")
	static let actionAddPageBreak = LocalizedStringResource("action.addPageBreak")
	static let actionClearPageBreak = LocalizedStringResource("action.clearPageBreak")

	static let pageSetupContent = LocalizedStringResource("pageSetup.content")
	static let pageSetupDataPane = LocalizedStringResource("pageSetup.dataPane")
	static let pageSetupFormulaPane = LocalizedStringResource("pageSetup.formulaPane")
	static let pageSetupBothPanes = LocalizedStringResource("pageSetup.bothPanes")
	static let pageSetupItemNames = LocalizedStringResource("pageSetup.itemNames")
	static let pageSetupAllPages = LocalizedStringResource("pageSetup.allPages")
	static let pageSetupTopAndLeftPages = LocalizedStringResource("pageSetup.topAndLeftPages")
	static let pageSetupPageOrder = LocalizedStringResource("pageSetup.pageOrder")
	static let pageSetupLeftToRight = LocalizedStringResource("pageSetup.leftToRight")
	static let pageSetupTopToBottom = LocalizedStringResource("pageSetup.topToBottom")
	static let pageSetupMargins = LocalizedStringResource("pageSetup.margins")
	static let pageSetupTop = LocalizedStringResource("pageSetup.top")
	static let pageSetupBottom = LocalizedStringResource("pageSetup.bottom")
	static let pageSetupLeft = LocalizedStringResource("pageSetup.left")
	static let pageSetupRight = LocalizedStringResource("pageSetup.right")
	static let pageSetupCenterHorizontally = LocalizedStringResource("pageSetup.centerHorizontally")
	static let pageSetupCenterVertically = LocalizedStringResource("pageSetup.centerVertically")
	static let pageSetupFitToPage = LocalizedStringResource("pageSetup.fitToPage")
	static let pageSetupFirstPageNumber = LocalizedStringResource("pageSetup.firstPageNumber")
	static let pageSetupHeaderFooter = LocalizedStringResource("pageSetup.headerFooter")
	static let pageSetupHeader = LocalizedStringResource("pageSetup.header")
	static let pageSetupFooter = LocalizedStringResource("pageSetup.footer")
	static let pageSetupInsert = LocalizedStringResource("pageSetup.insert")
	static let pageSetupFont = LocalizedStringResource("pageSetup.font")
	static let pageSetupDefaultFont = LocalizedStringResource("pageSetup.defaultFont")
	static let pageSetupFontSize = LocalizedStringResource("pageSetup.fontSize")
	static let pageSetupTitle = LocalizedStringResource("pageSetup.title")

	/// Label of a button inserting a header code.
	static func headerCode(_ code: HeaderCode) -> LocalizedStringResource {
		switch code {
		case .page: LocalizedStringResource("pageSetup.code.page")
		case .pages: LocalizedStringResource("pageSetup.code.pages")
		case .date: LocalizedStringResource("pageSetup.code.date")
		case .time: LocalizedStringResource("pageSetup.code.time")
		case .view: LocalizedStringResource("pageSetup.code.view")
		case .part: LocalizedStringResource("pageSetup.code.part")
		case .model: LocalizedStringResource("pageSetup.code.model")
		case .file: LocalizedStringResource("pageSetup.code.file")
		case .left: LocalizedStringResource("pageSetup.code.left")
		case .center: LocalizedStringResource("pageSetup.code.center")
		case .right: LocalizedStringResource("pageSetup.code.right")
		}
	}

	/// Symbol of a unit after a field.
	static func unitSymbol(_ unit: Units) -> LocalizedStringResource {
		switch unit {
		case .inches: LocalizedStringResource("unitSymbol.inches")
		case .centimeters: LocalizedStringResource("unitSymbol.centimeters")
		case .points: LocalizedStringResource("unitSymbol.points")
		case .picas: LocalizedStringResource("unitSymbol.picas")
		}
	}

	static let printRange = LocalizedStringResource("print.range")
	static let printAll = LocalizedStringResource("print.all")
	static let printSelection = LocalizedStringResource("print.selection")
}
