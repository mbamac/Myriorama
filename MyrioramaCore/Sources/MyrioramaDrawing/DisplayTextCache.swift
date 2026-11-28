// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import CoreGraphics
import Foundation
import MyrioramaCore

/// Texts of numbers in their formats, kept between frames: formatting a
/// number costs more than drawing it.
public final class DisplayTextCache {
	private struct Key: Hashable {
		var bits: UInt64
		var format: NumberFormat
		var maxCharacters: Int
	}

	private var locale: Locale?
	private var formatter: ValueFormatter?
	private var numbers: [Key: String] = [:]
	private var digitWidths: [Double: CGFloat] = [:]
	private static let limit = 20_000

	public init() {}

	/// Text of a value that is not a number.
	public func text(for value: CellValue, locale: Locale) -> String {
		CellEntry.displayText(for: value, locale: locale)
	}

	/// Text of a number in a format; the General format fits it into
	/// `maxCharacters` digit widths.
	public func text(for number: Double, format: NumberFormat, locale: Locale, maxCharacters: Int) -> String {
		if locale != self.locale || numbers.count > Self.limit {
			self.locale = locale
			formatter = ValueFormatter(locale: locale)
			numbers.removeAll(keepingCapacity: true)
		}
		let key = Key(bits: number.bitPattern, format: format, maxCharacters: format == .general ? maxCharacters : 0)
		if let text = numbers[key] {
			return text
		}
		let text = formatter!.text(for: number, format: format) { $0.count <= max(maxCharacters, 1) || format != .general }
		numbers[key] = text
		return text
	}

	/// Width of a digit in a font size, measured once.
	public func digitWidth(fontSize: CGFloat, bold: Bool, measure: () -> CGFloat) -> CGFloat {
		let key = Double(fontSize) * (bold ? -1 : 1)
		if let width = digitWidths[key] {
			return width
		}
		let width = measure()
		digitWidths[key] = width
		return width
	}
}
