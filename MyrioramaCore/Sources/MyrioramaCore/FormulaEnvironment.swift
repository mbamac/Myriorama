// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation

/// Where `NOW` and `TODAY` take the time from.
public protocol FormulaClock: Sendable {
	var now: Date { get }
	/// The time zone the date and time of day are read in.
	var timeZone: TimeZone { get }
}

/// The computer's clock.
public struct SystemClock: FormulaClock {
	public init() {}

	public var now: Date {
		Date()
	}

	public var timeZone: TimeZone {
		.current
	}
}

/// A clock standing still, for tests.
public struct FixedClock: FormulaClock {
	public let now: Date
	public let timeZone: TimeZone

	public init(_ now: Date, timeZone: TimeZone = TimeZone(identifier: "UTC")!) {
		self.now = now
		self.timeZone = timeZone
	}

	/// The given day and time of day in UTC.
	public init(year: Int, month: Int, day: Int, hour: Int = 0, minute: Int = 0) {
		var calendar = Calendar(identifier: .gregorian)
		calendar.timeZone = TimeZone(identifier: "UTC")!
		let date = calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour, minute: minute))!
		self.init(date, timeZone: calendar.timeZone)
	}
}

/// Where `RAND` takes its numbers from: each call gives the next number in
/// 0 ..< 1.
public protocol FormulaRandomSource: AnyObject {
	func next() -> Double
}

/// The system's generator.
public final class SystemRandomSource: FormulaRandomSource {
	public init() {}

	public func next() -> Double {
		Double.random(in: 0..<1)
	}
}

/// A generator repeating its sequence for a seed (SplitMix64), for tests.
public final class SeededRandomSource: FormulaRandomSource {
	private var state: UInt64

	public init(seed: UInt64) {
		state = seed
	}

	public func next() -> Double {
		state &+= 0x9E37_79B9_7F4A_7C15
		var z = state
		z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
		z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
		z ^= z >> 31
		return Double(z >> 11) / Double(UInt64(1) << 53)
	}
}

/// What formulas learn from outside the model: the clock, random numbers,
/// the region text is read in, and what `INFO` reports.
public struct FormulaEnvironment {
	public var clock: any FormulaClock
	public var random: any FormulaRandomSource
	/// Region for reading dates and numbers in text (`DATEVALUE`, `VALUE`).
	public var locale: Locale
	/// `INFO("release")`.
	public var release: String
	/// `INFO("osversion")`.
	public var systemVersion: String
	/// `INFO("directory")`: the folder of the document, `nil` when unsaved.
	public var directory: () -> String?

	public init(clock: any FormulaClock = SystemClock(), random: any FormulaRandomSource = SystemRandomSource(), locale: Locale = .current, release: String = FormulaEnvironment.bundleVersion, systemVersion: String = FormulaEnvironment.operatingSystemVersion, directory: @escaping () -> String? = { nil }) {
		self.clock = clock
		self.random = random
		self.locale = locale
		self.release = release
		self.systemVersion = systemVersion
		self.directory = directory
	}

	public static var bundleVersion: String {
		Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
	}

	public static var operatingSystemVersion: String {
		let version = ProcessInfo.processInfo.operatingSystemVersion
		return "\(version.majorVersion).\(version.minorVersion).\(version.patchVersion)"
	}

	/// The date number of the clock's time, with the time of day as the
	/// fraction.
	var nowSerial: Double {
		var calendar = Calendar(identifier: .gregorian)
		calendar.timeZone = clock.timeZone
		let parts = calendar.dateComponents([.year, .month, .day, .hour, .minute, .second, .nanosecond], from: clock.now)
		guard let day = DateSerial.serial(year: parts.year ?? 1900, month: parts.month ?? 1, day: parts.day ?? 1) else {
			return 0
		}
		let seconds = Double((parts.hour ?? 0) * 3600 + (parts.minute ?? 0) * 60 + (parts.second ?? 0)) + Double(parts.nanosecond ?? 0) / 1e9
		return Double(day) + seconds / 86400
	}
}
