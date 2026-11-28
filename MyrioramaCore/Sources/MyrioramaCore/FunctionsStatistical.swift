// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation

/// Statistics of numbers shared by the list, group and select functions.
enum Statistics {
	static func sum(_ numbers: [Double]) -> Double {
		numbers.reduce(0, +)
	}

	static func mean(_ numbers: [Double]) throws(CalcFailure) -> Double {
		guard !numbers.isEmpty else {
			throw .error
		}
		return sum(numbers) / Double(numbers.count)
	}

	/// Variance of a population, or of a sample (n − 1).
	static func variance(_ numbers: [Double], sample: Bool) throws(CalcFailure) -> Double {
		let mean = try mean(numbers)
		let divisor = Double(numbers.count - (sample ? 1 : 0))
		guard divisor > 0 else {
			throw .error
		}
		return numbers.reduce(0) { $0 + ($1 - mean) * ($1 - mean) } / divisor
	}

	static func median(_ numbers: [Double]) throws(CalcFailure) -> Double {
		guard !numbers.isEmpty else {
			throw .error
		}
		let sorted = numbers.sorted()
		let middle = sorted.count / 2
		return sorted.count % 2 == 1 ? sorted[middle] : (sorted[middle - 1] + sorted[middle]) / 2
	}

	/// The result of an aggregating function over numbers: SUM, AVG, MIN,
	/// MAX, STD, STDS, VAR, VARS and their group, pure and select forms.
	static func aggregate(_ kind: Aggregate, _ numbers: [Double]) throws(CalcFailure) -> Double {
		switch kind {
		case .sum:
			return sum(numbers)
		case .average:
			return try mean(numbers)
		case .minimum:
			return numbers.min() ?? 0
		case .maximum:
			return numbers.max() ?? 0
		case .deviation:
			return try variance(numbers, sample: false).squareRoot()
		case .sampleDeviation:
			return try variance(numbers, sample: true).squareRoot()
		case .variance:
			return try variance(numbers, sample: false)
		case .sampleVariance:
			return try variance(numbers, sample: true)
		}
	}

	enum Aggregate {
		case sum, average, minimum, maximum, deviation, sampleDeviation, variance, sampleVariance
	}
}

extension Evaluation {
	func statistical(_ function: BuiltinFunction, _ arguments: [FormulaExpression]) -> CalcValue {
		switch function {
		case .count:
			return .number(Double(list(arguments).filter { $0 != .blank }.count))
		case .purecount:
			let counted = list(arguments).filter { value in
				switch value {
				case .number, .error, .na:
					true
				default:
					false
				}
			}
			return .number(Double(counted.count))
		case .sum, .avg, .min, .max, .std, .stds, .var, .vars, .median, .sumsq:
			let values = list(arguments)
			if let special = FormulaEvaluator.special(values) {
				return special
			}
			let numbers = values.map(\.arithmetic)
			return attempt { () throws(CalcFailure) in
				switch function {
				case .median:
					return FormulaEvaluator.finite(try Statistics.median(numbers))
				case .sumsq:
					return FormulaEvaluator.finite(numbers.reduce(0) { $0 + $1 * $1 })
				default:
					return FormulaEvaluator.finite(try Statistics.aggregate(Self.aggregate(function), numbers))
				}
			}
		case .pureavg, .puremax, .puremin, .purestd, .purestds, .purevar, .purevars:
			// Only cells holding values; text and blanks are left out.
			let values = list(arguments).filter { value in
				if case .text = value {
					return false
				}
				return value != .blank
			}
			if let special = FormulaEvaluator.special(values) {
				return special
			}
			return attempt { () throws(CalcFailure) in
				FormulaEvaluator.finite(try Statistics.aggregate(Self.aggregate(function), values.map(\.arithmetic)))
			}
		case .sumproduct:
			let ranges = arguments.map(range)
			let values = ranges.flatMap { $0 }
			if let special = FormulaEvaluator.special(values) {
				return special
			}
			guard let length = ranges.first?.count, ranges.allSatisfy({ $0.count == length }) else {
				return .error
			}
			let total = (0..<length).reduce(0.0) { total, position in
				total + ranges.reduce(1.0) { $0 * $1[position].arithmetic }
			}
			return FormulaEvaluator.finite(total)
		case .rank:
			let x = value(arguments[0])
			let cells = range(arguments[1])
			return compute(Array(arguments.dropFirst(2)), alongside: [x] + cells) { options throws(CalcFailure) in
				// A range holding only numbers, among them x.
				var numbers: [Double] = []
				for cell in cells {
					guard case .number(let number) = cell else {
						throw .error
					}
					numbers.append(number)
				}
				let wanted = x.arithmetic
				guard numbers.contains(wanted) else {
					throw .error
				}
				let ascending = options.integer(0, or: 0) == 1
				let better = numbers.filter { ascending ? $0 < wanted : $0 > wanted }.count
				return .number(Double(better + 1))
			}
		case .skewness:
			let values = list(arguments.prefix(1))
			return compute(Array(arguments.dropFirst()), alongside: values) { options throws(CalcFailure) in
				let numbers = values.map(\.arithmetic)
				guard numbers.count >= 3 else {
					throw .na
				}
				let n = Double(numbers.count)
				let mean = try Statistics.mean(numbers)
				if options.integer(0, or: 0) == 1 {
					let deviation = try Statistics.variance(numbers, sample: true).squareRoot()
					guard deviation > 0 else {
						throw .error
					}
					let cubes = numbers.reduce(0) { $0 + Foundation.pow(($1 - mean) / deviation, 3) }
					return FormulaEvaluator.finite(n / ((n - 1) * (n - 2)) * cubes)
				}
				let second = numbers.reduce(0) { $0 + Foundation.pow($1 - mean, 2) } / n
				let third = numbers.reduce(0) { $0 + Foundation.pow($1 - mean, 3) } / n
				guard second > 0 else {
					throw .error
				}
				return FormulaEvaluator.finite(third / Foundation.pow(second, 1.5))
			}
		default:
			return number(arguments) { arguments throws(CalcFailure) in
				try Self.distribution(function, arguments)
			}
		}
	}

	static func aggregate(_ function: BuiltinFunction) -> Statistics.Aggregate {
		switch function {
		case .sum, .groupsum, .selectsum:
			.sum
		case .avg, .pureavg, .groupavg, .selectavg:
			.average
		case .min, .puremin, .groupmin, .selectmin:
			.minimum
		case .max, .puremax, .groupmax, .selectmax:
			.maximum
		case .std, .purestd, .groupstd, .selectstd:
			.deviation
		case .stds, .purestds, .groupstds, .selectstds:
			.sampleDeviation
		case .var, .purevar, .groupvar, .selectvar:
			.variance
		default:
			.sampleVariance
		}
	}

	private static func require(_ condition: Bool) throws(CalcFailure) {
		if !condition {
			throw .error
		}
	}

	/// Combinations and the probability distributions.
	private static func distribution(_ function: BuiltinFunction, _ arguments: Arguments) throws(CalcFailure) -> Double {
		switch function {
		case .combin, .permut:
			let n = arguments.integer(0)
			let r = arguments.integer(1)
			try require(r >= 0 && r <= n)
			let permutations = (0..<Int(r)).reduce(1.0) { $0 * (n - Double($1)) }
			if function == .permut {
				return permutations
			}
			return (permutations / Distributions.factorial(r)).rounded()
		case .binomial:
			let trials = arguments.integer(0)
			let successes = arguments.integer(1)
			let p = arguments.number(2)
			let type = arguments.integer(3, or: 0)
			try require(trials > 0 && successes >= 0 && successes <= trials && p >= 0 && p <= 1)
			func exactly(_ k: Double) -> Double {
				Foundation.exp(Distributions.logCombinations(trials, k)) * Foundation.pow(p, k) * Foundation.pow(1 - p, trials - k)
			}
			switch type {
			case 0:
				return exactly(successes)
			case 1:
				return stride(from: 0, through: successes, by: 1).reduce(0) { $0 + exactly($1) }
			case 2:
				return stride(from: successes, through: trials, by: 1).reduce(0) { $0 + exactly($1) }
			default:
				throw .error
			}
		case .chidist:
			let x = arguments.number(0)
			let df = arguments.integer(1)
			try require(df >= 1)
			return try Distributions.tail(type: arguments.integer(2, or: 0), x: x) { value in
				Distributions.chiSquareTail(value, df: df)
			}
		case .fdist:
			let x = arguments.number(0)
			let df1 = arguments.integer(1)
			let df2 = arguments.integer(2)
			try require(df1 >= 1 && df2 >= 1)
			return try Distributions.tail(type: arguments.integer(3, or: 0), x: x) { value in
				Distributions.fTail(value, df1: df1, df2: df2)
			}
		case .tdist:
			let x = arguments.number(0)
			let df = arguments.integer(1)
			let tails = arguments.integer(3, or: 2)
			try require(df >= 1 && (tails == 1 || tails == 2))
			return try Distributions.tail(type: arguments.integer(2, or: 0), x: x) { value in
				Distributions.tTail(value, df: df) * (tails == 2 ? 2 : 1)
			}
		case .normal:
			let x = arguments.number(0)
			let mean = arguments.number(1, or: 0)
			let deviation = arguments.number(2, or: 1)
			try require(deviation > 0)
			switch arguments.integer(3, or: 0) {
			case 0:
				return Distributions.normal((x - mean) / deviation)
			case 1:
				try require(x > 0 && x < 1)
				return mean + deviation * Distributions.inverseNormal(x)
			default:
				throw .error
			}
		default:
			throw .error
		}
	}

	// MARK: - Group

	func group(_ function: BuiltinFunction, _ arguments: [FormulaExpression]) -> CalcValue {
		let values = list(arguments, groupSlots: FormulaEvaluator.aggregatedSlots(arguments))
		if function == .groupcount {
			return .number(Double(values.filter { $0 != .blank }.count))
		}
		if let special = FormulaEvaluator.special(values) {
			return special
		}
		return attempt { () throws(CalcFailure) in
			FormulaEvaluator.finite(try Statistics.aggregate(Self.aggregate(function), values.map(\.arithmetic)))
		}
	}

	// MARK: - Select

	/// `SELECTx(value-range, search-range, key, …)`: the values at the
	/// positions where the search range holds one of the keys.
	func select(_ function: BuiltinFunction, _ arguments: [FormulaExpression]) -> CalcValue {
		let values = range(arguments[0])
		let search = range(arguments[1])
		let keys = arguments.dropFirst(2).map(value)
		if let special = FormulaEvaluator.special(keys) {
			return special
		}
		// Both ranges lie in one worksheet and have the same size.
		if case .reference(let first) = arguments[0], case .reference(let second) = arguments[1], first.sheet != second.sheet {
			return .error
		}
		guard values.count == search.count else {
			return .error
		}
		// A blank cell matches no key.
		let matches = search.indices.filter { position in
			search[position] != .blank && keys.contains { FormulaEvaluator.compare(search[position], $0) == .orderedSame }
		}
		guard !matches.isEmpty else {
			return .error
		}
		if function == .select {
			return matches.count == 1 ? values[matches[0]] : .error
		}
		let chosen = matches.map { values[$0] }.filter { $0 != .blank }
		if function == .selectcount {
			return .number(Double(chosen.count))
		}
		if let special = FormulaEvaluator.special(chosen) {
			return special
		}
		return attempt { () throws(CalcFailure) in
			FormulaEvaluator.finite(try Statistics.aggregate(Self.aggregate(function), chosen.map(\.arithmetic)))
		}
	}
}
