// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation

/// A set of cells named in a formula, resolved to items.
struct Reference: Equatable, Sendable {
	/// A cell position relative to the computed cell, `Category[PREV]`.
	struct Relative: Equatable, Sendable {
		var slot: Int
		/// Leaves of the category or group the position counts in.
		var scope: [ItemID]
		var step: Int
	}

	/// The worksheet of the cells, `nil` for the formula's own.
	var sheet: WorksheetID? = nil
	/// For each category of the worksheet in creation order, the items the
	/// reference is restricted to in structural order; `nil` when the
	/// category is not named. An empty list (a position beyond the last)
	/// names no cells.
	var restrictions: [[ItemID]?]
	/// Every named category is narrowed to one item by an item name, so a
	/// blank cell counts when the reference is a function argument.
	var isSingle: Bool
	/// Categories named by a group, a range or the category's name, which
	/// group functions aggregate over even when they hold one item.
	var wide: Set<Int> = []
	var relative: Relative? = nil
	/// For a region of another worksheet: for each of its categories, the
	/// category of the formula's worksheet with the same name.
	var counterparts: [Int?] = []
}

indirect enum FormulaExpression: Equatable, Sendable {
	case number(Double)
	case text(String)
	case error
	case na
	case reference(Reference)
	case negate(FormulaExpression)
	case not(FormulaExpression)
	case binary(Symbol, FormulaExpression, FormulaExpression)
	case call(BuiltinFunction, [FormulaExpression])
}

/// A formula ready to be computed.
struct ParsedFormula: Equatable, Sendable {
	var target: Reference
	/// The region of an `In` clause the computed cells must also lie in.
	var restriction: Reference?
	var expression: FormulaExpression
	/// The two sides cover a different number of items in some category,
	/// or a category of another worksheet has no counterpart.
	var isMismatched: Bool

	/// Items of each category the formula computes: those of the left side
	/// that the `In` region also names.
	func targetItems(_ items: [[ItemID]]) -> [[ItemID]] {
		items.indices.map { slot in
			let left = target.restrictions[slot] ?? items[slot]
			guard let inside = restriction?.restrictions[slot] else {
				return left
			}
			let allowed = Set(inside)
			return left.filter { allowed.contains($0) }
		}
	}
}

/// Functions the calculation knows.
enum BuiltinFunction: String, CaseIterable, Sendable {
	// Mathematical
	case abs = "ABS", acos = "ACOS", acosh = "ACOSH", acoth = "ACOTH", acsch = "ACSCH", asech = "ASECH", asin = "ASIN"
	case asinh = "ASINH", atan = "ATAN", atan2 = "ATAN2", atanh = "ATANH", beta = "BETA", cos = "COS", cosh = "COSH"
	case coth = "COTH", csch = "CSCH", decimal = "DECIMAL", erf = "ERF", exp = "EXP", fact = "FACT", gamma = "GAMMA"
	case hex = "HEX", int = "INT", ln = "LN", log = "LOG", mod = "MOD", pi = "PI", rand = "RAND", round = "ROUND"
	case rounddown = "ROUNDDOWN", roundup = "ROUNDUP", sech = "SECH", sin = "SIN", sinh = "SINH", sqrt = "SQRT"
	case tan = "TAN", tanh = "TANH"
	// Statistical
	case avg = "AVG", binomial = "BINOMIAL", chidist = "CHIDIST", combin = "COMBIN", count = "COUNT", fdist = "FDIST"
	case max = "MAX", median = "MEDIAN", min = "MIN", normal = "NORMAL", permut = "PERMUT", pureavg = "PUREAVG"
	case purecount = "PURECOUNT", puremax = "PUREMAX", puremin = "PUREMIN", purestd = "PURESTD", purestds = "PURESTDS"
	case purevar = "PUREVAR", purevars = "PUREVARS", rank = "RANK", skewness = "SKEWNESS", std = "STD", stds = "STDS"
	case sum = "SUM", sumproduct = "SUMPRODUCT", sumsq = "SUMSQ", tdist = "TDIST", `var` = "VAR", vars = "VARS"
	// Group
	case groupsum = "GROUPSUM", groupavg = "GROUPAVG", groupcount = "GROUPCOUNT", groupmax = "GROUPMAX", groupmin = "GROUPMIN"
	case groupstd = "GROUPSTD", groupstds = "GROUPSTDS", groupvar = "GROUPVAR", groupvars = "GROUPVARS"
	// Select
	case select = "SELECT", selectavg = "SELECTAVG", selectcount = "SELECTCOUNT", selectmax = "SELECTMAX"
	case selectmin = "SELECTMIN", selectsum = "SELECTSUM", selectstd = "SELECTSTD", selectstds = "SELECTSTDS"
	case selectvar = "SELECTVAR", selectvars = "SELECTVARS"
	// Logical
	case `if` = "IF", `true` = "TRUE", `false` = "FALSE", isempty = "ISEMPTY", iserr = "ISERR", isna = "ISNA"
	case isnumber = "ISNUMBER", isstring = "ISSTRING"
	// String
	case char = "CHAR", code = "CODE", exact = "EXACT", find = "FIND", left = "LEFT", length = "LENGTH", lower = "LOWER"
	case mid = "MID", n = "N", proper = "PROPER", `repeat` = "REPEAT", replace = "REPLACE", right = "RIGHT", s = "S"
	case string = "STRING", trim = "TRIM", upper = "UPPER", value = "VALUE"
	// Calendar
	case date = "DATE", datevalue = "DATEVALUE", day = "DAY", d360 = "D360", datedif = "DATEDIF", dateinfo = "DATEINFO"
	case hour = "HOUR", minute = "MINUTE", month = "MONTH", now = "NOW", second = "SECOND", time = "TIME"
	case timevalue = "TIMEVALUE", today = "TODAY", weekday = "WEEKDAY", workday = "WORKDAY", year = "YEAR"
	// Financial
	case accrued = "ACCRUED", cterm = "CTERM", db = "DB", ddb = "DDB", fv = "FV", fval = "FVAL", ipaymt = "IPAYMT"
	case irate = "IRATE", irr = "IRR", mirr = "MIRR", nper = "NPER", npv = "NPV", paymt = "PAYMT", pmt = "PMT"
	case ppaymt = "PPAYMT", price = "PRICE", pv = "PV", pval = "PVAL", rate = "RATE", sln = "SLN", syd = "SYD"
	case term = "TERM", vdb = "VDB", yield = "YIELD"
	// Special
	case cellname = "CELLNAME", choose = "CHOOSE", err = "ERR", getcell = "GETCELL", info = "INFO"
	case itemcount = "ITEMCOUNT", itemname = "ITEMNAME", lookup = "LOOKUP", na = "NA"

	/// Allowed argument counts; `nil` upper bound for lists.
	var arity: (minimum: Int, maximum: Int?) {
		info.arity
	}

	/// The kind of the argument at `index`.
	func kind(at index: Int) -> FunctionParameter.Kind {
		info.kind(at: index)
	}

	/// Group functions leave out cells computed by other group functions
	/// over the same category, so totals of subgroups are not counted twice.
	var isGroupFunction: Bool {
		category == .group
	}

	/// Values written without parentheses.
	static let constants: Set<String> = Set(allCases.filter { $0.parameters == nil }.map(\.rawValue))
}


/// The worksheet a formula belongs to, within its model, with the names of
/// every worksheet for references through `::`.
struct FormulaContext {
	let model: Model
	let sheet: Int
	let names: ModelNames

	init(model: Model, sheet: Int, names: ModelNames) {
		self.model = model
		self.sheet = sheet
		self.names = names
	}

	/// A worksheet on its own; references to other worksheets name none.
	init(_ worksheet: Worksheet) {
		model = Model(worksheets: [worksheet])
		sheet = 0
		names = ModelNames(model)
	}
}

/// Reads one formula line of a worksheet.
struct FormulaParser {
	/// Where a part of the formula stands; position words are allowed
	/// differently in each.
	private enum Side {
		case restriction
		case left
		case right
	}

	/// `[n]` or `[KEYWORD ± n]` after a name.
	private enum Position {
		case number(Int)
		case keyword(String, offset: Int)
	}

	/// One named part of a span.
	private enum Part {
		case item(ItemID)
		case group(GroupID)
		case category
	}

	private struct NamedPart {
		var part: Part
		var position: Position?
		/// The brackets of the position.
		var positionRange: Range<Int>
	}

	private let tokens: [Token]
	private let characters: [Character]
	private let context: FormulaContext
	private let worksheet: Worksheet
	private var index = 0
	/// Directions of position keywords per category.
	private var directions: [CategoryID: (back: Bool, forward: Bool)] = [:]
	/// A position after an item name, reported when nothing else is wrong
	/// with the formula, so a formula reaching both ways gets that message.
	private var positionAfterItem: FormulaProblemError?
	/// The category, and group, every position word of the formula follows.
	private var positionScope: (category: CategoryID, group: GroupID?)?
	private var side = Side.left

	private init(tokens: [Token], text: String, context: FormulaContext) {
		self.tokens = tokens
		characters = Array(text)
		self.context = context
		worksheet = context.model.worksheets[context.sheet]
	}

	/// The formula on the line; `nil` for an empty or comment-only line.
	static func parse(_ text: String, context: FormulaContext) -> Result<ParsedFormula, FormulaProblem>? {
		let tokens: [Token]
		do {
			tokens = try FormulaLexer.tokens(of: text, names: context.names.tables[context.sheet], model: context.names)
		} catch {
			return .failure(error.problem)
		}
		if tokens.count == 1 {
			return nil
		}
		var parser = FormulaParser(tokens: tokens, text: text, context: context)
		do {
			return .success(try parser.formula())
		} catch {
			return .failure(error.problem)
		}
	}

	/// The cells a text names (`GETCELL`), as a reference written in a
	/// formula of the context's worksheet naming cells of worksheet
	/// `other`; `nil` when the text names no cells.
	static func cellReference(_ text: String, of other: Int, context: FormulaContext) -> Reference? {
		guard let tokens = try? FormulaLexer.tokens(of: text, names: context.names.tables[other], model: context.names), tokens.count > 1 else {
			return nil
		}
		var parser = FormulaParser(tokens: tokens, text: text, context: FormulaContext(model: context.model, sheet: other, names: context.names))
		parser.side = .right
		guard let found = try? parser.region(), parser.current.kind == .end, found.relative == nil else {
			return nil
		}
		var reference = found
		if other != context.sheet {
			let own = context.model.worksheets[context.sheet]
			reference.sheet = context.model.worksheets[other].id
			reference.counterparts = context.model.worksheets[other].categories.map { category in
				own.categories.firstIndex { Names.same($0.name, category.name) }
			}
		}
		return reference
	}

	/// The formula on a line of a worksheet taken on its own.
	static func parse(_ text: String, in worksheet: Worksheet, names _: NameTable) -> Result<ParsedFormula, FormulaProblem>? {
		parse(text, context: FormulaContext(worksheet))
	}

	// MARK: - Tokens

	private var current: Token {
		tokens[index]
	}

	private func lookahead(_ offset: Int) -> Token {
		tokens[min(index + offset, tokens.count - 1)]
	}

	private mutating func advance() {
		if index < tokens.count - 1 {
			index += 1
		}
	}

	private func isSymbol(_ symbol: Symbol, _ token: Token? = nil) -> Bool {
		(token ?? current).kind == .symbol(symbol)
	}

	private func text(of token: Token) -> String {
		String(characters[token.range])
	}

	/// The error for a token that cannot stand where it is.
	private func unexpected(_ token: Token) -> FormulaProblemError {
		if token.kind == .end || isSymbol(.rightParenthesis, token) && index > 0 && isOperator(tokens[index - 1]) {
			let previous = index > 0 ? tokens[index - 1] : token
			return FormulaProblemError(.missingAfter(text(of: previous)), range: previous.range)
		}
		if index > 0, isOperator(tokens[index - 1]), case .symbol = token.kind {
			let previous = tokens[index - 1]
			return FormulaProblemError(.missingAfter(text(of: previous)), range: previous.range)
		}
		return FormulaProblemError(.cannotUseHere(text(of: token)), range: token.range)
	}

	private func isOperator(_ token: Token) -> Bool {
		guard case .symbol(let symbol) = token.kind else {
			return false
		}
		return symbol != .rightParenthesis && symbol != .rightBracket
	}

	// MARK: - Formula

	private mutating func formula() throws(FormulaProblemError) -> ParsedFormula {
		guard tokens.contains(where: { $0.kind == .symbol(.equal) }) else {
			throw FormulaProblemError(.needsEquals, range: tokens[0].range.lowerBound..<tokens[tokens.count - 2].range.upperBound)
		}
		var restriction: Reference?
		if current.kind == .word("IN", at: false) {
			side = .restriction
			advance()
			if isWorksheetName(current) {
				throw FormulaProblemError(.cannotUseHere(text(of: lookahead(1))), range: lookahead(1).range)
			}
			restriction = try region()
			guard isSymbol(.comma) || isSymbol(.semicolon) else {
				throw unexpected(current)
			}
			advance()
		}
		side = .left
		// A function name on the left would otherwise read as an unknown name.
		guard startsRegion(current), !startsFunctionCall, !isWorksheetName(current) else {
			throw FormulaProblemError(.leftSideNotReference, range: current.range)
		}
		let target = try region()
		guard isSymbol(.equal) else {
			throw FormulaProblemError(.leftSideNotReference, range: current.range)
		}
		advance()
		side = .right
		let expression = try concatenation()
		if current.kind != .end {
			if isSymbol(.rightParenthesis) {
				throw FormulaProblemError(.extraClosingParenthesis, range: current.range)
			}
			throw unexpected(current)
		}
		if let positionAfterItem {
			throw positionAfterItem
		}
		let computesNothing = target.restrictions.contains { $0?.isEmpty == true }
		return ParsedFormula(target: target, restriction: restriction, expression: expression, isMismatched: computesNothing || isMismatched(expression, target: target))
	}

	private var startsFunctionCall: Bool {
		if case .word = current.kind, lookahead(1).kind == .symbol(.leftParenthesis) {
			return true
		}
		return false
	}

	private func isWorksheetName(_ token: Token) -> Bool {
		switch token.kind {
		case .worksheet, .unknownWorksheet:
			true
		default:
			false
		}
	}

	/// Something missing at the end is shown on the last token.
	private var lastToken: Range<Int> {
		tokens[max(index - 1, 0)].range
	}

	private func startsRegion(_ token: Token) -> Bool {
		switch token.kind {
		case .name, .unknownName, .worksheet, .unknownWorksheet:
			true
		case .symbol(.colon):
			true
		case .word:
			true
		default:
			false
		}
	}

	// MARK: - Expressions

	private mutating func binary(_ symbols: [Symbol], operand: (inout FormulaParser) throws(FormulaProblemError) -> FormulaExpression) throws(FormulaProblemError) -> FormulaExpression {
		var result = try operand(&self)
		while case .symbol(let symbol) = current.kind, symbols.contains(symbol) {
			advance()
			result = .binary(symbol, result, try operand(&self))
		}
		return result
	}

	private mutating func concatenation() throws(FormulaProblemError) -> FormulaExpression {
		try binary([.ampersand]) { parser throws(FormulaProblemError) in try parser.logic() }
	}

	private mutating func logic() throws(FormulaProblemError) -> FormulaExpression {
		try binary([.and, .or]) { parser throws(FormulaProblemError) in try parser.negation() }
	}

	private mutating func negation() throws(FormulaProblemError) -> FormulaExpression {
		if isSymbol(.not) {
			advance()
			return .not(try negation())
		}
		return try relationOrEqual()
	}

	private mutating func relationOrEqual() throws(FormulaProblemError) -> FormulaExpression {
		try binary([.lessEqual, .greaterEqual]) { parser throws(FormulaProblemError) in try parser.relation() }
	}

	private mutating func relation() throws(FormulaProblemError) -> FormulaExpression {
		try binary([.less, .greater, .equal, .notEqual]) { parser throws(FormulaProblemError) in try parser.additive() }
	}

	private mutating func additive() throws(FormulaProblemError) -> FormulaExpression {
		try binary([.plus, .minus]) { parser throws(FormulaProblemError) in try parser.term() }
	}

	private mutating func term() throws(FormulaProblemError) -> FormulaExpression {
		try binary([.times, .divide]) { parser throws(FormulaProblemError) in try parser.signed() }
	}

	private mutating func signed() throws(FormulaProblemError) -> FormulaExpression {
		if isSymbol(.minus) {
			advance()
			return .negate(try signed())
		}
		if isSymbol(.plus) {
			advance()
			return try signed()
		}
		return try power()
	}

	private mutating func power() throws(FormulaProblemError) -> FormulaExpression {
		var result = try primary()
		while isSymbol(.power) {
			advance()
			var exponent: FormulaExpression
			if isSymbol(.minus) {
				advance()
				exponent = .negate(try primary())
			} else {
				if isSymbol(.plus) {
					advance()
				}
				exponent = try primary()
			}
			result = .binary(.power, result, exponent)
		}
		return result
	}

	private mutating func primary() throws(FormulaProblemError) -> FormulaExpression {
		let token = current
		switch token.kind {
		case .number(let value):
			advance()
			return .number(value)
		case .string(let text):
			advance()
			return .text(text)
		case .symbol(.leftParenthesis):
			advance()
			let inner = try concatenation()
			guard isSymbol(.rightParenthesis) else {
				if current.kind == .end {
					throw FormulaProblemError(.missingClosingParenthesis, range: lastToken)
				}
				throw unexpected(current)
			}
			advance()
			return inner
		case .word(let word, let at):
			if isSymbol(.leftParenthesis, lookahead(1)) {
				return try call(word, token: token)
			}
			if BuiltinFunction.constants.contains(word) {
				advance()
				return constant(word)
			}
			if at {
				throw FormulaProblemError(.unknownFunction(word), range: token.range)
			}
			throw unknownName(text(of: token), range: token.range)
		case .unknownName(let name):
			if isSymbol(.leftParenthesis, lookahead(1)) {
				throw FormulaProblemError(.unknownFunction(name), range: token.range)
			}
			return try .reference(region())
		case .name:
			// A name written like a function call is the function.
			let spelled = text(of: token).uppercased()
			if isSymbol(.leftParenthesis, lookahead(1)), BuiltinFunction(rawValue: spelled) != nil {
				return try call(spelled, token: token)
			}
			return try .reference(region())
		case .symbol(.colon), .worksheet, .unknownWorksheet:
			return try .reference(region())
		default:
			throw unexpected(token)
		}
	}

	private func constant(_ word: String) -> FormulaExpression {
		switch word {
		case "TRUE":
			.number(1)
		case "FALSE":
			.number(0)
		case "NA":
			.na
		case "ERR":
			.error
		default:
			// PI, RAND, NOW, TODAY; constants() lists only these.
			.call(BuiltinFunction(rawValue: word)!, [])
		}
	}

	private mutating func call(_ name: String, token start: Token) throws(FormulaProblemError) -> FormulaExpression {
		advance()
		advance()
		var arguments: [FormulaExpression] = []
		if !isSymbol(.rightParenthesis) {
			while true {
				if current.kind == .end {
					throw FormulaProblemError(.missingClosingParenthesis, range: lastToken)
				}
				arguments.append(try concatenation())
				if isSymbol(.comma) || isSymbol(.semicolon) {
					advance()
					continue
				}
				break
			}
		}
		guard isSymbol(.rightParenthesis) else {
			if current.kind == .end {
				throw FormulaProblemError(.missingClosingParenthesis, range: lastToken)
			}
			throw unexpected(current)
		}
		let range = start.range.lowerBound..<current.range.upperBound
		advance()
		guard let function = BuiltinFunction(rawValue: name) else {
			throw FormulaProblemError(.unknownFunction(text(of: start)), range: start.range)
		}
		let arity = function.arity
		if arguments.count < arity.minimum || arity.maximum.map({ arguments.count > $0 }) == true {
			switch arity.maximum {
			case nil:
				throw FormulaProblemError(.tooFewArguments(function: function.rawValue, minimum: arity.minimum), range: range)
			case 0:
				throw FormulaProblemError(.takesNoArguments(function: function.rawValue), range: range)
			case arity.minimum:
				throw FormulaProblemError(.wrongArgumentCount(function: function.rawValue, count: arity.minimum), range: range)
			case let maximum?:
				throw FormulaProblemError(.argumentCountRange(function: function.rawValue, minimum: arity.minimum, maximum: maximum), range: range)
			}
		}
		for (position, argument) in arguments.enumerated() where function.kind(at: position) == .range {
			guard case .reference = argument else {
				throw FormulaProblemError(.needsReference(function: function.rawValue, position: position + 1), range: range)
			}
		}
		switch function {
		case .true:
			return .number(1)
		case .false:
			return .number(0)
		case .err:
			return .error
		case .na:
			return .na
		default:
			return .call(function, arguments)
		}
	}

	private func unknownName(_ name: String, range: Range<Int>) -> FormulaProblemError {
		FormulaProblemError(.unknownName(name, suggestion: suggestion(for: name)), range: range)
	}

	/// A name of the worksheet that differs from `name` by at most one edit.
	private func suggestion(for name: String) -> String? {
		let wanted = Array(name.lowercased())
		return context.names.tables[context.sheet].allNames.sorted().first { candidate in
			FormulaParser.withinOneEdit(wanted, Array(candidate.lowercased()))
		}
	}

	static func withinOneEdit(_ a: [Character], _ b: [Character]) -> Bool {
		if abs(a.count - b.count) > 1 || a == b {
			return false
		}
		var i = 0
		var j = 0
		var edits = 0
		while i < a.count, j < b.count {
			if a[i] == b[j] {
				i += 1
				j += 1
				continue
			}
			edits += 1
			if edits > 1 {
				return false
			}
			if a.count > b.count {
				i += 1
			} else if b.count > a.count {
				j += 1
			} else {
				i += 1
				j += 1
			}
		}
		return edits + (a.count - i) + (b.count - j) <= 1
	}

	// MARK: - References

	private mutating func region() throws(FormulaProblemError) -> Reference {
		var sheet = worksheet
		var sheetID: WorksheetID?
		if isWorksheetName(current) {
			let name = current
			advance()
			advance()
			if case .word = current.kind, isSymbol(.leftParenthesis, lookahead(1)) {
				throw FormulaProblemError(.functionAfterWorksheet, range: current.range)
			}
			if case .name = current.kind, isSymbol(.leftParenthesis, lookahead(1)) {
				throw FormulaProblemError(.functionAfterWorksheet, range: current.range)
			}
			switch name.kind {
			case .worksheet(let id):
				if id != worksheet.id, let other = context.model.worksheet(id) {
					sheet = other
					sheetID = id
				}
			case .unknownWorksheet(let spelled):
				throw unknownName(spelled, range: name.range)
			default:
				break
			}
		}
		let first = try span(in: sheet, isForeign: sheetID != nil)
		var reference: Reference
		if isSymbol(.dotDot) {
			advance()
			let second = try span(in: sheet, isForeign: sheetID != nil)
			reference = try range(first, second, in: sheet)
		} else {
			reference = Reference(restrictions: [], isSingle: true)
			for (slot, category) in sheet.categories.enumerated() {
				guard let named = first[category.id] else {
					reference.restrictions.append(nil)
					continue
				}
				let resolved = try restriction(named, in: category, slot: slot, isForeign: sheetID != nil)
				reference.restrictions.append(resolved.items)
				if let relative = resolved.relative {
					reference.relative = relative
				}
				if resolved.isWide {
					reference.wide.insert(slot)
					reference.isSingle = false
				}
			}
		}
		if let sheetID {
			reference.sheet = sheetID
			reference.counterparts = sheet.categories.map { category in
				worksheet.categories.firstIndex { Names.same($0.name, category.name) }
			}
		}
		return reference
	}

	/// The items one named part restricts its category to, or the position
	/// relative to the computed cell it stands for.
	private mutating func restriction(_ named: NamedPart, in category: ItemCategory, slot: Int, isForeign: Bool) throws(FormulaProblemError) -> (items: [ItemID]?, relative: Reference.Relative?, isWide: Bool) {
		let leaves: [ItemID]
		var group: GroupID?
		switch named.part {
		case .item(let item):
			leaves = [item]
		case .group(let id):
			leaves = category.leaves(of: id)
			group = id
		case .category:
			leaves = category.items.map(\.id)
		}
		guard let position = named.position else {
			if case .item = named.part {
				return (leaves, nil, false)
			}
			return (leaves, nil, true)
		}
		switch position {
		case .number(let number):
			return (number >= 1 && number <= leaves.count ? [leaves[number - 1]] : [], nil, false)
		case .keyword(let word, let offset):
			if side == .restriction {
				throw FormulaProblemError(.positionAfterIn, range: named.positionRange)
			}
			if isForeign {
				throw FormulaProblemError(.positionWithOtherWorksheet, range: named.positionRange)
			}
			if let scope = positionScope, scope.category != category.id || scope.group != group {
				throw FormulaProblemError(.positionCategories, range: named.positionRange)
			}
			positionScope = (category.id, group)
			if side == .left {
				guard word == "THIS", offset == 0 else {
					throw FormulaProblemError(.positionOnLeft, range: named.positionRange)
				}
				return (leaves, nil, true)
			}
			switch word {
			case "FIRST", "LAST":
				let at = (word == "FIRST" ? 0 : leaves.count - 1) + offset
				return (leaves.indices.contains(at) ? [leaves[at]] : [], nil, false)
			default:
				let step = try track(word, offset: offset, in: category.id, range: named.positionRange)
				return (nil, Reference.Relative(slot: slot, scope: leaves, step: step), false)
			}
		}
	}

	/// Notes the direction of a position word; a formula may not reach both
	/// back and forward in one category. Returns the step from the
	/// computed cell.
	@discardableResult
	private mutating func track(_ word: String, offset: Int, in category: CategoryID, range: Range<Int>) throws(FormulaProblemError) -> Int {
		let step = (word == "PREV" ? -1 : word == "NEXT" ? 1 : 0) + offset
		guard word != "FIRST", word != "LAST" else {
			return step
		}
		var direction = directions[category] ?? (false, false)
		if step < 0 {
			direction.back = true
		} else if step > 0 {
			direction.forward = true
		}
		directions[category] = direction
		if direction.back, direction.forward {
			throw FormulaProblemError(.previousAndNext, range: range)
		}
		return step
	}

	/// `a .. b`: in each category named at either end, the leaves between
	/// the ends; a group end stands for its first or last leaf.
	private func range(_ first: [CategoryID: NamedPart], _ second: [CategoryID: NamedPart], in sheet: Worksheet) throws(FormulaProblemError) -> Reference {
		var restrictions: [[ItemID]?] = []
		var wide: Set<Int> = []
		for (slot, category) in sheet.categories.enumerated() {
			let ends = [first[category.id], second[category.id]].compactMap { $0 }
			if ends.isEmpty {
				restrictions.append(nil)
				continue
			}
			var positions: [Int] = []
			var outside = false
			for end in ends {
				let leaves: [ItemID]
				switch end.part {
				case .item(let item):
					leaves = [item]
				case .group(let group):
					leaves = category.leaves(of: group)
				case .category:
					leaves = category.items.map(\.id)
				}
				switch end.position {
				case nil:
					if let bounds = leaves.first.flatMap(category.index(of:)), let last = leaves.last.flatMap(category.index(of:)) {
						positions += [bounds, last]
					}
				case .number(let number):
					if number >= 1, number <= leaves.count, let at = category.index(of: leaves[number - 1]) {
						positions.append(at)
					} else {
						outside = true
					}
				case .keyword(let word, _):
					throw FormulaProblemError(.cannotUseHere(word), range: end.positionRange)
				}
			}
			if outside || positions.isEmpty {
				restrictions.append([])
				continue
			}
			restrictions.append(category.items[positions.min()!...positions.max()!].map(\.id))
			wide.insert(slot)
		}
		return Reference(restrictions: restrictions, isSingle: false, wide: wide)
	}

	private mutating func span(in sheet: Worksheet, isForeign: Bool) throws(FormulaProblemError) -> [CategoryID: NamedPart] {
		var parts: [CategoryID: NamedPart] = [:]
		var spellings: [CategoryID: String] = [:]
		while true {
			let token = current
			let (category, part) = try path(in: sheet)
			if let earlier = spellings[category] {
				let categoryName = sheet.category(category)?.name ?? ""
				throw FormulaProblemError(.sameCategory(earlier, text(of: token), category: categoryName), range: token.range)
			}
			parts[category] = part
			spellings[category] = text(of: token)
			guard isSymbol(.colon) else {
				return parts
			}
			advance()
		}
	}

	private mutating func path(in sheet: Worksheet) throws(FormulaProblemError) -> (CategoryID, NamedPart) {
		if isSymbol(.colon), case .name = lookahead(1).kind {
			advance()
		}
		let token = current
		var segments: [[NameTarget]] = []
		switch token.kind {
		case .name(let named):
			segments.append(named)
		case .unknownName(let name):
			throw unknownName(name, range: token.range)
		case .word:
			throw unknownName(text(of: token), range: token.range)
		default:
			throw unexpected(token)
		}
		advance()
		var end = token.range.upperBound
		// Group prefixes: `Group.Item`, `Outer.Inner.Item`.
		while isSymbol(.dot) {
			advance()
			switch current.kind {
			case .name(let named):
				segments.append(named)
				end = current.range.upperBound
				advance()
			case .unknownName, .word:
				let range = token.range.lowerBound..<current.range.upperBound
				throw unknownName(String(characters[range]), range: range)
			default:
				throw unexpected(current)
			}
		}
		let range = token.range.lowerBound..<end
		let target: NameTarget
		switch sheet.resolve(segments) {
		case .target(let found, _):
			target = found
		case .ambiguous(let candidates):
			let example = candidates.first.flatMap { candidate in candidate.member.map { sheet.formulaPath($0, in: candidate.category) } } ?? ""
			throw FormulaProblemError(.ambiguousName(String(characters[range]), example: example), range: range)
		case .unknown:
			throw unknownName(String(characters[range]), range: range)
		}
		let part: Part
		switch target {
		case .item(_, let item):
			part = .item(item)
		case .group(_, let group):
			part = .group(group)
		case .category:
			part = .category
		}
		var named = NamedPart(part: part, position: nil, positionRange: 0..<0)
		if isSymbol(.leftBracket) {
			if case .item = part {
				let bracket = current.range
				if case .keyword(let word, let offset) = try position() {
					try track(word, offset: offset, in: target.category, range: bracket)
				}
				if positionAfterItem == nil {
					positionAfterItem = FormulaProblemError(.cannotUseHere("["), range: bracket)
				}
				return (target.category, NamedPart(part: part, position: nil, positionRange: 0..<0))
			}
			let open = current.range.lowerBound
			named.position = try position()
			named.positionRange = open..<tokens[index - 1].range.upperBound
		}
		return (target.category, named)
	}

	/// `[n]` or `[KEYWORD ± n]`.
	private mutating func position() throws(FormulaProblemError) -> Position {
		advance()
		let result: Position
		switch current.kind {
		case .number(let value):
			result = .number(Int(value))
			advance()
		case .word(let word, at: false) where FormulaLexer.positionWords.contains(word):
			var offset = 0
			advance()
			if isSymbol(.plus) || isSymbol(.minus) {
				let sign = isSymbol(.plus) ? 1 : -1
				advance()
				guard case .number(let value) = current.kind else {
					throw unexpected(current)
				}
				offset = sign * Int(value)
				advance()
			}
			result = .keyword(word, offset: offset)
		default:
			if current.kind == .end {
				throw FormulaProblemError(.missingClosingBracket, range: lastToken)
			}
			throw unexpected(current)
		}
		guard isSymbol(.rightBracket) else {
			if current.kind == .end {
				throw FormulaProblemError(.missingClosingBracket, range: lastToken)
			}
			throw unexpected(current)
		}
		advance()
		return result
	}

	// MARK: - Mismatch

	/// Compares, category by category, the number of items on the left with
	/// that of every reference used as a single value on the right.
	private func isMismatched(_ expression: FormulaExpression, target: Reference) -> Bool {
		switch expression {
		case .number, .text, .error, .na:
			return false
		case .reference(let reference):
			return isMismatched(reference, target: target)
		case .negate(let inner), .not(let inner):
			return isMismatched(inner, target: target)
		case .binary(_, let left, let right):
			return isMismatched(left, target: target) || isMismatched(right, target: target)
		case .call(let function, let arguments):
			return arguments.enumerated().contains { position, argument in
				if function.kind(at: position) != .value, case .reference = argument {
					return false
				}
				return isMismatched(argument, target: target)
			}
		}
	}

	private func isMismatched(_ reference: Reference, target: Reference) -> Bool {
		guard let sheetID = reference.sheet, let source = context.model.worksheet(sheetID) else {
			for (slot, category) in worksheet.categories.enumerated() {
				let left = target.restrictions[slot]?.count ?? category.items.count
				let right = reference.restrictions[slot]?.count ?? (reference.relative?.slot == slot ? 1 : category.items.count)
				if right > 1, right != left {
					return true
				}
			}
			return false
		}
		// Categories of another worksheet pair with the categories of the
		// same name; one without a counterpart gives its first item.
		for (slot, category) in source.categories.enumerated() {
			let restriction = reference.restrictions[slot]
			guard let own = reference.counterparts[slot] else {
				if restriction.map({ $0.count > 1 }) ?? true {
					return true
				}
				continue
			}
			let ownCount = worksheet.categories[own].items.count
			let left = target.restrictions[own]?.count ?? ownCount
			if let restriction {
				if restriction.count > 1, restriction.count != left {
					return true
				}
			} else if category.items.count != ownCount {
				return true
			}
		}
		return false
	}
}
