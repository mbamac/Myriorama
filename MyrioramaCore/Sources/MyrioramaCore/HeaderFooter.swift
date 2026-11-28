// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation

/// Text of a printed header or footer: lines of three parts (left, center,
/// right), each a run of differently formatted pieces. Codes in braces
/// insert page numbers and names or change the alignment and font of the
/// text after them, also on the following lines.
public enum HeaderFooter {
	/// The font of a piece; an empty family is the system font.
	public struct Font: Hashable, Sendable {
		public static let sizeRange = 4...96
		public static let standard = Font(family: "", size: 10)

		public var family: String
		public var size: Double
		public var bold = false
		public var italic = false
		public var underline = false

		public init(family: String, size: Double, bold: Bool = false, italic: Bool = false, underline: Bool = false) {
			self.family = family
			self.size = size
			self.bold = bold
			self.italic = italic
			self.underline = underline
		}
	}

	public struct Run: Hashable, Sendable {
		public var text: String
		public var font: Font

		public init(text: String, font: Font) {
			self.text = text
			self.font = font
		}
	}

	public enum Alignment: Sendable {
		case left
		case center
		case right
	}

	public struct Line: Hashable, Sendable {
		public var left: [Run] = []
		public var center: [Run] = []
		public var right: [Run] = []

		public init(left: [Run] = [], center: [Run] = [], right: [Run] = []) {
			self.left = left
			self.center = center
			self.right = right
		}

		/// The tallest font of the line; the default one when it is empty.
		public var size: Double {
			(left + center + right).map(\.font.size).max() ?? Font.standard.size
		}

		public var text: (left: String, center: String, right: String) {
			(left.map(\.text).joined(), center.map(\.text).joined(), right.map(\.text).joined())
		}

		public var isEmpty: Bool {
			(left + center + right).allSatisfy(\.text.isEmpty)
		}

		mutating func append(_ text: String, font: Font, at alignment: Alignment) {
			switch alignment {
			case .left: Self.append(text, font: font, to: &left)
			case .center: Self.append(text, font: font, to: &center)
			case .right: Self.append(text, font: font, to: &right)
			}
		}

		private static func append(_ text: String, font: Font, to runs: inout [Run]) {
			if runs.last?.font == font {
				runs[runs.count - 1].text += text
			} else {
				runs.append(Run(text: text, font: font))
			}
		}
	}

	/// What the codes stand for on one page.
	public struct Context: Sendable {
		/// Number of the page as printed, from the first page number.
		public var pageNumber: Int
		public var pageCount: Int
		public var date: Date
		/// Empty in a presentation.
		public var viewName: String
		/// The worksheet or the presentation.
		public var partName: String
		public var modelName: String
		/// Empty for a model never saved.
		public var filePath: String
		public var locale: Locale
		public var timeZone: TimeZone

		public init(pageNumber: Int, pageCount: Int, date: Date, viewName: String, partName: String, modelName: String, filePath: String, locale: Locale, timeZone: TimeZone = .current) {
			self.pageNumber = pageNumber
			self.pageCount = pageCount
			self.date = date
			self.viewName = viewName
			self.partName = partName
			self.modelName = modelName
			self.filePath = filePath
			self.locale = locale
			self.timeZone = timeZone
		}
	}

	/// The lines of `text` on a page; none when no line has text.
	public static func lines(_ text: String, context: Context) -> [Line] {
		var lines = [Line()]
		var alignment = Alignment.left
		var font = Font.standard
		let characters = Array(text)
		var index = 0
		func put(_ text: String) {
			for (offset, part) in text.split(separator: "\n", omittingEmptySubsequences: false).enumerated() {
				if offset > 0 {
					lines.append(Line())
				}
				if !part.isEmpty {
					lines[lines.count - 1].append(String(part), font: font, at: alignment)
				}
			}
		}
		while index < characters.count {
			let character = characters[index]
			guard character == "{" else {
				put(String(character))
				index += 1
				continue
			}
			if index + 1 < characters.count, characters[index + 1] == "{" {
				put("{")
				index += 2
				continue
			}
			// A code ends at the next brace on the same line; without one
			// the brace is plain text.
			guard let end = characters[(index + 1)...].firstIndex(where: { $0 == "}" || $0 == "\n" }), characters[end] == "}" else {
				put("{")
				index += 1
				continue
			}
			let code = String(characters[(index + 1)..<end])
			index = end + 1
			switch code {
			case "#": put(String(context.pageNumber))
			case "P": put(String(context.pageCount))
			case "D": put(context.date.formatted(Date.FormatStyle(date: .numeric, time: .omitted, locale: context.locale, timeZone: context.timeZone)))
			case "T": put(context.date.formatted(Date.FormatStyle(date: .omitted, time: .shortened, locale: context.locale, timeZone: context.timeZone)))
			case "V": put(context.viewName)
			case "W": put(context.partName)
			case "M": put(context.modelName)
			case "N": put(context.filePath)
			case "L": alignment = .left
			case "C": alignment = .center
			case "R": alignment = .right
			default:
				if let changed = fontCode(code, current: font) {
					font = changed
				} else {
					put("{" + code + "}")
				}
			}
		}
		return lines.allSatisfy(\.isEmpty) ? [] : lines
	}

	/// The font after a code `F…`; `nil` when the code is not one.
	static func fontCode(_ code: String, current: Font) -> Font? {
		guard code.first == "F" else {
			return nil
		}
		let arguments = code.dropFirst()
		if arguments.isEmpty {
			return .standard
		}
		// `FB`, `FI`, `FU` without a space.
		if arguments.first != " " {
			return emphasis(String(arguments), on: current)
		}
		var font = current
		var rest = Substring(arguments)
		while true {
			rest = rest.drop { $0 == " " }
			guard let first = rest.first else {
				return font
			}
			if first == "\"" {
				let name = rest.dropFirst()
				guard let close = name.firstIndex(of: "\"") else {
					return nil
				}
				font.family = String(name[..<close])
				rest = name[name.index(after: close)...]
				continue
			}
			let token = rest.prefix { $0 != " " }
			rest = rest.dropFirst(token.count)
			if let size = Int(token) {
				guard Font.sizeRange.contains(size) else {
					return nil
				}
				font.size = Double(size)
			} else if let changed = emphasis(String(token), on: font) {
				font = changed
			} else {
				return nil
			}
		}
	}

	private static func emphasis(_ letters: String, on font: Font) -> Font? {
		var font = font
		for letter in letters {
			switch letter {
			case "B": font.bold = true
			case "I": font.italic = true
			case "U": font.underline = true
			default: return nil
			}
		}
		return letters.isEmpty ? nil : font
	}
}
