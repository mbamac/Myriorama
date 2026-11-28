// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation

extension Evaluation {
	func mathematical(_ function: BuiltinFunction, _ arguments: [FormulaExpression]) -> CalcValue {
		switch function {
		case .pi:
			return .number(Double.pi)
		case .rand:
			return .number(context.environment.random.next())
		case .decimal:
			return compute(arguments) { arguments throws(CalcFailure) in
				let text = try arguments.text(0)
				guard (1...8).contains(text.count), let value = UInt32(text, radix: 16) else {
					throw .error
				}
				return .number(Double(Int32(bitPattern: value)))
			}
		case .hex:
			return compute(arguments) { arguments throws(CalcFailure) in
				guard let value = Int32(exactly: arguments.integer(0)) else {
					throw .error
				}
				return .text(String(UInt32(bitPattern: value), radix: 16, uppercase: true))
			}
		default:
			return number(arguments) { arguments throws(CalcFailure) in
				try Self.mathematical(function, arguments)
			}
		}
	}

	private static func require(_ condition: Bool) throws(CalcFailure) {
		if !condition {
			throw .error
		}
	}

	/// Whether `x` is 0 or a negative whole number, where the gamma
	/// function has poles.
	private static func isPole(_ x: Double) -> Bool {
		x <= 0 && x == x.rounded()
	}

	private static func mathematical(_ function: BuiltinFunction, _ arguments: Arguments) throws(CalcFailure) -> Double {
		let x = arguments.number(0)
		switch function {
		case .abs:
			return Swift.abs(x)
		case .acos:
			try require(Swift.abs(x) <= 1)
			return Foundation.acos(x)
		case .acosh:
			try require(x >= 1)
			return Foundation.acosh(x)
		case .acoth:
			try require(Swift.abs(x) > 1)
			return 0.5 * Foundation.log((x + 1) / (x - 1))
		case .acsch:
			try require(x != 0)
			return Foundation.asinh(1 / x)
		case .asech:
			try require(x > 0 && x <= 1)
			return Foundation.acosh(1 / x)
		case .asin:
			try require(Swift.abs(x) <= 1)
			return Foundation.asin(x)
		case .asinh:
			return Foundation.asinh(x)
		case .atan:
			return Foundation.atan(x)
		case .atan2:
			// The angle of the point (x, y).
			let y = arguments.number(1)
			try require(x != 0 || y != 0)
			return Foundation.atan2(y, x)
		case .atanh:
			try require(Swift.abs(x) < 1)
			return Foundation.atanh(x)
		case .beta:
			let w = arguments.number(1)
			try require(!isPole(x) && !isPole(w))
			if isPole(x + w) {
				return 0
			}
			return Foundation.tgamma(x) * Foundation.tgamma(w) / Foundation.tgamma(x + w)
		case .cos:
			try require(Swift.abs(x) <= 1.35e10)
			return Foundation.cos(x)
		case .cosh:
			return Foundation.cosh(x)
		case .coth:
			try require(x != 0)
			return 1 / Foundation.tanh(x)
		case .csch:
			try require(x != 0)
			return 1 / Foundation.sinh(x)
		case .erf:
			guard arguments.has(1) else {
				return Foundation.erf(x)
			}
			return Foundation.erf(arguments.number(1)) - Foundation.erf(x)
		case .exp:
			try require(x <= 709)
			return Foundation.exp(x)
		case .fact:
			let n = arguments.integer(0)
			try require(n >= 0 && n < 171)
			return (0..<Int(n)).reduce(1.0) { $0 * Double($1 + 1) }
		case .gamma:
			try require(!isPole(x))
			return Foundation.tgamma(x)
		case .int:
			return x.rounded(.towardZero)
		case .ln:
			try require(x > 0)
			return Foundation.log(x)
		case .log:
			try require(x > 0)
			return Foundation.log10(x)
		case .mod:
			let y = arguments.number(1)
			try require(y != 0)
			return x - y * (x / y).rounded(.towardZero)
		case .round, .rounddown, .roundup:
			let places = arguments.integer(1)
			try require(places >= -100 && places <= 100)
			switch function {
			case .round:
				return FormulaEvaluator.round(x, places: Int(places))
			case .rounddown:
				// Negative numbers: away from zero, or with type 1 toward it.
				let rule: FloatingPointRoundingRule = x < 0 && arguments.integer(2, or: 0) == 0 ? .down : .towardZero
				return FormulaEvaluator.round(x, places: Int(places), rule)
			default:
				// Negative numbers: toward zero, or with type 1 away from it.
				let rule: FloatingPointRoundingRule = x < 0 && arguments.integer(2, or: 0) == 0 ? .up : .awayFromZero
				return FormulaEvaluator.round(x, places: Int(places), rule)
			}
		case .sech:
			return 1 / Foundation.cosh(x)
		case .sin:
			try require(Swift.abs(x) < 1.35e10)
			return Foundation.sin(x)
		case .sinh:
			return Foundation.sinh(x)
		case .sqrt:
			try require(x >= 0)
			return x.squareRoot()
		case .tan:
			return Foundation.tan(x)
		case .tanh:
			return Foundation.tanh(x)
		default:
			throw .error
		}
	}
}

extension FormulaEvaluator {
	/// Rounds at `places` digits after the point (before it when negative)
	/// by `rule`. The decimal form is rounded, so 2.675 (stored as
	/// 2.67499999…) rounds as written.
	static func round(_ x: Double, places: Int, _ rule: FloatingPointRoundingRule) -> Double {
		let mode: NSDecimalNumber.RoundingMode
		var decimal = Decimal(string: String(x)) ?? Decimal(x)
		switch rule {
		case .down:
			mode = .down
		case .up:
			mode = .up
		case .towardZero:
			mode = x < 0 ? .up : .down
		case .awayFromZero:
			mode = x < 0 ? .down : .up
		default:
			mode = .plain
		}
		var rounded = Decimal()
		NSDecimalRound(&rounded, &decimal, places, mode)
		return Double(rounded.description) ?? NSDecimalNumber(decimal: rounded).doubleValue
	}
}
