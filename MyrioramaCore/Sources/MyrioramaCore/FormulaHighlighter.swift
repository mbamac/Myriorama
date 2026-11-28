// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

/// Finds the syntax of formula lines for showing it emphasized. Built once
/// for a worksheet: it reads every name, so a name spelled like a keyword
/// or a function stays a name.
public struct FormulaHighlighter: Sendable {
	private let names: NameTable
	/// Names of the other worksheets, read after `::`.
	private let model: ModelNames?

	public init(worksheet: Worksheet, model: Model? = nil) {
		names = NameTable(worksheet)
		self.model = model.map(ModelNames.init)
	}

	/// Character ranges of the language's own parts of a line: keywords,
	/// functions, constants and symbols, as opposed to names, numbers and
	/// texts. None when the line cannot be read. A word the language does
	/// not know is a misspelt name, not syntax.
	public func syntaxRanges(in text: String) -> [Range<Int>] {
		guard let tokens = try? FormulaLexer.tokens(of: text, names: names, model: model) else {
			return []
		}
		return tokens.compactMap { token in
			switch token.kind {
			case .word(let word, _):
				Self.isLanguageWord(word) ? token.range : nil
			case .symbol:
				token.range
			default:
				nil
			}
		}
	}

	/// Keywords, position words, constants and function names.
	static func isLanguageWord(_ word: String) -> Bool {
		word == "IN" || FormulaLexer.positionWords.contains(word) || BuiltinFunction.constants.contains(word) || BuiltinFunction(rawValue: word) != nil
	}
}
