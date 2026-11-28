// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation

/// The model a calculation runs over, its names, and the world outside it,
/// shared by every cell computed in one recalculation.
final class EvaluationContext {
	let model: Model
	let names: ModelNames
	let environment: FormulaEnvironment
	/// `NOW`, read once so every cell of a recalculation sees one time.
	let now: Double
	/// References named by texts in `GETCELL`, per worksheet and text.
	private var cellReferences: [String: Reference?] = [:]

	init(model: Model, names: ModelNames, environment: FormulaEnvironment) {
		self.model = model
		self.names = names
		self.environment = environment
		now = environment.nowSerial
	}

	/// The cells a text names, read as a reference written in a formula of
	/// worksheet `sheet` naming cells of worksheet `other`.
	func cellReference(_ text: String, of other: Int, from sheet: Int) -> Reference? {
		let key = "\(sheet)\u{0}\(other)\u{0}\(text)"
		if let known = cellReferences[key] {
			return known
		}
		let reference = FormulaParser.cellReference(text, of: other, context: FormulaContext(model: model, sheet: sheet, names: names))
		cellReferences[key] = reference
		return reference
	}
}

/// A failed function: the value it gives instead of a result.
struct CalcFailure: Error {
	var value: CalcValue

	static let error = CalcFailure(value: .error)
	static let na = CalcFailure(value: .na)
}

/// Values of a function's arguments, none of them Error or NA.
struct Arguments {
	let values: [CalcValue]

	var count: Int {
		values.count
	}

	func has(_ index: Int) -> Bool {
		index < values.count
	}

	/// Blank and text count as 0.
	func number(_ index: Int) -> Double {
		values[index].arithmetic
	}

	func number(_ index: Int, or fallback: Double) -> Double {
		has(index) ? number(index) : fallback
	}

	/// Arguments needing whole numbers lose their fraction.
	func integer(_ index: Int) -> Double {
		number(index).rounded(.towardZero)
	}

	func integer(_ index: Int, or fallback: Double) -> Double {
		has(index) ? integer(index) : fallback
	}

	/// A text argument; blank is an empty text, a number is wrong.
	func text(_ index: Int) throws(CalcFailure) -> String {
		switch values[index] {
		case .text(let text):
			return text
		case .blank:
			return ""
		default:
			throw .error
		}
	}
}

/// Computing one formula at one cell: expressions and function calls.
struct Evaluation {
	let evaluator: FormulaEvaluator
	let read: (SheetCell) -> CalcValue
	let skips: (SheetCell, Set<Int>) -> Bool

	var context: EvaluationContext {
		evaluator.context
	}

	func value(_ expression: FormulaExpression) -> CalcValue {
		switch expression {
		case .number(let value):
			return .number(value)
		case .text(let text):
			return .text(text)
		case .error:
			return .error
		case .na:
			return .na
		case .reference(let reference):
			return value(of: reference)
		case .negate(let inner):
			let value = value(inner)
			if let special = FormulaEvaluator.special([value]) {
				return special
			}
			return .number(-value.arithmetic)
		case .not(let inner):
			let value = value(inner)
			if let special = FormulaEvaluator.special([value]) {
				return special
			}
			return .number(value.isTrue ? 0 : 1)
		case .binary(let symbol, let left, let right):
			return FormulaEvaluator.binary(symbol, value(left), value(right))
		case .call(let function, let arguments):
			return call(function, arguments)
		}
	}

	/// The one cell a reference stands for at the computed cell.
	func value(of reference: Reference) -> CalcValue {
		switch evaluator.locate(reference) {
		case .cell(let cell):
			read(cell)
		case .blank:
			.blank
		case .error:
			.error
		}
	}

	/// Values of list arguments: references give their cells, blanks in a
	/// range skipped; other expressions give one value.
	func list(_ arguments: some Collection<FormulaExpression>, groupSlots: Set<Int>? = nil) -> [CalcValue] {
		var values: [CalcValue] = []
		for argument in arguments {
			if case .reference(let reference) = argument {
				for cell in evaluator.listCells(reference) {
					if let groupSlots, skips(cell, groupSlots) {
						continue
					}
					let value = read(cell)
					if value == .blank, !reference.isSingle {
						continue
					}
					values.append(value)
				}
			} else {
				values.append(value(argument))
			}
		}
		return values
	}

	/// Every cell of a range argument in order, blanks kept, so ranges of
	/// one shape pair by position; the computed cell itself is blank.
	func range(_ argument: FormulaExpression) -> [CalcValue] {
		guard case .reference(let reference) = argument else {
			return [value(argument)]
		}
		return evaluator.rangeCells(reference).map { cell in
			cell.map(read) ?? .blank
		}
	}

	/// Evaluates every argument; Error or NA among them or among `alongside`
	/// (values of range and list arguments read apart) is the result, Error
	/// first, otherwise `body` computes it, a failure giving its value.
	func compute(_ arguments: [FormulaExpression], alongside: [CalcValue] = [], _ body: (Arguments) throws(CalcFailure) -> CalcValue) -> CalcValue {
		let values = arguments.map(value)
		if let special = FormulaEvaluator.special(values + alongside) {
			return special
		}
		do {
			return try body(Arguments(values: values))
		} catch {
			return error.value
		}
	}

	/// Like `compute`, for a result that is a number.
	func number(_ arguments: [FormulaExpression], alongside: [CalcValue] = [], _ body: (Arguments) throws(CalcFailure) -> Double) -> CalcValue {
		compute(arguments, alongside: alongside) { arguments throws(CalcFailure) in
			FormulaEvaluator.finite(try body(arguments))
		}
	}

	/// Runs `body`, a failure giving its value.
	func attempt(_ body: () throws(CalcFailure) -> CalcValue) -> CalcValue {
		do {
			return try body()
		} catch {
			return error.value
		}
	}

	// MARK: - Dispatch

	func call(_ function: BuiltinFunction, _ arguments: [FormulaExpression]) -> CalcValue {
		switch function.category {
		case .mathematical:
			mathematical(function, arguments)
		case .statistical:
			statistical(function, arguments)
		case .group:
			group(function, arguments)
		case .select:
			select(function, arguments)
		case .logical:
			logical(function, arguments)
		case .string:
			string(function, arguments)
		case .calendar:
			calendar(function, arguments)
		case .financial:
			financial(function, arguments)
		case .special:
			special(function, arguments)
		}
	}

	// MARK: - Logical

	private func logical(_ function: BuiltinFunction, _ arguments: [FormulaExpression]) -> CalcValue {
		switch function {
		case .if:
			let condition = value(arguments[0])
			if let special = FormulaEvaluator.special([condition]) {
				return special
			}
			return value(arguments[condition.isTrue ? 1 : 2])
		case .true:
			return .number(1)
		case .false:
			return .number(0)
		default:
			let argument = value(arguments[0])
			let result: Bool
			switch function {
			case .iserr:
				result = argument == .error
			case .isna:
				result = argument == .na
			case .isempty:
				result = argument == .blank
			case .isstring:
				if case .text = argument {
					result = true
				} else {
					result = false
				}
			default:
				if case .text = argument {
					result = false
				} else {
					result = true
				}
			}
			return .number(result ? 1 : 0)
		}
	}

	// MARK: - Special

	private func special(_ function: BuiltinFunction, _ arguments: [FormulaExpression]) -> CalcValue {
		switch function {
		case .err:
			return .error
		case .na:
			return .na
		case .choose:
			let index = value(arguments[0])
			if let special = FormulaEvaluator.special([index]) {
				return special
			}
			let at = Int(exactly: index.arithmetic.rounded(.towardZero)) ?? -1
			guard at >= 0, at < arguments.count - 1 else {
				return .error
			}
			return value(arguments[at + 1])
		case .lookup:
			let key = value(arguments[0])
			let search = range(arguments[1])
			let results = range(arguments[2])
			if let special = FormulaEvaluator.special([key]) {
				return special
			}
			guard search.count == results.count, !search.isEmpty else {
				return .error
			}
			// The last position whose value is not above the key.
			var found: Int?
			for (position, entry) in search.enumerated() {
				guard FormulaEvaluator.compare(entry, key) != .orderedDescending else {
					break
				}
				found = position
			}
			return found.map { results[$0] } ?? .error
		case .cellname:
			return compute(arguments) { arguments throws(CalcFailure) in
				// As in a cell's name: the category created last (the worksheet keeps
				// categories in creation order) comes first.
				let worksheet = context.model.worksheets[evaluator.sheet]
				var slots: [Int] = []
				for index in 0..<arguments.count {
					let name = try arguments.text(index)
					guard let slot = worksheet.categories.firstIndex(where: { Names.same($0.name, name) }) else {
						throw .error
					}
					slots.append(slot)
				}
				var parts: [String] = []
				for slot in Set(slots).sorted(by: >) {
					guard let item = worksheet.categories[slot].items.first(where: { $0.id == evaluator.target.items[slot] }) else {
						throw .error
					}
					parts.append(item.name)
				}
				return .text(parts.joined(separator: ":"))
			}
		case .getcell:
			return compute(arguments) { arguments throws(CalcFailure) in
				let sheetName = try arguments.text(0)
				let name = try arguments.text(1)
				let other = sheetName.isEmpty ? evaluator.sheet : context.names.index(ofSheet: sheetName)
				guard let other, let reference = context.cellReference(name, of: other, from: evaluator.sheet) else {
					throw .error
				}
				return value(of: reference)
			}
		case .itemcount, .itemname:
			return compute(arguments) { arguments throws(CalcFailure) in
				let members = try self.members(named: try arguments.text(0))
				if function == .itemcount {
					return .number(Double(members.count))
				}
				let position = Int(exactly: arguments.integer(1)) ?? 0
				guard position >= 1, position <= members.count else {
					throw .error
				}
				return .text(members[position - 1])
			}
		default:
			return compute(arguments) { arguments throws(CalcFailure) in
				try info(try arguments.text(0))
			}
		}
	}

	/// Names of the top-level members of a category or group; an item is
	/// its own one member.
	private func members(named name: String) throws(CalcFailure) -> [String] {
		let worksheet = context.model.worksheets[evaluator.sheet]
		guard let targets = context.names.tables[evaluator.sheet].targets(name), !targets.isEmpty else {
			throw .error
		}
		let target: NameTarget
		if let category = targets.first(where: { if case .category = $0 { true } else { false } }) {
			target = category
		} else if targets.count == 1 {
			target = targets[0]
		} else {
			throw .error
		}
		guard let category = worksheet.category(target.category) else {
			throw .error
		}
		switch target {
		case .item(_, let item):
			return [category.name(of: .item(item))]
		case .group(_, let group):
			return category.children(of: group).map(category.name(of:))
		case .category:
			return category.children(of: nil).map(category.name(of:))
		}
	}

	private func info(_ attribute: String) throws(CalcFailure) -> CalcValue {
		switch attribute.lowercased() {
		case "release":
			return .text(context.environment.release)
		case "osversion":
			return .text(context.environment.systemVersion)
		case "recalc":
			return .text(context.model.settings.recalculation == .automatic ? "Automatic" : "Manual")
		case "numfile":
			return .number(Double(context.model.worksheets.count))
		case "directory":
			return .text(context.environment.directory() ?? "")
		case "system", "totmem":
			return .na
		default:
			throw .error
		}
	}
}
