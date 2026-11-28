// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation

extension Evaluation {
	func financial(_ function: BuiltinFunction, _ arguments: [FormulaExpression]) -> CalcValue {
		switch function {
		case .irr, .npv, .mirr:
			// The cash flows are the range argument; text and blanks are 0.
			let flowsAt = function == .mirr ? 0 : 1
			let flows = range(arguments[flowsAt])
			let others = arguments.enumerated().filter { $0.offset != flowsAt }.map(\.element)
			return number(others, alongside: flows) { arguments throws(CalcFailure) in
				let values = flows.map(\.arithmetic)
				switch function {
				case .irr:
					return try Finance.internalRate(values, guess: arguments.number(0))
				case .npv:
					return try Finance.presentValue(values, rate: arguments.number(0))
				default:
					return try Finance.modifiedInternalRate(values, finance: arguments.number(0), reinvest: arguments.number(1))
				}
			}
		default:
			return number(arguments) { arguments throws(CalcFailure) in
				try Finance.compute(function, arguments)
			}
		}
	}
}

/// Annuities, depreciation and bonds. Rates are per period.
enum Finance {
	private static func require(_ condition: Bool) throws(CalcFailure) {
		if !condition {
			throw .error
		}
	}

	private static func divide(_ numerator: Double, _ denominator: Double) throws(CalcFailure) -> Double {
		try require(denominator != 0)
		return numerator / denominator
	}

	/// Type 0 pays at the end of each period, type 1 at the start.
	private static func type(_ arguments: Arguments, _ index: Int) throws(CalcFailure) -> Double {
		let type = arguments.integer(index, or: 0)
		try require(type == 0 || type == 1)
		return type
	}

	static func compute(_ function: BuiltinFunction, _ arguments: Arguments) throws(CalcFailure) -> Double {
		let a = arguments.number(0)
		let b = arguments.number(1)
		let c = arguments.has(2) ? arguments.number(2) : 0
		switch function {
		case .pmt:
			return try payment(principal: a, rate: b, periods: c, type: 0, future: 0)
		case .paymt:
			return try payment(principal: a, rate: b, periods: c, type: try type(arguments, 3), future: arguments.number(4, or: 0))
		case .fv:
			return try futureValue(payment: a, rate: b, periods: c, type: 0, present: 0)
		case .fval:
			return try futureValue(payment: a, rate: b, periods: c, type: try type(arguments, 3), present: arguments.number(4, or: 0))
		case .pv:
			return try presentValue(payment: a, rate: b, periods: c, type: 0, future: 0)
		case .pval:
			return try presentValue(payment: a, rate: b, periods: c, type: try type(arguments, 3), future: arguments.number(4, or: 0))
		case .cterm:
			return try divide(Foundation.log(b / c), Foundation.log(1 + a))
		case .rate:
			try require(b != 0 && c != 0)
			return Foundation.pow(a / b, 1 / c) - 1
		case .term:
			try require(a != 0)
			return try divide(Foundation.log(1 + c * b / a), Foundation.log(1 + b))
		case .nper:
			return try periods(payment: a, rate: b, future: c, type: try type(arguments, 3), present: arguments.number(4, or: 0))
		case .ipaymt, .ppaymt:
			let parts = try schedule(principal: a, rate: b, periods: c, start: arguments.integer(3), end: arguments.integer(4, or: arguments.integer(3)), type: try type(arguments, 5), future: arguments.number(6, or: 0))
			return function == .ipaymt ? parts.interest : parts.principal
		case .irate:
			return try rate(periods: a, payment: b, present: c, type: try type(arguments, 3), future: arguments.number(4, or: 0), guess: arguments.number(5, or: 0.1))
		case .sln:
			return try divide(a - b, c)
		case .syd:
			let life = c
			let period = arguments.number(3)
			try require(life > 0 && period >= 1 && period <= life)
			return (a - b) * (life - period + 1) * 2 / (life * (life + 1))
		case .db:
			let life = c
			let period = arguments.integer(3)
			try require(a > 0 && b >= 0 && life > 0 && period >= 1 && period <= life.rounded(.up))
			let rate = 1 - Foundation.pow(b / a, 1 / life)
			return a * Foundation.pow(1 - rate, period - 1) * rate
		case .ddb:
			let life = c
			let period = arguments.integer(3)
			try require(a >= 0 && b >= 0 && life > 0 && period >= 1 && period <= life.rounded(.up))
			return depreciation(cost: a, salvage: b, life: life, factor: 2, switches: false)[Int(period) - 1]
		case .vdb:
			return try variableDepreciation(arguments)
		case .accrued, .price, .yield:
			return try bond(function, arguments)
		default:
			throw .error
		}
	}

	// MARK: - Annuities

	/// prin·int/(1 − (1+int)^−n) − fv·int/(1 − (1+int)^n), divided by
	/// (1 + int) for payments at the start of periods.
	static func payment(principal: Double, rate: Double, periods: Double, type: Double, future: Double) throws(CalcFailure) -> Double {
		let value = try divide(principal * rate, 1 - Foundation.pow(1 + rate, -periods)) - divide(future * rate, 1 - Foundation.pow(1 + rate, periods))
		return type == 1 ? value / (1 + rate) : value
	}

	static func futureValue(payment: Double, rate: Double, periods: Double, type: Double, present: Double) throws(CalcFailure) -> Double {
		let growth = Foundation.pow(1 + rate, periods)
		let annuity = try divide(payment * (growth - 1), rate) * (type == 1 ? 1 + rate : 1)
		return annuity + present * growth
	}

	static func presentValue(payment: Double, rate: Double, periods: Double, type: Double, future: Double) throws(CalcFailure) -> Double {
		let annuity = try divide(payment * (1 - Foundation.pow(1 + rate, -periods)), rate) * (type == 1 ? 1 + rate : 1)
		return annuity + future / Foundation.pow(1 + rate, periods)
	}

	static func periods(payment: Double, rate: Double, future: Double, type: Double, present: Double) throws(CalcFailure) -> Double {
		try require(payment != 0 && rate > -1 && rate != 0)
		let base = Foundation.log(1 + rate)
		if type == 1 {
			return Foundation.log(1 + (future * rate / payment) / (1 + rate)) / base - Foundation.log(1 + (present * rate / payment) / (1 + rate)) / base
		}
		return Foundation.log(1 + future * rate / payment) / base - Foundation.log(1 + present * rate / payment) / base
	}

	/// Sums of the interest and principal parts of the payments in periods
	/// start … end of the repayment schedule. Paying at the start of
	/// periods, the first payment has no interest.
	static func schedule(principal: Double, rate: Double, periods: Double, start: Double, end: Double, type: Double, future: Double) throws(CalcFailure) -> (interest: Double, principal: Double) {
		try require(periods >= 1 && start >= 1 && end >= start && end <= periods && periods <= 100_000)
		let payment = try payment(principal: principal, rate: rate, periods: periods, type: type, future: future)
		var balance = principal
		var interestTotal = 0.0
		var principalTotal = 0.0
		for period in 1...Int(end) {
			let interest: Double
			if type == 1 {
				interest = period == 1 ? 0 : balance * rate
				balance -= payment - interest
			} else {
				interest = balance * rate
				balance -= payment - interest
			}
			if Double(period) >= start {
				interestTotal += interest
				principalTotal += payment - interest
			}
		}
		return (interestTotal, principalTotal)
	}

	/// The rate per period at which `payment` repays `present` in `periods`
	/// (Newton's method, at most 30 steps).
	static func rate(periods: Double, payment: Double, present: Double, type: Double, future: Double, guess: Double) throws(CalcFailure) -> Double {
		func difference(_ rate: Double) throws(CalcFailure) -> Double {
			try Finance.payment(principal: present, rate: rate, periods: periods, type: type, future: future) - payment
		}
		var rate = guess
		for _ in 0..<30 {
			let step = Swift.max(Swift.abs(rate) * 1e-6, 1e-9)
			let value = try difference(rate)
			let slope = (try difference(rate + step) - value) / step
			try require(slope != 0 && slope.isFinite)
			let next = rate - value / slope
			try require(next.isFinite && next > -1)
			if Swift.abs(next - rate) < Distributions.tolerance {
				return next
			}
			rate = next
		}
		throw .error
	}

	/// The rate at which the flows, the first one now, are worth nothing
	/// (Newton's method, at most 20 steps).
	static func internalRate(_ flows: [Double], guess: Double) throws(CalcFailure) -> Double {
		var rate = guess
		for _ in 0..<20 {
			var value = 0.0
			var slope = 0.0
			for (period, flow) in flows.enumerated() {
				let k = Double(period)
				value += flow / Foundation.pow(1 + rate, k)
				slope -= k * flow / Foundation.pow(1 + rate, k + 1)
			}
			try require(slope != 0 && slope.isFinite)
			let next = rate - value / slope
			try require(next.isFinite && next > -1)
			if Swift.abs(next - rate) < Distributions.tolerance {
				return next
			}
			rate = next
		}
		throw .error
	}

	/// Σ vᵢ/(1+int)^i, the first flow at the end of period 1.
	static func presentValue(_ flows: [Double], rate: Double) throws(CalcFailure) -> Double {
		try require(rate != -1)
		return flows.enumerated().reduce(0) { $0 + $1.element / Foundation.pow(1 + rate, Double($1.offset + 1)) }
	}

	static func modifiedInternalRate(_ flows: [Double], finance: Double, reinvest: Double) throws(CalcFailure) -> Double {
		let n = Double(flows.count)
		var future = 0.0
		var present = 0.0
		for (index, flow) in flows.enumerated() {
			let i = Double(index + 1)
			if flow > 0 {
				future += flow * Foundation.pow(1 + reinvest, n - i)
			} else if flow < 0 {
				present += flow / Foundation.pow(1 + finance, i)
			}
		}
		try require(future > 0 && present < 0)
		return Foundation.pow(future / -present, 1 / n) - 1
	}

	// MARK: - Depreciation

	/// Declining-balance depreciation of each period, never below the
	/// salvage value; with `switches`, straight-line once it gives more.
	static func depreciation(cost: Double, salvage: Double, life: Double, factor: Double, switches: Bool) -> [Double] {
		var book = cost
		var result: [Double] = []
		let count = Int(life.rounded(.up))
		for period in 0..<count {
			var amount = Swift.min(book * factor / life, Swift.max(book - salvage, 0))
			if switches {
				let remaining = life - Double(period)
				amount = Swift.max(amount, Swift.max(book - salvage, 0) / Swift.max(remaining, 1))
			}
			result.append(amount)
			book -= amount
		}
		return result
	}

	/// Depreciation from `start` to `end` in periods of the asset's life; a
	/// period cut by a fractional end counts in proportion.
	static func variableDepreciation(_ arguments: Arguments) throws(CalcFailure) -> Double {
		let cost = arguments.number(0)
		let salvage = arguments.number(1)
		let life = arguments.number(2)
		let start = arguments.number(3)
		let end = arguments.number(4)
		let factor = arguments.number(5, or: 2)
		let noSwitch = arguments.integer(6, or: 0)
		try require(cost >= 0 && salvage >= 0 && life > 0 && life <= 100_000 && factor > 0 && start >= 0 && end >= start && end <= life && (noSwitch == 0 || noSwitch == 1))
		let periods = depreciation(cost: cost, salvage: salvage, life: life, factor: factor, switches: noSwitch == 0)
		var total = 0.0
		for (index, amount) in periods.enumerated() {
			let from = Swift.max(start, Double(index))
			let to = Swift.min(end, Double(index + 1))
			if to > from {
				total += amount * (to - from)
			}
		}
		return total
	}

	// MARK: - Bonds

	/// The coupon dates around the settlement and the coupons left.
	private struct Coupons {
		var previous: Int
		var next: Int
		var remaining: Int
	}

	private static func coupons(settlement: Int, maturity: Int, frequency: Int) throws(CalcFailure) -> Coupons {
		let last = DateSerial.date(serial: maturity)
		let endOfMonth = last.day == DateSerial.daysInMonth(year: last.year, month: last.month)
		func shifted(_ count: Int) -> Int? {
			let months = last.year * 12 + (last.month - 1) - count * 12 / frequency
			let year = months / 12
			let month = months % 12 + 1
			let length = DateSerial.daysInMonth(year: year, month: month)
			return DateSerial.serial(year: year, month: month, day: endOfMonth ? length : Swift.min(last.day, length))
		}
		var count = 1
		while true {
			guard let date = shifted(count), let after = shifted(count - 1) else {
				throw .error
			}
			if date <= settlement {
				return Coupons(previous: date, next: after, remaining: count)
			}
			count += 1
			try require(count < 10_000)
		}
	}

	/// Days between two dates by the basis: 0 counts 30-day months, the
	/// others actual days.
	private static func days(_ from: Int, _ to: Int, basis: Int) -> Double {
		basis == 0 ? Double(Evaluation.days360(DateSerial.date(serial: from), DateSerial.date(serial: to))) : Double(to - from)
	}

	private static func bond(_ function: BuiltinFunction, _ arguments: Arguments) throws(CalcFailure) -> Double {
		let settlement = arguments.number(0).rounded(.down)
		let maturity = arguments.number(1).rounded(.down)
		let coupon = arguments.number(2)
		let redemptionIndex = function == .accrued ? 3 : 4
		let redemption = arguments.number(redemptionIndex, or: 100)
		let frequency = Int(arguments.integer(redemptionIndex + 1, or: 2))
		let basis = Int(arguments.integer(redemptionIndex + 2, or: 0))
		try require([1, 2, 4, 12].contains(frequency) && (0...3).contains(basis) && coupon >= 0 && redemption > 0)
		try require(settlement >= 1 && maturity <= Double(DateSerial.maximum) && maturity > settlement)
		let dates = try coupons(settlement: Int(settlement), maturity: Int(maturity), frequency: frequency)
		let f = Double(frequency)
		let period: Double
		switch basis {
		case 1:
			period = Double(dates.next - dates.previous)
		case 3:
			period = 365 / f
		default:
			period = 360 / f
		}
		let accrued = days(dates.previous, Int(settlement), basis: basis)
		let toNext = basis == 0 ? period - accrued : Double(dates.next) - settlement
		if function == .accrued {
			return redemption * coupon / f * accrued / period
		}
		let couponPayment = 100 * coupon / f
		func price(_ yield: Double) -> Double {
			let rate = yield / f
			if dates.remaining == 1 {
				return (redemption + couponPayment) / (1 + toNext / period * rate) - couponPayment * accrued / period
			}
			var total = redemption / Foundation.pow(1 + rate, Double(dates.remaining - 1) + toNext / period)
			for k in 1...dates.remaining {
				total += couponPayment / Foundation.pow(1 + rate, Double(k - 1) + toNext / period)
			}
			return total - couponPayment * accrued / period
		}
		if function == .price {
			let yield = arguments.number(3)
			try require(yield >= 0)
			return price(yield)
		}
		let wanted = arguments.number(3)
		try require(wanted > 0)
		var yield = coupon > 0 ? coupon : 0.05
		for _ in 0..<100 {
			let step = 1e-7
			let value = price(yield) - wanted
			let slope = (price(yield + step) - price(yield)) / step
			try require(slope != 0 && slope.isFinite)
			let next = yield - value / slope
			try require(next.isFinite && next > -f)
			if Swift.abs(next - yield) < Distributions.tolerance * 1e-2 {
				return next
			}
			yield = next
		}
		throw .error
	}
}
