// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation

extension Evaluation {
	/// Text functions; character positions count from 0.
	func string(_ function: BuiltinFunction, _ arguments: [FormulaExpression]) -> CalcValue {
		switch function {
		case .n, .s:
			let first = range(arguments[0]).first ?? .blank
			if let special = FormulaEvaluator.special([first]) {
				return special
			}
			switch (function, first) {
			case (.n, .number(let number)):
				return .number(number)
			case (.n, _):
				return .number(0)
			case (_, .text(let text)):
				return .text(text)
			default:
				return .text("")
			}
		case .value:
			return compute(arguments) { arguments throws(CalcFailure) in
				guard let number = Self.number(from: try arguments.text(0), locale: context.environment.locale) else {
					throw .error
				}
				return .number(number)
			}
		default:
			return compute(arguments) { arguments throws(CalcFailure) in
				try Self.string(function, arguments)
			}
		}
	}

	private static func string(_ function: BuiltinFunction, _ arguments: Arguments) throws(CalcFailure) -> CalcValue {
		switch function {
		case .char:
			let code = arguments.integer(0)
			guard code >= 1, code <= 0x10FFFF, let scalar = Unicode.Scalar(UInt32(code)) else {
				throw .error
			}
			return .text(String(Character(scalar)))
		case .code:
			guard let scalar = try arguments.text(0).unicodeScalars.first else {
				throw .error
			}
			return .number(Double(scalar.value))
		case .exact:
			return .number(try arguments.text(0) == arguments.text(1) ? 1 : 0)
		case .find:
			let search = Array(try arguments.text(0))
			let lookup = Array(try arguments.text(1))
			let start = arguments.integer(2)
			guard start >= 0, start <= Double(lookup.count), !search.isEmpty else {
				throw .error
			}
			var position = Int(start)
			while position + search.count <= lookup.count {
				if Array(lookup[position..<position + search.count]) == search {
					return .number(Double(position))
				}
				position += 1
			}
			throw .error
		case .left, .right:
			let text = Array(try arguments.text(0))
			let n = arguments.integer(1)
			guard n >= 0 else {
				throw .error
			}
			let length = min(Int(min(n, Double(text.count))), text.count)
			return .text(String(function == .left ? text.prefix(length) : text.suffix(length)))
		case .length:
			return .number(Double(try arguments.text(0).count))
		case .lower:
			return .text(try arguments.text(0).lowercased())
		case .upper:
			return .text(try arguments.text(0).uppercased())
		case .proper:
			// A letter after anything but a letter starts a word.
			var result = ""
			var inWord = false
			for character in try arguments.text(0) {
				result += inWord ? character.lowercased() : character.uppercased()
				inWord = character.isLetter
			}
			return .text(result)
		case .mid:
			let text = Array(try arguments.text(0))
			let start = arguments.integer(1)
			let n = arguments.integer(2)
			guard start >= 0, n >= 0 else {
				throw .error
			}
			guard start < Double(text.count) else {
				return .text("")
			}
			let from = Int(start)
			let to = min(text.count, from + Int(min(n, Double(text.count))))
			return .text(String(text[from..<to]))
		case .repeat:
			let n = arguments.integer(1)
			guard n >= 0, n < 1e6 else {
				throw .error
			}
			return .text(String(repeating: try arguments.text(0), count: Int(n)))
		case .replace:
			var text = Array(try arguments.text(0))
			let start = arguments.integer(1)
			let n = arguments.integer(2)
			let new = try arguments.text(3)
			guard start >= 0, n >= 0 else {
				throw .error
			}
			let from = Int(min(start, Double(text.count)))
			let to = min(text.count, from + Int(min(n, Double(text.count))))
			text.replaceSubrange(from..<to, with: Array(new))
			return .text(String(text))
		case .string:
			let places = arguments.integer(1)
			guard places >= 0, places <= 15 else {
				throw .error
			}
			return .text(String(format: "%.\(Int(places))f", locale: Locale(identifier: "en_US_POSIX"), arguments.number(0)))
		case .trim:
			let words = try arguments.text(0).split(separator: " ", omittingEmptySubsequences: true)
			return .text(words.joined(separator: " "))
		default:
			throw .error
		}
	}

	/// A number written as text: `456.7`, `4.567E2`, `45 7/8`, `$32.85`,
	/// `85%`; an empty text is 0.
	static func number(from text: String, locale: Locale) -> Double? {
		let trimmed = text.trimmingCharacters(in: .whitespaces)
		if trimmed.isEmpty {
			return 0
		}
		if let match = trimmed.wholeMatch(of: #/([+-]?)(?:(\d+) +)?(\d+)/(\d+)/#) {
			guard let numerator = Double(match.3), let denominator = Double(match.4), denominator != 0 else {
				return nil
			}
			let whole = match.2.flatMap { Double($0) } ?? 0
			let value = whole + numerator / denominator
			return match.1 == "-" ? -value : value
		}
		// A space may group digits but may not stand between a symbol and the number.
		if trimmed.contains(#/\d\s+[^\d\s]|[^\d\s]\s+\d/#) {
			return nil
		}
		return EntryRecognizer(locale: locale).number(trimmed)?.0
	}
}
