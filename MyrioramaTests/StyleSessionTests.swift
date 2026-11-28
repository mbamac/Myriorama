// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation
import MyrioramaCore
import Testing
@testable import Myriorama

/// Formats given by typed entries, styles, sizes and the model's own
/// formats, through a window's session.
@MainActor
struct StyleSessionTests {
	let document = MyrioramaDocument()
	let undoManager = UndoManager()
	let session: WorksheetSession
	let suite = "MyrioramaTests.\(UUID().uuidString)"

	init() {
		undoManager.groupsByEvent = false
		document.undoManager = undoManager
		session = WorksheetSession(document: document)
		session.settings = UserDefaults(suiteName: suite)!
		// Entries are read in the region's notation.
		session.locale = Locale(identifier: "en_US")
	}

	private func action(_ body: () -> Void) {
		undoManager.beginUndoGrouping()
		body()
		undoManager.endUndoGrouping()
	}

	private var worksheet: Worksheet {
		session.worksheet
	}

	private var firstCell: CellKey {
		session.layout.cellKey(row: 0, column: 0)
	}

	private func style(_ key: CellKey) -> Style {
		StyleResolver(set: worksheet.styleSet(for: session.view), worksheet: worksheet).style(for: key)
	}

	private func enter(_ text: String) {
		session.select(.cell(firstCell))
		action {
			session.beginEditing(replacingWith: text)
			session.commitEditing()
		}
	}

	@Test func typedCurrencyGivesItsFormatInOneStep() {
		enter("$252.85")
		#expect(worksheet.cells[firstCell] == .number(252.85))
		#expect(style(firstCell).format == .number(NumberOptions(places: 2, currency: true)))
		undoManager.undo()
		#expect(worksheet.cells[firstCell] == nil)
		#expect(style(firstCell).format == .general)
	}

	@Test func laterEntryInPercentCellShowsPercent() {
		enter("87%")
		enter("1.2")
		#expect(worksheet.cells[firstCell] == .number(1.2))
		#expect(style(firstCell).format == .number(NumberOptions(places: 0, percent: true)))
		#expect(ValueFormatter(locale: Locale(identifier: "en_US")).text(for: 1.2, format: style(firstCell).format!) == "120%")
	}

	@Test func autoFormatOffKeepsGeneral() {
		session.settings.set(false, forKey: SettingsKey.autoFormatCells)
		enter("25-Sep-93")
		#expect(worksheet.cells[firstCell] == .number(34237))
		#expect(style(firstCell).format == .general)
	}

	@Test func boldTogglesOverTheSelectionAndUndoes() {
		session.select(.cell(firstCell))
		#expect(!session.isOn(.bold))
		action {
			session.toggle(.bold)
		}
		#expect(session.isOn(.bold))
		#expect(undoManager.undoActionName == String(localized: Strings.actionChangeStyle))
		action {
			session.toggle(.bold)
		}
		#expect(!session.isOn(.bold))
		undoManager.undo()
		#expect(session.isOn(.bold))
	}

	@Test func numberFormatFromTheMenu() {
		session.select(.cell(firstCell))
		action {
			session.setNumberFormat(.code("0.00%"))
		}
		#expect(session.shownStyle?.format == .code("0.00%"))
		#expect(undoManager.undoActionName == String(localized: Strings.actionChangeFormat))
	}

	@Test func clearStylesKeepsTheValue() {
		enter("$5.00")
		action {
			session.toggle(.italic)
		}
		action {
			session.clearStyles()
		}
		#expect(style(firstCell).italic == false)
		#expect(style(firstCell).format == .general)
		#expect(worksheet.cells[firstCell] == .number(5))
	}

	@Test func resizeSetsTheWidthAndBelowMinimumHides() {
		session.select(.cell(firstCell))
		let column = session.layout.columns[0].last!
		action {
			session.resize(.columns, entry: 0, to: 120)
		}
		#expect(worksheet.styleSet(for: session.view).width(of: column) == 120)
		#expect(undoManager.undoActionName == String(localized: Strings.actionResize))
		// The only column cannot be hidden: the view keeps one.
		action {
			session.resize(.columns, entry: 0, to: 1)
		}
		#expect(session.view.hidden.isEmpty)
		#expect(worksheet.styleSet(for: session.view).width(of: column) == 120)
	}

	@Test func editorShowsTheFontOfTheEditedCell() throws {
		session.select(.cell(firstCell))
		action {
			session.setFont(size: 24)
			session.toggle(.bold)
		}
		session.beginEditing()
		let edited = try #require(session.editorStyle)
		#expect(edited.style.fontSize == 24)
		#expect(edited.style.bold == true)
		session.cancelEditing()

		// The name of an item keeps the default font.
		let category = worksheet.categories[0]
		session.select(.items(ItemSelection(category: category.id, item: category.items[0].id)))
		session.beginEditing()
		let name = try #require(session.editorStyle)
		#expect((name.style.fontSize ?? name.fallback.size) == worksheet.styleSet(for: session.view).font.size)
		#expect(name.style.bold != true)
		session.cancelEditing()
	}

	@Test func newItemTakesTheStylesOfTheSelectedOne() {
		let category = worksheet.categories[0]
		session.select(.items(ItemSelection(category: category.id, item: category.items[0].id)))
		action {
			session.toggle(.bold)
		}
		action {
			session.addItem(before: false)
		}
		session.cancelEditing()
		let added = worksheet.categories[0].items[1].id
		let key = CellKey([added, worksheet.categories[1].items[0].id])
		#expect(style(key).bold == true)
	}

	@Test func ownFormatsAreOneStep() {
		action {
			session.setCustomFormats(["0.000"])
		}
		#expect(session.customFormats == ["0.000"])
		#expect(undoManager.undoActionName == String(localized: Strings.actionEditFormats))
		undoManager.undo()
		#expect(session.customFormats.isEmpty)
	}

	@Test func sizesAreShownInTheChosenUnits() {
		#expect(Units.inches.text(points: 72) == String(localized: Strings.size(1.0.formatted(.number.precision(.fractionLength(2))), in: .inches)))
		#expect(Units.points.text(points: 72.4).hasPrefix("72"))
	}
}
