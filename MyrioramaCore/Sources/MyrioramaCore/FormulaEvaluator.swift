// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation

/// A value during calculation; unlike a stored cell it can be blank.
enum CalcValue: Equatable, Sendable {
	case number(Double)
	case text(String)
	case blank
	case error
	case na

	init(_ cell: CellValue?) {
		switch cell {
		case nil, .blank:
			self = .blank
		case .number(let value):
			self = .number(value)
		case .text(let text):
			self = .text(text)
		case .error:
			self = .error
		case .na:
			self = .na
		}
	}

	var cellValue: CellValue? {
		switch self {
		case .number(let value):
			value.isFinite ? .number(value) : .error
		case .text(let text):
			.text(text)
		case .blank:
			nil
		case .error:
			.error
		case .na:
			.na
		}
	}

	/// The number used in arithmetic: blank and text count as 0.
	var arithmetic: Double {
		if case .number(let value) = self {
			return value
		}
		return 0
	}

	var isTrue: Bool {
		arithmetic != 0
	}
}

/// A cell of a model: its worksheet's index and its key.
struct SheetCell: Hashable, Sendable {
	var sheet: Int
	var key: CellKey
}

/// Items of every worksheet of a model in structural order, with each
/// item's position, as the calculation reads them.
struct ModelLayout: Sendable {
	var ids: [WorksheetID]
	/// Worksheet, category, items.
	var items: [[[ItemID]]]
	var positions: [[[ItemID: Int]]]

	init(_ model: Model) {
		ids = model.worksheets.map(\.id)
		items = model.worksheets.map { $0.categories.map { $0.items.map(\.id) } }
		positions = items.map { categories in
			categories.map { items in
				Dictionary(items.enumerated().map { ($1, $0) }, uniquingKeysWith: { first, _ in first })
			}
		}
	}

	func sheet(_ id: WorksheetID) -> Int? {
		ids.firstIndex(of: id)
	}
}

/// Computes one cell of a formula. Cells are read through `read`, which
/// the calculation uses to order the work and record dependencies; `skips`
/// tells whether a cell is computed by a group function over one of the
/// given categories (slots), which group functions leave out.
struct FormulaEvaluator {
	let formula: ParsedFormula
	/// The worksheet of the formula.
	let sheet: Int
	let target: CellKey
	let layout: ModelLayout
	/// Position of the target's item among the items the left side covers,
	/// per category.
	let pairing: [[ItemID: Int]]
	/// The model, its names and the world outside it.
	let context: EvaluationContext

	var items: [[ItemID]] {
		layout.items[sheet]
	}

	func value(read: (SheetCell) -> CalcValue, skips: (SheetCell, Set<Int>) -> Bool = { _, _ in false }) -> CalcValue {
		withoutActuallyEscaping(read) { read in
			withoutActuallyEscaping(skips) { skips in
				Evaluation(evaluator: self, read: read, skips: skips).value(formula.expression)
			}
		}
	}

	/// Error wins over NA.
	static func special(_ values: [CalcValue]) -> CalcValue? {
		if values.contains(.error) {
			return .error
		}
		if values.contains(.na) {
			return .na
		}
		return nil
	}

	static func finite(_ value: Double) -> CalcValue {
		value.isFinite ? .number(value) : .error
	}

	static func binary(_ symbol: Symbol, _ left: CalcValue, _ right: CalcValue) -> CalcValue {
		if let special = special([left, right]) {
			return special
		}
		switch symbol {
		case .plus:
			return finite(left.arithmetic + right.arithmetic)
		case .minus:
			return finite(left.arithmetic - right.arithmetic)
		case .times:
			return finite(left.arithmetic * right.arithmetic)
		case .divide:
			return right.arithmetic == 0 ? .error : finite(left.arithmetic / right.arithmetic)
		case .power:
			return finite(pow(left.arithmetic, right.arithmetic))
		case .ampersand:
			return .text(concatenationText(left) + concatenationText(right))
		case .and:
			return .number(left.isTrue && right.isTrue ? 1 : 0)
		case .or:
			return .number(left.isTrue || right.isTrue ? 1 : 0)
		case .equal:
			return .number(compare(left, right) == .orderedSame ? 1 : 0)
		case .notEqual:
			return .number(compare(left, right) != .orderedSame ? 1 : 0)
		case .less:
			return .number(compare(left, right) == .orderedAscending ? 1 : 0)
		case .greater:
			return .number(compare(left, right) == .orderedDescending ? 1 : 0)
		case .lessEqual:
			return .number(compare(left, right) != .orderedDescending ? 1 : 0)
		case .greaterEqual:
			return .number(compare(left, right) != .orderedAscending ? 1 : 0)
		default:
			return .error
		}
	}

	/// Blank equals both 0 and empty text; texts compare without regard to
	/// case; a number sorts before text.
	static func compare(_ left: CalcValue, _ right: CalcValue) -> ComparisonResult {
		switch (left, right) {
		case (.blank, .blank):
			return .orderedSame
		case (.blank, .text(let text)):
			return compareTexts("", text)
		case (.text(let text), .blank):
			return compareTexts(text, "")
		case (.text(let a), .text(let b)):
			return compareTexts(a, b)
		case (.text, _):
			return .orderedDescending
		case (_, .text):
			return .orderedAscending
		default:
			let a = left.arithmetic
			let b = right.arithmetic
			return a < b ? .orderedAscending : a > b ? .orderedDescending : .orderedSame
		}
	}

	private static func compareTexts(_ a: String, _ b: String) -> ComparisonResult {
		a.compare(b, options: .caseInsensitive, range: nil, locale: .current)
	}

	/// Shortest decimal form up to 15 significant digits, with a point and
	/// no grouping; scientific notation for very large or small magnitudes.
	static func concatenationText(_ value: CalcValue) -> String {
		switch value {
		case .text(let text):
			return text
		case .number(let number):
			let magnitude = abs(number)
			let scientific = magnitude >= 1e15 || (magnitude != 0 && magnitude < 1e-7)
			let style = FloatingPointFormatStyle<Double>.number
				.locale(Locale(identifier: "en_US_POSIX"))
				.grouping(.never)
				.precision(.significantDigits(1...15))
			return scientific ? number.formatted(style.notation(.scientific)) : number.formatted(style)
		default:
			return ""
		}
	}

	// MARK: - References

	enum Location {
		case cell(SheetCell)
		/// A position before the first or after the last.
		case blank
		/// No item to pair with.
		case error
	}

	/// Position of `item` among `scope`, the leaves of a category or group
	/// (which stand together in the item order).
	func index(of item: ItemID, in scope: [ItemID], slot: Int) -> Int? {
		guard let first = scope.first, let start = layout.positions[sheet][slot][first], let at = layout.positions[sheet][slot][item] else {
			return nil
		}
		let index = at - start
		return scope.indices.contains(index) && scope[index] == item ? index : nil
	}

	/// The item a relative position stands for at the target cell.
	func relativeItem(_ relative: Reference.Relative) -> ItemID? {
		guard let at = index(of: target.items[relative.slot], in: relative.scope, slot: relative.slot) else {
			return nil
		}
		let to = at + relative.step
		return relative.scope.indices.contains(to) ? relative.scope[to] : nil
	}

	/// The item of a category narrowed to several items that pairs with
	/// the target's: the first one when the left side covers one item, else
	/// the one at the target's position among the left side's items.
	func paired(_ restriction: [ItemID], ownSlot: Int?) -> ItemID? {
		guard restriction.count > 1, let ownSlot, (formula.target.restrictions[ownSlot]?.count ?? items[ownSlot].count) > 1 else {
			return restriction[0]
		}
		guard let position = pairing[ownSlot][target.items[ownSlot]], position < restriction.count else {
			return nil
		}
		return restriction[position]
	}

	/// The one cell a reference stands for at the target cell: unnamed
	/// categories follow the target; a category narrowed to several items
	/// is paired by position with the items of the left side. In another
	/// worksheet a category follows the target through the category of the
	/// same name, by position.
	func locate(_ reference: Reference) -> Location {
		guard let id = reference.sheet, let source = layout.sheet(id) else {
			var key = target.items
			for slot in key.indices {
				if let relative = reference.relative, relative.slot == slot {
					guard let item = relativeItem(relative) else {
						return .blank
					}
					key[slot] = item
					continue
				}
				guard let restriction = reference.restrictions[slot] else {
					continue
				}
				if restriction.isEmpty {
					return .blank
				}
				guard let item = paired(restriction, ownSlot: slot) else {
					return .error
				}
				key[slot] = item
			}
			return .cell(SheetCell(sheet: sheet, key: CellKey(key)))
		}
		let sourceItems = layout.items[source]
		var key: [ItemID] = []
		key.reserveCapacity(sourceItems.count)
		for slot in sourceItems.indices {
			let own = reference.counterparts[slot]
			if let restriction = reference.restrictions[slot] {
				if restriction.isEmpty {
					return .blank
				}
				guard let item = paired(restriction, ownSlot: own) else {
					return .error
				}
				key.append(item)
			} else if let own {
				guard let position = layout.positions[sheet][own][target.items[own]], position < sourceItems[slot].count else {
					return .error
				}
				key.append(sourceItems[slot][position])
			} else {
				key.append(sourceItems[slot][0])
			}
		}
		return .cell(SheetCell(sheet: source, key: CellKey(key)))
	}

	/// All cells of a reference used as a list, in structural order with
	/// categories in worksheet order; the target cell itself is left out.
	func listCells(_ reference: Reference) -> [SheetCell] {
		rangeCells(reference).compactMap { $0 }
	}

	/// All cells of a reference, the target cell itself `nil` (it would
	/// depend on itself), so ranges of the same shape pair by position.
	func rangeCells(_ reference: Reference) -> [SheetCell?] {
		var keys: [[ItemID]] = [[]]
		var source = sheet
		if let id = reference.sheet, let other = layout.sheet(id) {
			source = other
			for slot in layout.items[other].indices {
				var choices: [ItemID]
				if let restriction = reference.restrictions[slot] {
					choices = restriction
				} else if let own = reference.counterparts[slot] {
					let position = layout.positions[sheet][own][target.items[own]] ?? Int.max
					choices = position < layout.items[other][slot].count ? [layout.items[other][slot][position]] : []
				} else {
					choices = [layout.items[other][slot][0]]
				}
				keys = keys.flatMap { prefix in choices.map { prefix + [$0] } }
			}
		} else {
			for slot in target.items.indices {
				var choices: [ItemID]
				if let relative = reference.relative, relative.slot == slot {
					choices = relativeItem(relative).map { [$0] } ?? []
				} else {
					choices = reference.restrictions[slot] ?? [target.items[slot]]
				}
				keys = keys.flatMap { prefix in choices.map { prefix + [$0] } }
			}
		}
		return keys.map { key in
			let cell = SheetCell(sheet: source, key: CellKey(key))
			return cell.sheet == sheet && cell.key == target ? nil : cell
		}
	}

	/// Categories (slots) a group function aggregates over: those its
	/// references name by a group, a range or the category's name, or
	/// narrow to more than one item.
	static func aggregatedSlots(_ arguments: [FormulaExpression]) -> Set<Int> {
		var slots: Set<Int> = []
		for case .reference(let reference) in arguments {
			slots.formUnion(reference.wide)
			for (slot, restriction) in reference.restrictions.enumerated() where (restriction?.count ?? 0) > 1 {
				slots.insert(slot)
			}
		}
		return slots
	}

	/// Categories aggregated by the group functions anywhere in an expression.
	static func groupFunctionSlots(_ expression: FormulaExpression) -> Set<Int> {
		switch expression {
		case .number, .text, .error, .na, .reference:
			return []
		case .negate(let inner), .not(let inner):
			return groupFunctionSlots(inner)
		case .binary(_, let left, let right):
			return groupFunctionSlots(left).union(groupFunctionSlots(right))
		case .call(let function, let arguments):
			var slots = function.isGroupFunction ? aggregatedSlots(arguments) : []
			for argument in arguments {
				slots.formUnion(groupFunctionSlots(argument))
			}
			return slots
		}
	}

	/// Halves away from zero. The decimal form is rounded, so 2.675 (stored
	/// as 2.67499999…) rounds as written.
	static func round(_ x: Double, places: Int) -> Double {
		var decimal = Decimal(string: String(x)) ?? Decimal(x)
		var rounded = Decimal()
		NSDecimalRound(&rounded, &decimal, places, .plain)
		// The decimal's own conversion to Double can be off by a unit in the
		// last place; reading its text gives the nearest Double.
		return Double(rounded.description) ?? NSDecimalNumber(decimal: rounded).doubleValue
	}
}
