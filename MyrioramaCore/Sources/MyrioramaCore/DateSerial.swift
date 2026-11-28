// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation

/// Date numbers: days counted from 1 = January 1, 1900, with 1900 taken as
/// a leap year (60 = February 29, 1900), the 1900 date system; times are
/// fractions of a day.
public enum DateSerial {
	/// The last date a date format can show: December 31, 2099.
	public static let maximum = 73050

	public struct CivilDate: Equatable, Sendable {
		public var year: Int
		public var month: Int
		public var day: Int

		public init(year: Int, month: Int, day: Int) {
			self.year = year
			self.month = month
			self.day = day
		}
	}

	/// Days from 1970-01-01 in the proleptic Gregorian calendar.
	static func days(year: Int, month: Int, day: Int) -> Int {
		let y = month <= 2 ? year - 1 : year
		let era = (y >= 0 ? y : y - 399) / 400
		let yearOfEra = y - era * 400
		let dayOfYear = (153 * (month + (month > 2 ? -3 : 9)) + 2) / 5 + day - 1
		let dayOfEra = yearOfEra * 365 + yearOfEra / 4 - yearOfEra / 100 + dayOfYear
		return era * 146097 + dayOfEra - 719468
	}

	static func civil(days: Int) -> CivilDate {
		let z = days + 719468
		let era = (z >= 0 ? z : z - 146096) / 146097
		let dayOfEra = z - era * 146097
		let yearOfEra = (dayOfEra - dayOfEra / 1460 + dayOfEra / 36524 - dayOfEra / 146096) / 365
		let dayOfYear = dayOfEra - (365 * yearOfEra + yearOfEra / 4 - yearOfEra / 100)
		let mp = (5 * dayOfYear + 2) / 153
		let day = dayOfYear - (153 * mp + 2) / 5 + 1
		let month = mp < 10 ? mp + 3 : mp - 9
		return CivilDate(year: yearOfEra + era * 400 + (month <= 2 ? 1 : 0), month: month, day: day)
	}

	/// Days from 1970-01-01 to December 30, 1899, the day before date 1
	/// counted without the false leap day.
	private static let epoch = days(year: 1899, month: 12, day: 30)

	/// Whether a month has the day; February 29, 1900 exists here.
	public static func isValid(year: Int, month: Int, day: Int) -> Bool {
		guard (1...12).contains(month), day >= 1 else {
			return false
		}
		return day <= daysInMonth(year: year, month: month)
	}

	public static func daysInMonth(year: Int, month: Int) -> Int {
		switch month {
		case 2:
			isLeap(year) ? 29 : 28
		case 4, 6, 9, 11:
			30
		default:
			31
		}
	}

	/// Leap years, with 1900 counted as one.
	public static func isLeap(_ year: Int) -> Bool {
		year == 1900 || (year % 4 == 0 && (year % 100 != 0 || year % 400 == 0))
	}

	/// The date number of a day, or `nil` for a day that does not exist.
	public static func serial(year: Int, month: Int, day: Int) -> Int? {
		guard isValid(year: year, month: month, day: day) else {
			return nil
		}
		if year == 1900, month == 2, day == 29 {
			return 60
		}
		let number = days(year: year, month: month, day: day) - epoch
		// Days before the false leap day come one number earlier.
		return number <= 60 ? number - 1 : number
	}

	public static func date(serial: Int) -> CivilDate {
		if serial == 60 {
			return CivilDate(year: 1900, month: 2, day: 29)
		}
		return civil(days: epoch + (serial < 60 ? serial + 1 : serial))
	}

	/// Day of the week: 0 = Monday … 6 = Sunday.
	public static func weekday(serial: Int) -> Int {
		let date = date(serial: serial)
		if serial == 60 {
			// The false leap day falls between a Wednesday and a Thursday.
			return 3
		}
		let dayNumber = days(year: date.year, month: date.month, day: date.day)
		// 1970-01-01 was a Thursday.
		return ((dayNumber % 7) + 7 + 3) % 7
	}

	/// The date number and the seconds of the day of a value, the seconds
	/// rounded to whole ones (a value 0.9999999 shows the next day).
	public static func split(_ value: Double) -> (day: Int, seconds: Int) {
		var day = Int(value.rounded(.down))
		var seconds = Int(((value - Double(day)) * 86400).rounded())
		if seconds >= 86400 {
			day += 1
			seconds -= 86400
		}
		return (day, seconds)
	}

	public static let monthNames = ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"]
	public static let monthAbbreviations = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
	/// From Monday.
	public static let weekdayNames = ["Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday", "Sunday"]
	public static let weekdayAbbreviations = ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"]
}
