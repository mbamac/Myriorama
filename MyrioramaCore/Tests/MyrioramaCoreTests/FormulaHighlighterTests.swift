// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import Testing
@testable import MyrioramaCore

/// The syntax of formula lines, shown bold in the formula pane.
struct FormulaHighlighterTests {
	/// A worksheet with the items `Sales` and `This` in its rows.
	private func worksheet() throws -> Worksheet {
		var worksheet = Model.makeNew().worksheets[0]
		let row = worksheet.rowCategory.id
		let first = worksheet.rowCategory.items[0].id
		worksheet.apply(try #require(try worksheet.renameItem(first, in: row, to: "Sales")))
		let added = worksheet.addItem(in: row, next: first, before: false)
		worksheet.apply(added.edit)
		worksheet.apply(try #require(try worksheet.renameItem(added.item, in: row, to: "This")))
		return worksheet
	}

	private func syntax(_ text: String, in worksheet: Worksheet) -> [String] {
		let characters = Array(text)
		return FormulaHighlighter(worksheet: worksheet).syntaxRanges(in: text).map { String(characters[$0]) }
	}

	@Test func keywordsFunctionsAndSymbolsAreSyntax() throws {
		let sheet = try worksheet()
		#expect(syntax("Sales = Sales[PREV] + 1", in: sheet) == ["=", "[", "PREV", "]", "+"])
		#expect(syntax("Sales = IF(Sales > 1 #AND# @ERR, \"a\", 0)", in: sheet) == ["=", "IF", "(", ">", "#AND#", "@ERR", ",", ",", ")"])
	}

	@Test func aNameSpelledLikeAKeywordStaysAName() throws {
		let sheet = try worksheet()
		#expect(syntax("This = Sales[PREV] + This", in: sheet) == ["=", "[", "PREV", "]", "+"])
		// In brackets a position word comes first, even with an item `This`.
		#expect(syntax("Sales = Sales[THIS] + This", in: sheet) == ["=", "[", "THIS", "]", "+"])
	}

	@Test func aNameInAnotherWorksheetStaysAName() throws {
		var model = Model.makeNew()
		var other = try worksheet()
		// The second worksheet, named for `Other::` (a new one has its own
		// identifier).
		other.name = "Other"
		model.worksheets.append(other)
		let characters = Array("Item A1 = Other::Sales + Other::This")
		let found = FormulaHighlighter(worksheet: model.worksheets[0], model: model)
			.syntaxRanges(in: String(characters)).map { String(characters[$0]) }
		#expect(found == ["=", "::", "+", "::"])
	}

	/// A misspelt name of one word stays plain, like any other name.
	@Test func anUnknownWordIsNotSyntax() throws {
		let sheet = try worksheet()
		#expect(syntax("Sales = Slaes + 1", in: sheet) == ["=", "+"])
		#expect(syntax("Sales = SUM(Slaes)", in: sheet) == ["=", "SUM", "(", ")"])
	}

	@Test func anUnreadableLineHasNoSyntax() throws {
		#expect(syntax("Sales = \"open[PREV]", in: try worksheet()).isEmpty)
	}
}
