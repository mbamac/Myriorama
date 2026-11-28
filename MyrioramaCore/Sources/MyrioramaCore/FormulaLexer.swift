// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation

/// A part of a worksheet a name in a formula can stand for.
public enum NameTarget: Hashable, Sendable {
	case item(CategoryID, ItemID)
	case group(CategoryID, GroupID)
	case category(CategoryID)

	var category: CategoryID {
		switch self {
		case .item(let category, _), .group(let category, _), .category(let category):
			category
		}
	}

	var member: Member? {
		switch self {
		case .item(_, let item):
			.item(item)
		case .group(_, let group):
			.group(group)
		case .category:
			nil
		}
	}
}

enum Symbol: Equatable, Sendable {
	case equal, notEqual, less, greater, lessEqual, greaterEqual
	case plus, minus, times, divide, power, ampersand
	case leftParenthesis, rightParenthesis, comma, semicolon
	case colon, doubleColon, dotDot, dot, leftBracket, rightBracket
	case and, or, not
}

struct Token: Equatable, Sendable {
	enum Kind: Equatable, Sendable {
		case number(Double)
		case string(String)
		/// A name of items, groups or a category of the worksheet: every
		/// part of the worksheet with that name, as members of different
		/// groups may share one.
		case name([NameTarget])
		/// Text in name position that names nothing in the worksheet.
		case unknownName(String)
		/// An identifier: function, constant or keyword, upper-cased; `at`
		/// when written with the `@` prefix.
		case word(String, at: Bool)
		/// A worksheet of the model, written before `::`.
		case worksheet(WorksheetID)
		/// A name before `::` that names no worksheet.
		case unknownWorksheet(String)
		case symbol(Symbol)
		case end
	}

	var kind: Kind
	/// Character offsets in the formula line.
	var range: Range<Int>
	/// The token belongs to a region in another worksheet, after `::`; its
	/// names are that worksheet's, or none when the worksheet is unknown.
	var isForeign = false
}

/// Names of the worksheets of a model with the names of their parts, for
/// formulas referring to other worksheets.
struct ModelNames: Sendable {
	let ids: [WorksheetID]
	let tables: [NameTable]
	private let indices: [String: Int]

	init(_ model: Model) {
		ids = model.worksheets.map(\.id)
		tables = model.worksheets.map(NameTable.init)
		var indices: [String: Int] = [:]
		for (index, worksheet) in model.worksheets.enumerated() where indices[worksheet.name.lowercased()] == nil {
			indices[worksheet.name.lowercased()] = index
		}
		self.indices = indices
	}

	func index(ofSheet name: String) -> Int? {
		indices[name.lowercased()]
	}

	func index(of id: WorksheetID) -> Int? {
		ids.firstIndex(of: id)
	}
}

/// Names of a worksheet for longest-match lookup, compared without regard
/// to case.
struct NameTable: Sendable {
	private var targets: [String: [NameTarget]] = [:]
	private var spellings: [NameTarget: String] = [:]
	private(set) var longest = 0

	init() {}

	init(_ worksheet: Worksheet) {
		for category in worksheet.categories {
			add(category.name, .category(category.id))
			for item in category.items {
				add(item.name, .item(category.id, item.id))
			}
			for group in category.groups {
				add(group.name, .group(category.id, group.id))
			}
		}
	}

	private mutating func add(_ name: String, _ target: NameTarget) {
		let key = name.lowercased()
		targets[key, default: []].append(target)
		spellings[target] = name
		longest = max(longest, name.count)
	}

	/// Every part named `name`; `nil` when there is none.
	func targets(_ name: String) -> [NameTarget]? {
		targets[name.lowercased()]
	}

	func name(of target: NameTarget) -> String? {
		spellings[target]
	}

	var allNames: Dictionary<NameTarget, String>.Values {
		spellings.values
	}
}

/// What went wrong in a formula line, with the place to underline.
public struct FormulaProblem: Error, Equatable, Sendable {
	public enum Kind: Equatable, Sendable {
		case unknownName(String, suggestion: String?)
		/// Members of several groups have the name; `example` shows one
		/// written with its group.
		case ambiguousName(String, example: String)
		case unknownFunction(String)
		case missingClosingParenthesis
		case extraClosingParenthesis
		case missingClosingQuote
		case missingClosingApostrophe
		case missingClosingBracket
		case missingAfter(String)
		case needsEquals
		case leftSideNotReference
		case cannotUseHere(String)
		case wrongArgumentCount(function: String, count: Int)
		case tooFewArguments(function: String, minimum: Int)
		/// Optional arguments: between `minimum` and `maximum`.
		case argumentCountRange(function: String, minimum: Int, maximum: Int)
		case takesNoArguments(function: String)
		/// The argument at `position` (from 1) must be a reference to cells.
		case needsReference(function: String, position: Int)
		case sameCategory(String, String, category: String)
		case previousAndNext
		case positionAfterIn
		case positionCategories
		case positionOnLeft
		case positionWithOtherWorksheet
		case functionAfterWorksheet
		case mismatch
		case circular
	}

	public var kind: Kind
	/// Character offsets in the formula line; empty for warnings that
	/// concern the whole formula.
	public var range: Range<Int>

	public init(_ kind: Kind, range: Range<Int>) {
		self.kind = kind
		self.range = range
	}
}

struct FormulaLexer {
	let characters: [Character]
	/// Names of the formula's own worksheet.
	let ownNames: NameTable
	/// Worksheets of the model; without them every name before `::` is an
	/// unknown worksheet.
	let model: ModelNames?
	/// Names used for the current token: another worksheet's after `::`.
	private var names: NameTable
	private(set) var tokens: [Token] = []
	private var position = 0
	/// Inside a region of another worksheet.
	private var isForeign = false
	private var bracketDepth = 0

	/// Characters that end a bare name, unless the longest match of a known
	/// name runs through them (`Year-End`; only a hyphen goes unquoted in a
	/// spelled name, `formulaSpelling`).
	static let reserved: Set<Character> = ["=", "+", "*", "/", "^", ".", "[", "]", ":", ",", ";", "(", ")", "&", "<", ">", "\"", "'", "-"]

	init(_ text: String, names: NameTable, model: ModelNames? = nil) {
		characters = Array(text)
		ownNames = names
		self.names = names
		self.model = model
	}

	/// Splits the line into tokens up to a comment. A comment-only or empty
	/// line gives only the end token.
	static func tokens(of text: String, names: NameTable, model: ModelNames? = nil) throws(FormulaProblemError) -> [Token] {
		var lexer = FormulaLexer(text, names: names, model: model)
		try lexer.run()
		return lexer.tokens
	}

	private mutating func run() throws(FormulaProblemError) {
		while true {
			skipSpaces()
			guard position < characters.count else {
				break
			}
			if characters[position] == "/", peek(1) == "/" {
				break
			}
			try next()
		}
		tokens.append(Token(kind: .end, range: characters.count..<characters.count))
	}

	private func peek(_ offset: Int) -> Character? {
		let index = position + offset
		return index < characters.count ? characters[index] : nil
	}

	private mutating func skipSpaces() {
		while position < characters.count, characters[position].isWhitespace {
			position += 1
		}
	}

	private mutating func emit(_ kind: Token.Kind, from start: Int) {
		if case .symbol(let symbol) = kind {
			switch symbol {
			case .doubleColon:
				enterWorksheet()
				tokens.append(Token(kind: kind, range: start..<position))
				return
			case .leftBracket:
				bracketDepth += 1
			case .rightBracket:
				bracketDepth = max(bracketDepth - 1, 0)
			case .colon, .dot, .dotDot:
				break
			default:
				// Any other symbol outside brackets ends a region.
				if bracketDepth == 0 {
					leaveWorksheet()
				}
			}
		}
		tokens.append(Token(kind: kind, range: start..<position, isForeign: isForeign))
	}

	/// After `::` names are looked up in the worksheet written before it.
	private mutating func enterWorksheet() {
		isForeign = true
		bracketDepth = 0
		if case .worksheet(let id) = tokens.last?.kind, let model, let index = model.index(of: id) {
			names = model.tables[index]
		} else {
			names = NameTable()
		}
	}

	private mutating func leaveWorksheet() {
		isForeign = false
		names = ownNames
	}

	/// Text from `index` up to `::`, when only spaces and characters
	/// allowed in bare names stand between: a worksheet name. A hyphen
	/// belongs to the name only when the text with it names a worksheet
	/// (`Sales-East::Total`); otherwise it is a minus (`A-Sheet2::B`).
	private func worksheetName(at index: Int) -> (name: String, end: Int)? {
		if let model, let hyphenated = worksheetName(at: index, allowingHyphens: true), hyphenated.name.contains("-"), model.index(ofSheet: hyphenated.name) != nil {
			return hyphenated
		}
		return worksheetName(at: index, allowingHyphens: false)
	}

	private func worksheetName(at index: Int, allowingHyphens: Bool) -> (name: String, end: Int)? {
		var end = index
		while end < characters.count, !Self.reserved.contains(characters[end]) || (allowingHyphens && characters[end] == "-"), characters[end] != "@" {
			end += 1
		}
		guard end + 1 < characters.count, characters[end] == ":", characters[end + 1] == ":" else {
			return nil
		}
		var nameEnd = end
		while nameEnd > index, characters[nameEnd - 1].isWhitespace {
			nameEnd -= 1
		}
		guard nameEnd > index else {
			return nil
		}
		return (String(characters[index..<nameEnd]), nameEnd)
	}

	private mutating func emitWorksheet(_ name: String, from start: Int) {
		if let model, let index = model.index(ofSheet: name) {
			emit(.worksheet(model.ids[index]), from: start)
		} else {
			emit(.unknownWorksheet(name), from: start)
		}
	}

	private mutating func next() throws(FormulaProblemError) {
		let start = position
		let character = characters[position]

		// `In` opens a restricting clause only at the start of the line and
		// when no name begins there.
		if tokens.isEmpty, matchName(at: position) == nil, isWord("IN", at: position), peek(2)?.isWhitespace == true {
			position += 2
			emit(.word("IN", at: false), from: start)
			return
		}

		if character.isNumber || (character == "." && peek(1)?.isNumber == true) {
			if case .symbol(.colon) = tokens.last?.kind {
				// Digits after `:` name an item.
				lexDigitName()
			} else {
				lexNumber()
			}
			return
		}

		switch character {
		case "\"":
			try lexString()
			return
		case "'":
			try lexQuotedName()
			return
		default:
			break
		}

		// After `[` stands a position: its words come before names, so an
		// item named like one (`This`) does not hide it.
		if case .symbol(.leftBracket) = tokens.last?.kind {
			for word in Self.positionWords where isWord(word, at: position) {
				let end = position + word.count
				if end == characters.count || !(characters[end].isLetter || characters[end].isNumber) {
					position = end
					emit(.word(word, at: false), from: start)
					return
				}
			}
		}

		if !isForeign, !character.isWhitespace, let (name, end) = worksheetName(at: position) {
			position = end
			emitWorksheet(name, from: start)
			return
		}

		if let symbol = lexSymbol() {
			emit(.symbol(symbol), from: start)
			return
		}

		if let (target, end) = matchName(at: position) {
			position = end
			emit(.name(target), from: start)
			return
		}

		if character == "@" {
			position += 1
			let word = readWord()
			emit(.word(word.uppercased(), at: true), from: start)
			return
		}

		lexUnknownRun()
	}

	/// Words of a position in `[ ]`; the parser accepts the same.
	static let positionWords = ["THIS", "PREV", "NEXT", "FIRST", "LAST"]

	private func isWord(_ word: String, at index: Int) -> Bool {
		let letters = Array(word)
		guard index + letters.count <= characters.count else {
			return false
		}
		for (offset, letter) in letters.enumerated() where characters[index + offset].uppercased() != String(letter) {
			return false
		}
		return true
	}

	private mutating func lexSymbol() -> Symbol? {
		let character = characters[position]
		let following = peek(1)
		func take(_ count: Int, _ symbol: Symbol) -> Symbol {
			position += count
			return symbol
		}
		switch character {
		case "=": return take(1, .equal)
		case "<":
			if following == ">" {
				return take(2, .notEqual)
			}
			if following == "=" {
				return take(2, .lessEqual)
			}
			return take(1, .less)
		case ">":
			return following == "=" ? take(2, .greaterEqual) : take(1, .greater)
		case "+": return take(1, .plus)
		case "-": return take(1, .minus)
		case "*": return take(1, .times)
		case "/": return take(1, .divide)
		case "^": return take(1, .power)
		case "&": return take(1, .ampersand)
		case "(": return take(1, .leftParenthesis)
		case ")": return take(1, .rightParenthesis)
		case ",": return take(1, .comma)
		case ";": return take(1, .semicolon)
		case "[": return take(1, .leftBracket)
		case "]": return take(1, .rightBracket)
		case ":":
			return following == ":" ? take(2, .doubleColon) : take(1, .colon)
		case ".":
			return following == "." ? take(2, .dotDot) : take(1, .dot)
		case "#":
			for (word, symbol) in [("#AND#", Symbol.and), ("#OR#", .or), ("#NOT#", .not)] where isWord(word, at: position) {
				return take(word.count, symbol)
			}
			return nil
		default:
			return nil
		}
	}

	/// The longest name of the worksheet starting at `index` and not
	/// followed by a letter or digit.
	private func matchName(at index: Int) -> ([NameTarget], Int)? {
		let first = characters[index]
		guard !first.isWhitespace, !first.isNumber, !Self.reserved.contains(first) else {
			return nil
		}
		var length = min(names.longest, characters.count - index)
		while length > 0 {
			let end = index + length
			if !characters[end - 1].isWhitespace,
				end == characters.count || !(characters[end].isLetter || characters[end].isNumber || characters[end] == "_"),
				let target = names.targets(String(characters[index..<end]))
			{
				return (target, end)
			}
			length -= 1
		}
		return nil
	}

	private mutating func readWord() -> String {
		let start = position
		while position < characters.count, characters[position].isLetter || characters[position].isNumber || characters[position] == "_" {
			position += 1
		}
		return String(characters[start..<position])
	}

	/// Text that is not a name: an identifier when it looks like one,
	/// otherwise the whole run up to an operator, for the message.
	private mutating func lexUnknownRun() {
		let start = position
		let word = readWord()
		var afterWord = position
		while afterWord < characters.count, characters[afterWord] == " " {
			afterWord += 1
		}
		if !word.isEmpty, afterWord == characters.count || Self.reserved.contains(characters[afterWord]) || characters[afterWord] == "#" {
			emit(.word(word.uppercased(), at: false), from: start)
			return
		}
		position = start
		while position < characters.count, !Self.reserved.contains(characters[position]), !(characters[position] == "/" && peek(1) == "/") {
			position += 1
		}
		if position == start {
			position += 1
		}
		while position > start + 1, characters[position - 1].isWhitespace {
			position -= 1
		}
		emit(.unknownName(String(characters[start..<position])), from: start)
	}

	private mutating func lexNumber() {
		let start = position
		while position < characters.count, characters[position].isNumber {
			position += 1
		}
		if position < characters.count, characters[position] == ".", peek(1)?.isNumber == true {
			position += 1
			while position < characters.count, characters[position].isNumber {
				position += 1
			}
		}
		if position < characters.count, characters[position] == "e" || characters[position] == "E" {
			var index = position + 1
			if index < characters.count, characters[index] == "+" || characters[index] == "-" {
				index += 1
			}
			if index < characters.count, characters[index].isNumber {
				position = index
				while position < characters.count, characters[position].isNumber {
					position += 1
				}
			}
		}
		var value = Double(String(characters[start..<position])) ?? .nan
		if position < characters.count, characters[position] == "%" {
			position += 1
			value /= 100
		}
		emit(.number(value), from: start)
	}

	private mutating func lexDigitName() {
		let start = position
		while position < characters.count, characters[position].isNumber {
			position += 1
		}
		let digits = String(characters[start..<position])
		if let targets = names.targets(digits) {
			emit(.name(targets), from: start)
		} else {
			emit(.unknownName(digits), from: start)
		}
	}

	private mutating func lexString() throws(FormulaProblemError) {
		let start = position
		position += 1
		var text = ""
		while true {
			guard position < characters.count else {
				throw FormulaProblemError(.missingClosingQuote, range: start..<characters.count)
			}
			let character = characters[position]
			position += 1
			if character == "\"" {
				if peek(0) == "\"" {
					text.append("\"")
					position += 1
					continue
				}
				break
			}
			text.append(character)
		}
		emit(.string(text), from: start)
	}

	private mutating func lexQuotedName() throws(FormulaProblemError) {
		let start = position
		position += 1
		var name = ""
		while true {
			guard position < characters.count else {
				throw FormulaProblemError(.missingClosingApostrophe, range: start..<characters.count)
			}
			let character = characters[position]
			position += 1
			if character == "'" {
				if peek(0) == "'" {
					name.append("'")
					position += 1
					continue
				}
				break
			}
			name.append(character)
		}
		var after = position
		while after < characters.count, characters[after].isWhitespace {
			after += 1
		}
		if !isForeign, after + 1 < characters.count, characters[after] == ":", characters[after + 1] == ":" {
			emitWorksheet(name, from: start)
			return
		}
		if let targets = names.targets(name) {
			emit(.name(targets), from: start)
		} else {
			emit(.unknownName(name), from: start)
		}
	}
}

/// A problem thrown while reading a formula.
struct FormulaProblemError: Error {
	var problem: FormulaProblem

	init(_ kind: FormulaProblem.Kind, range: Range<Int>) {
		problem = FormulaProblem(kind, range: range)
	}
}

extension Names {
	/// A name as written in a formula: in apostrophes when it holds a
	/// character that would end a bare name, starts with a digit or space,
	/// or has surrounding spaces; apostrophes inside are doubled.
	public static func formulaSpelling(_ name: String) -> String {
		let needsQuotes = name.isEmpty
			|| name.first!.isNumber
			|| name.first == "-"
			|| name.first!.isWhitespace
			|| name.last!.isWhitespace
			|| name.contains(where: { FormulaLexer.reserved.contains($0) && $0 != "-" })
			|| name.contains("//")
		guard needsQuotes else {
			return name
		}
		return "'" + name.replacingOccurrences(of: "'", with: "''") + "'"
	}
}
