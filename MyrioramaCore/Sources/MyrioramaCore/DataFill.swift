// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation

/// How `Data Fill…` steps from one value to the next.
public enum FillStepType: String, CaseIterable, Sendable {
	case linear
	case geometric
	case days
	case weeks
	case months
	case years

	var isDate: Bool {
		switch self {
		case .linear, .geometric: false
		default: true
		}
	}
}

/// The order `Data Fill…` fills cells in.
public enum FillOrder: String, CaseIterable, Sendable {
	/// Left to right, then the next row.
	case byRow
	/// Top to bottom, then the next column.
	case byColumn
}

/// What the `Data Fill` sheet asks: the fields as typed.
public struct DataFillRequest: Equatable, Sendable {
	public var start: String
	public var step: String
	public var end: String
	public var stepType: FillStepType
	public var order: FillOrder

	public init(start: String = "", step: String = "", end: String = "", stepType: FillStepType = .linear, order: FillOrder = .byRow) {
		self.start = start
		self.step = step
		self.end = end
		self.stepType = stepType
		self.order = order
	}
}

/// Why `Data Fill…` cannot fill.
public enum DataFillError: Error, Equatable, Sendable {
	/// A field is not a number, date or time.
	case notANumber(DataFillField)
	/// Times step by a time, such as `0:30`.
	case timeNeedsTimeStep
	/// Item names do not take times.
	case timesInNames
	/// A geometric step of 0 or a start of 0 repeats one value.
	case noProgress
}

public enum DataFillField: Sendable {
	case start
	case step
	case end
}

/// The values of a fill and the format they are shown in.
public struct DataFillSeries: Equatable, Sendable {
	public enum Kind: Sendable {
		case number
		case date
		case time
	}

	public var values: [Double]
	public var kind: Kind
	/// The format of Start (or of the step for times), `nil` for a plain
	/// number.
	public var format: NumberFormat?
}

public enum DataFill {
	/// The values filling at most `count` places. `today` is the date number
	/// of the current day, for a date fill without Start.
	public static func series(_ request: DataFillRequest, count: Int, recognizer: EntryRecognizer, today: Int) throws(DataFillError) -> DataFillSeries {
		func read(_ text: String, _ field: DataFillField) throws(DataFillError) -> RecognizedEntry? {
			let trimmed = text.trimmingCharacters(in: .whitespaces)
			if trimmed.isEmpty {
				return nil
			}
			let entry = recognizer.recognize(trimmed)
			guard case .number = entry.value else {
				throw .notANumber(field)
			}
			return entry
		}
		func number(_ entry: RecognizedEntry?) -> Double? {
			if case .number(let value) = entry?.value {
				return value
			}
			return nil
		}
		func isTime(_ entry: RecognizedEntry?) -> Bool {
			guard let entry, let value = number(entry), entry.format?.isDateTime == true else {
				return false
			}
			return value < 1
		}
		let start = try read(request.start, .start)
		let step = try read(request.step, .step)
		let end = try read(request.end, .end)
		guard count > 0 else {
			return DataFillSeries(values: [], kind: .number, format: start?.format)
		}

		if request.stepType.isDate {
			var first = number(start).map { Int($0.rounded(.down)) }
			if first == nil {
				let date = DateSerial.date(serial: today)
				first = switch request.stepType {
				case .months: DateSerial.serial(year: date.year, month: date.month, day: 1)
				case .years: DateSerial.serial(year: date.year, month: 1, day: 1)
				default: today
				}
			}
			let stepCount = number(step).map { Int($0.rounded(.towardZero)) } ?? 1
			let format = start?.format?.isDateTime == true ? start?.format : .region(.shortDate)
			let origin = DateSerial.date(serial: first!)
			let values = progression(start: Double(first!), end: number(end).map { $0.rounded(.down) }, count: count) { index in
				let offset = index * stepCount
				switch request.stepType {
				case .days:
					return Double(first! + offset)
				case .weeks:
					return Double(first! + 7 * offset)
				case .months, .years:
					let months = request.stepType == .months ? offset : 12 * offset
					let total = origin.year * 12 + (origin.month - 1) + months
					let (year, month) = (total / 12, total % 12 + 1)
					// A day the target month lacks becomes its last day.
					let day = min(origin.day, DateSerial.daysInMonth(year: year, month: month))
					return DateSerial.serial(year: year, month: month, day: day).map(Double.init)
				default:
					return nil
				}
			}
			return DataFillSeries(values: values, kind: .date, format: format)
		}

		if isTime(step) {
			let first = number(start) ?? 0
			let increment = number(step)!
			let values = progression(start: first, end: number(end), count: count) { index in
				first + Double(index) * increment
			}
			return DataFillSeries(values: values, kind: .time, format: isTime(start) ? start?.format : step?.format)
		}
		if isTime(start) {
			throw .timeNeedsTimeStep
		}

		let first = number(start) ?? 1
		let geometric = request.stepType == .geometric
		let factor = number(step) ?? (geometric ? 2 : 1)
		if geometric, first == 0 || factor == 0 {
			throw .noProgress
		}
		let values = progression(start: first, end: number(end), count: count) { index in
			geometric ? first * pow(factor, Double(index)) : first + Double(index) * factor
		}
		return DataFillSeries(values: values, kind: start?.format?.isDateTime == true ? .date : .number, format: start?.format)
	}

	/// Terms `term(0)`, `term(1)`… up to `count`, ending past `end`. When
	/// the second term does not lead towards End, only the first is given.
	private static func progression(start: Double, end: Double?, count: Int, term: (Int) -> Double?) -> [Double] {
		let tolerance = 1e-9 * max(1, abs(start), abs(end ?? 0))
		var values = [start]
		guard let end else {
			for index in 1..<max(count, 1) {
				guard let value = term(index) else {
					break
				}
				values.append(value)
			}
			return values
		}
		let rising = end >= start
		if count > 1, let second = term(1) {
			let toward = rising ? second > start : second < start
			if !toward || abs(end - start) <= tolerance {
				return values
			}
		}
		for index in 1..<max(count, 1) {
			guard let value = term(index) else {
				break
			}
			if rising ? value > end + tolerance : value < end - tolerance {
				break
			}
			values.append(value)
		}
		return values
	}
}

extension Worksheet {
	/// Fills cells, in the given order, with the values of a series: data
	/// over calculated cells covers their results. Cells in the General
	/// format take the format of a date or time series.
	public func filling(_ keys: [CellKey], with series: DataFillSeries, in view: SheetView) -> WorksheetEdit? {
		var changes: [CellKey: CellValue?] = [:]
		for (key, value) in zip(keys, series.values) {
			changes[key] = .some(.number(value))
		}
		var edits: [WorksheetEdit] = []
		if let edit = setCells(changes) {
			edits.append(edit)
		}
		if series.kind != .number, let format = series.format {
			let resolver = StyleResolver(set: styleSet(for: view), worksheet: self)
			let general = keys.prefix(series.values.count).filter { resolver.style(for: $0).format == .general }
			if let edit = styling(cells: Array(general), in: view, with: Style(format: format)) {
				edits.append(edit)
			}
		}
		return edits.isEmpty ? nil : .sequence(edits)
	}

	/// Names the items, in order, with the values of a series as text in
	/// Start's format; a name already in use stops the fill, keeping the
	/// names before it.
	public func fillingNames(_ itemIDs: [ItemID], in categoryID: CategoryID, with series: DataFillSeries, locale: Locale) throws(DataFillError) -> (edit: WorksheetEdit?, refused: NameError?) {
		if series.kind == .time {
			throw .timesInNames
		}
		let formatter = ValueFormatter(locale: locale)
		let names = series.values.map { value in
			formatter.text(for: value, format: series.format ?? .general)
		}
		return renamingItems(itemIDs, in: categoryID, to: names)
	}
}
