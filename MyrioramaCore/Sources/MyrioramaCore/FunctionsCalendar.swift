// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation

extension Evaluation {
	func calendar(_ function: BuiltinFunction, _ arguments: [FormulaExpression]) -> CalcValue {
		switch function {
		case .now:
			return .number(context.now)
		case .today:
			return .number(context.now.rounded(.down))
		case .workday:
			let holidays = arguments.count > 2 ? list(arguments[2...2]) : []
			let others = arguments.enumerated().filter { $0.offset != 2 }.map(\.element)
			return compute(others, alongside: holidays) { arguments throws(CalcFailure) in
				let weekends = arguments.has(2) ? try arguments.text(2) : "56"
				return .number(try Self.workday(start: arguments.integer(0), days: arguments.integer(1), holidays: Set(holidays.map { $0.arithmetic.rounded(.down) }), weekends: weekends))
			}
		case .datevalue:
			return compute(arguments) { arguments throws(CalcFailure) in
				let year = DateSerial.date(serial: Int(context.now)).year
				guard let (serial, _) = EntryRecognizer(locale: context.environment.locale, currentYear: year).date(try arguments.text(0).trimmingCharacters(in: .whitespaces)) else {
					throw .error
				}
				return .number(Double(serial))
			}
		case .timevalue:
			return compute(arguments) { arguments throws(CalcFailure) in
				.number(try Self.timeValue(try arguments.text(0)))
			}
		case .datedif:
			return compute(arguments) { arguments throws(CalcFailure) in
				.number(try Self.dateDifference(arguments.number(0), arguments.number(1), format: try arguments.text(2)))
			}
		case .dateinfo:
			return compute(arguments) { arguments throws(CalcFailure) in
				try Self.dateInfo(arguments.number(0), attribute: arguments.integer(1))
			}
		default:
			return number(arguments) { arguments throws(CalcFailure) in
				try Self.calendar(function, arguments)
			}
		}
	}

	/// The day of a date number, which must lie within 1900–2099.
	static func day(_ value: Double) throws(CalcFailure) -> DateSerial.CivilDate {
		let serial = value.rounded(.down)
		guard serial >= 1, serial <= Double(DateSerial.maximum) else {
			throw .error
		}
		return DateSerial.date(serial: Int(serial))
	}

	/// Seconds of the time of day of a value, rounded to whole ones.
	static func seconds(_ value: Double) throws(CalcFailure) -> Int {
		guard value >= 0, value.isFinite else {
			throw .error
		}
		return DateSerial.split(value).seconds
	}

	private static func calendar(_ function: BuiltinFunction, _ arguments: Arguments) throws(CalcFailure) -> Double {
		switch function {
		case .date:
			var year = Int(arguments.integer(0))
			if (0...199).contains(year) {
				year += 1900
			}
			guard (1900...2099).contains(year), let serial = DateSerial.serial(year: year, month: Int(arguments.integer(1)), day: Int(arguments.integer(2))) else {
				throw .error
			}
			return Double(serial)
		case .day:
			return Double(try day(arguments.number(0)).day)
		case .month:
			return Double(try day(arguments.number(0)).month)
		case .year:
			return Double(try day(arguments.number(0)).year - 1900)
		case .weekday:
			_ = try day(arguments.number(0))
			return Double(DateSerial.weekday(serial: Int(arguments.number(0).rounded(.down))))
		case .d360:
			return Double(days360(try day(arguments.number(0)), try day(arguments.number(1))))
		case .hour:
			return Double(try seconds(arguments.number(0)) / 3600)
		case .minute:
			return Double(try seconds(arguments.number(0)) / 60 % 60)
		case .second:
			return Double(try seconds(arguments.number(0)) % 60)
		case .time:
			let hour = arguments.integer(0)
			let minute = arguments.integer(1)
			let second = arguments.integer(2)
			guard (0...23).contains(hour), (0...59).contains(minute), (0...59).contains(second) else {
				throw .error
			}
			return (hour * 3600 + minute * 60 + second) / 86400
		default:
			throw .error
		}
	}

	/// Days between two dates counting 30-day months (the US method): a
	/// start on the 31st or the last day of February counts as the 30th;
	/// an end on the 31st counts as the 30th when the start is the 30th,
	/// an end on the last day of February when the start is one too.
	static func days360(_ start: DateSerial.CivilDate, _ end: DateSerial.CivilDate) -> Int {
		func isEndOfFebruary(_ date: DateSerial.CivilDate) -> Bool {
			date.month == 2 && date.day == DateSerial.daysInMonth(year: date.year, month: 2)
		}
		var startDay = start.day
		var endDay = end.day
		if isEndOfFebruary(start) {
			if isEndOfFebruary(end) {
				endDay = 30
			}
			startDay = 30
		}
		if startDay == 31 {
			startDay = 30
		}
		if endDay == 31, startDay >= 30 {
			endDay = 30
		}
		return 360 * (end.year - start.year) + 30 * (end.month - start.month) + endDay - startDay
	}

	/// `HH:MM[:SS] [AM/PM]` as a fraction of a day.
	static func timeValue(_ text: String) throws(CalcFailure) -> Double {
		let trimmed = text.trimmingCharacters(in: .whitespaces)
		guard let match = trimmed.wholeMatch(of: #/(\d{1,2}):(\d{2})(?::(\d{2}))?\s*([AaPp][Mm])?/#),
			var hour = Int(match.1), let minute = Int(match.2) else {
			throw .error
		}
		let second = match.3.flatMap { Int($0) } ?? 0
		if let suffix = match.4 {
			guard (1...12).contains(hour) else {
				throw .error
			}
			hour = hour % 12 + (suffix.lowercased() == "pm" ? 12 : 0)
		}
		guard hour < 24, minute < 60, second < 60 else {
			throw .error
		}
		return Double(hour * 3600 + minute * 60 + second) / 86400
	}

	static func dateDifference(_ startValue: Double, _ endValue: Double, format: String) throws(CalcFailure) -> Double {
		let start = try day(startValue)
		let end = try day(endValue)
		let startSerial = startValue.rounded(.down)
		let endSerial = endValue.rounded(.down)
		guard startSerial <= endSerial else {
			throw .error
		}
		var months = (end.year - start.year) * 12 + end.month - start.month
		if end.day < start.day {
			months -= 1
		}
		switch format.lowercased() {
		case "y":
			return Double(months / 12)
		case "m":
			return Double(months)
		case "d":
			return endSerial - startSerial
		case "ym":
			return Double(months % 12)
		case "md":
			if end.day >= start.day {
				return Double(end.day - start.day)
			}
			let previous = end.month == 1 ? (end.year - 1, 12) : (end.year, end.month - 1)
			return Double(DateSerial.daysInMonth(year: previous.0, month: previous.1) - start.day + end.day).clamped(to: 0...31)
		case "yd":
			// The start moved to the last anniversary not after the end.
			var year = end.year
			if (start.month, start.day) > (end.month, end.day) {
				year -= 1
			}
			let day = min(start.day, DateSerial.daysInMonth(year: year, month: start.month))
			guard let anniversary = DateSerial.serial(year: year, month: start.month, day: day) else {
				throw .error
			}
			return endSerial - Double(anniversary)
		default:
			throw .error
		}
	}

	static func dateInfo(_ value: Double, attribute: Double) throws(CalcFailure) -> CalcValue {
		let date = try day(value)
		let serial = Int(value.rounded(.down))
		let weekday = DateSerial.weekday(serial: serial)
		let monthLength = DateSerial.daysInMonth(year: date.year, month: date.month)
		let yearStart = DateSerial.serial(year: date.year, month: 1, day: 1) ?? serial
		let dayOfYear = serial - yearStart + 1
		let yearLength = DateSerial.isLeap(date.year) ? 366 : 365
		switch attribute {
		case 1:
			return .text(DateSerial.weekdayAbbreviations[weekday])
		case 2:
			return .text(DateSerial.weekdayNames[weekday])
		case 3:
			return .number(Double(weekday))
		case 4:
			// Week 1 holds January 1; weeks start on Monday.
			let offset = DateSerial.weekday(serial: yearStart)
			return .number(Double((dayOfYear - 1 + offset) / 7 + 1))
		case 5:
			return .text(DateSerial.monthAbbreviations[date.month - 1])
		case 6:
			return .text(DateSerial.monthNames[date.month - 1])
		case 7:
			return .number(Double(monthLength))
		case 8:
			return .number(Double(monthLength - date.day))
		case 9:
			return .number(Double(serial + monthLength - date.day))
		case 10:
			return .number(Double((date.month - 1) / 3 + 1))
		case 11:
			return .number(DateSerial.isLeap(date.year) ? 1 : 0)
		case 12:
			return .number(Double(dayOfYear))
		case 13:
			return .number(Double(yearLength - dayOfYear))
		default:
			throw .error
		}
	}

	/// The date `days` working days after `start` (before it when
	/// negative), skipping holidays and the weekend days, written as digits
	/// 0 (Monday) … 6 (Sunday); "7" means no weekend.
	static func workday(start: Double, days: Double, holidays: Set<Double>, weekends: String) throws(CalcFailure) -> Double {
		_ = try day(start)
		guard abs(days) <= 100_000 else {
			throw .error
		}
		var weekend: Set<Int> = []
		if weekends != "7" {
			for character in weekends {
				guard let digit = character.wholeNumberValue, (0...6).contains(digit) else {
					throw .error
				}
				weekend.insert(digit)
			}
		}
		guard weekend.count < 7 else {
			throw .error
		}
		var date = start.rounded(.down)
		var left = Int(abs(days))
		let step: Double = days < 0 ? -1 : 1
		while left > 0 {
			date += step
			guard date >= 1, date <= Double(DateSerial.maximum) else {
				throw .error
			}
			if !weekend.contains(DateSerial.weekday(serial: Int(date))), !holidays.contains(date) {
				left -= 1
			}
		}
		return date
	}
}

private extension Double {
	func clamped(to range: ClosedRange<Double>) -> Double {
		Swift.min(Swift.max(self, range.lowerBound), range.upperBound)
	}
}
