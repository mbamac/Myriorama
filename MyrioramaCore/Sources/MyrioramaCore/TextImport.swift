// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import CoreFoundation
import Foundation

/// What separates the fields of a record in a text file.
public enum TextDelimiter: Hashable, Sendable {
	case tab
	case comma
	case semicolon
	/// Runs of spaces are one separator.
	case space
	case other(Character)

	public var character: Character {
		switch self {
		case .tab: "\t"
		case .comma: ","
		case .semicolon: ";"
		case .space: " "
		case .other(let character): character
		}
	}

	/// Whether `text` can be the character of `Other`: exactly one
	/// character, not a quotation mark nor a line break.
	public static func isValidOther(_ text: String) -> Bool {
		guard text.count == 1, let character = text.first, character.unicodeScalars.count == 1 else {
			return false
		}
		return character != "\"" && !character.isNewline
	}

	/// The delimiter a file's name suggests: comma for `.csv`, tab for
	/// `.tsv`; `nil` for other names.
	public static func suggested(forPathExtension pathExtension: String) -> TextDelimiter? {
		switch pathExtension.lowercased() {
		case "csv": .comma
		case "tsv": .tab
		default: nil
		}
	}
}

/// How the bytes of a text file are read.
public enum TextEncoding: String, CaseIterable, Sendable {
	/// A byte order mark decides; otherwise UTF-8 when the bytes are valid
	/// UTF-8, otherwise Windows Latin 1.
	case automatic
	case utf8
	/// Little-endian without a byte order mark.
	case utf16
	case windowsLatin1
	case isoLatin1
	case macRoman
	case dosLatin1
	case dosLatinUS

	var stringEncoding: String.Encoding {
		switch self {
		case .automatic, .utf8: .utf8
		case .utf16: .utf16LittleEndian
		case .windowsLatin1: .windowsCP1252
		case .isoLatin1: .isoLatin1
		case .macRoman: .macOSRoman
		case .dosLatin1: Self.foundationEncoding(CFStringEncodings.dosLatin1)
		case .dosLatinUS: Self.foundationEncoding(CFStringEncodings.dosLatinUS)
		}
	}

	private static func foundationEncoding(_ encoding: CFStringEncodings) -> String.Encoding {
		String.Encoding(rawValue: CFStringConvertEncodingToNSStringEncoding(CFStringEncoding(encoding.rawValue)))
	}
}

/// The bytes do not form text in the chosen encoding.
public struct TextDecodingError: Error, Equatable, Sendable {}

/// One field of a record: its text and whether it stood in quotation
/// marks, which keeps it text as it is.
public struct TextFileField: Equatable, Sendable {
	public var text: String
	public var quoted: Bool

	public init(_ text: String, quoted: Bool = false) {
		self.text = text
		self.quoted = quoted
	}
}

/// Reading delimited text files.
public enum TextFile {
	/// The text of a file's bytes and the encoding that read them (for
	/// `automatic`, the one it chose).
	public static func decode(_ data: Data, encoding: TextEncoding) throws(TextDecodingError) -> (text: String, encoding: TextEncoding) {
		let bytes = [UInt8](data)
		switch encoding {
		case .automatic:
			if bytes.starts(with: [0xEF, 0xBB, 0xBF]) {
				return try decode(Data(bytes.dropFirst(3)), encoding: .utf8)
			}
			if bytes.starts(with: [0xFF, 0xFE]) {
				return try (utf16(Data(bytes.dropFirst(2)), .utf16LittleEndian), .utf16)
			}
			if bytes.starts(with: [0xFE, 0xFF]) {
				return try (utf16(Data(bytes.dropFirst(2)), .utf16BigEndian), .utf16)
			}
			if let text = String(data: data, encoding: .utf8) {
				return (text, .utf8)
			}
			return (singleByte(bytes, .windowsLatin1), .windowsLatin1)
		case .utf8:
			let body = bytes.starts(with: [0xEF, 0xBB, 0xBF]) ? Data(bytes.dropFirst(3)) : data
			guard let text = String(data: body, encoding: .utf8) else {
				throw TextDecodingError()
			}
			return (text, .utf8)
		case .utf16:
			if bytes.starts(with: [0xFE, 0xFF]) {
				return try (utf16(Data(bytes.dropFirst(2)), .utf16BigEndian), .utf16)
			}
			let body = bytes.starts(with: [0xFF, 0xFE]) ? Data(bytes.dropFirst(2)) : data
			return try (utf16(body, .utf16LittleEndian), .utf16)
		default:
			return (singleByte(bytes, encoding), encoding)
		}
	}

	private static func utf16(_ data: Data, _ encoding: String.Encoding) throws(TextDecodingError) -> String {
		guard data.count % 2 == 0, let text = String(data: data, encoding: encoding) else {
			throw TextDecodingError()
		}
		return text
	}

	/// Single-byte encodings never fail: a byte the encoding leaves
	/// undefined becomes the replacement character.
	private static func singleByte(_ bytes: [UInt8], _ encoding: TextEncoding) -> String {
		if let text = String(data: Data(bytes), encoding: encoding.stringEncoding) {
			return text
		}
		return String(bytes.map { byte in
			String(data: Data([byte]), encoding: encoding.stringEncoding).flatMap(\.first) ?? "\u{FFFD}"
		})
	}

	/// Records of delimited text, all as long as the longest. Records end
	/// with CRLF, LF or CR; a final line break ends the last record and
	/// blank lines are skipped. A field starting with a quotation mark runs
	/// to the matching one and may hold delimiters, line breaks and doubled
	/// quotation marks; other fields lose their surrounding blanks. With
	/// `space`, runs of spaces are one separator and spaces around a record
	/// are ignored.
	public static func records(of text: String, delimiter: TextDelimiter) -> [[TextFileField]] {
		let separator = delimiter.character.unicodeScalars.first!
		let collapses = delimiter == .space
		func isBlank(_ scalar: Unicode.Scalar) -> Bool {
			(scalar == " " || scalar == "\t") && scalar != separator
		}
		var records: [[TextFileField]] = []
		var record: [TextFileField] = []
		var field = String.UnicodeScalarView()
		var started = false
		var quoted = false
		var inQuotes = false
		// Blanks met after the content, dropped unless more content follows.
		var blanks = String.UnicodeScalarView()
		// The record holds a separator, so an empty field may follow.
		var afterSeparator = false

		func endField() {
			record.append(TextFileField(String(field), quoted: quoted))
			field = String.UnicodeScalarView()
			blanks = String.UnicodeScalarView()
			started = false
			quoted = false
		}
		func endRecord() {
			if started || quoted {
				endField()
			} else if afterSeparator && !collapses {
				endField()
			}
			if !record.isEmpty {
				records.append(record)
			}
			record = []
			afterSeparator = false
		}

		let scalars = Array(text.unicodeScalars)
		var index = 0
		while index < scalars.count {
			let scalar = scalars[index]
			index += 1
			if inQuotes {
				if scalar == "\"" {
					if index < scalars.count, scalars[index] == "\"" {
						field.append("\"")
						index += 1
					} else {
						inQuotes = false
					}
				} else if scalar == "\r" {
					if index < scalars.count, scalars[index] == "\n" {
						index += 1
					}
					field.append("\n")
				} else {
					field.append(scalar)
				}
				continue
			}
			switch scalar {
			case "\r", "\n":
				if scalar == "\r", index < scalars.count, scalars[index] == "\n" {
					index += 1
				}
				endRecord()
			case separator:
				if collapses && !started && !quoted {
					continue
				}
				endField()
				afterSeparator = true
			case "\"" where !started && !quoted:
				started = true
				quoted = true
				inQuotes = true
			default:
				if isBlank(scalar) {
					if started || quoted {
						blanks.append(scalar)
					}
					continue
				}
				// Text after a closing quotation mark joins the field;
				// blanks around it do not.
				if !quoted {
					field.append(contentsOf: blanks)
				}
				blanks = String.UnicodeScalarView()
				field.append(scalar)
				started = true
			}
		}
		endRecord()
		let width = records.map(\.count).max() ?? 0
		return records.map { $0 + Array(repeating: TextFileField(""), count: width - $0.count) }
	}
}

// MARK: Building a worksheet

/// Whether the first record and the first field of each record name the
/// items.
public struct TextImportOptions: Equatable, Sendable {
	public var firstRowNames: Bool
	public var firstColumnNames: Bool

	public init(firstRowNames: Bool = false, firstColumnNames: Bool = false) {
		self.firstRowNames = firstRowNames
		self.firstColumnNames = firstColumnNames
	}
}

/// A worksheet made from a text file.
public struct ImportedWorksheet: Sendable {
	public var worksheet: Worksheet
	/// Some names from the file were taken and got a number.
	public var renamedItems: Bool
}

public enum TextImport {
	/// Rows of the preview.
	public static let previewRows = 10

	/// Options suggested by the file: names from the first record when its
	/// fields are text (the corner field may be empty) and the second record
	/// holds a number; names from
	/// the first field when at least two data records start with text.
	public static func suggestedOptions(for records: [[TextFileField]], recognizer: EntryRecognizer) -> TextImportOptions {
		func isNumber(_ field: TextFileField) -> Bool {
			guard !field.quoted, case .number = recognizer.recognize(field.text).value else {
				return false
			}
			return true
		}
		func isName(_ field: TextFileField) -> Bool {
			!field.text.trimmingCharacters(in: .whitespaces).isEmpty && !isNumber(field)
		}
		func isNameOrEmpty(_ field: TextFileField) -> Bool {
			field.text.trimmingCharacters(in: .whitespaces).isEmpty || isName(field)
		}
		var options = TextImportOptions()
		if records.count >= 2, !records[0].isEmpty, isNameOrEmpty(records[0][0]), records[0].dropFirst().allSatisfy(isName), records[1].contains(where: isNumber) {
			options.firstRowNames = true
		}
		let data = options.firstRowNames ? records.dropFirst() : records[...]
		if data.count >= 2, data.allSatisfy({ $0.first.map(isName) ?? false }) {
			options.firstColumnNames = true
		}
		return options
	}

	/// A worksheet of the records: each record an item of `Category A` in the
	/// rows, each field an item of `Category B` in the columns. Quoted fields
	/// are text as they are; others are read as typed, with the format
	/// their entry suggests.
	public static func worksheet(from records: [[TextFileField]], options: TextImportOptions, name: String, recognizer: EntryRecognizer, font: FontSpec = .standard) -> ImportedWorksheet {
		let data = options.firstRowNames ? Array(records.dropFirst()) : records
		let width = records.map(\.count).max() ?? 0
		let firstValueColumn = options.firstColumnNames ? 1 : 0
		let rowCount = max(data.count, 1)
		let columnCount = max(width - firstValueColumn, 1)

		let rowLetter = Names.letter(at: 0)
		let columnLetter = Names.letter(at: 1)
		var taken = [Names.defaultCategoryName(letter: rowLetter), Names.defaultCategoryName(letter: columnLetter)]
		var renamed = false
		func uniqueName(_ field: TextFileField?, letter: String, number: Int) -> String {
			var base = field.map { text in
				String(text.text.map { $0.isNewline ? " " : $0 }).trimmingCharacters(in: .whitespaces)
			} ?? ""
			if base.isEmpty {
				base = Names.defaultItemName(letter: letter, number: number)
			}
			var name = base
			var suffix = 2
			while taken.contains(where: { Names.same($0, name) }) {
				name = base + " \(suffix)"
				suffix += 1
			}
			if name != base {
				renamed = true
			}
			taken.append(name)
			return name
		}
		let rowItems = (0..<rowCount).map { row in
			let field = options.firstColumnNames && row < data.count ? data[row].first : nil
			return Item(name: uniqueName(field, letter: rowLetter, number: row + 1))
		}
		let columnItems = (0..<columnCount).map { column in
			let index = column + firstValueColumn
			let field = options.firstRowNames && index < records[0].count ? records[0][index] : nil
			return Item(name: uniqueName(field, letter: columnLetter, number: column + 1))
		}
		let rows = ItemCategory(name: taken[0], letter: rowLetter, nextNumber: rowCount + 1, items: rowItems)
		let columns = ItemCategory(name: taken[1], letter: columnLetter, nextNumber: columnCount + 1, items: columnItems)

		var cells = CellStore()
		var formatOrder: [NumberFormat] = []
		var keysByFormat: [NumberFormat: [CellKey]] = [:]
		for (row, record) in data.enumerated() {
			for column in 0..<columnCount {
				let index = column + firstValueColumn
				guard index < record.count else {
					continue
				}
				let field = record[index]
				let key = CellKey([rowItems[row].id, columnItems[column].id])
				if field.quoted {
					if !field.text.isEmpty {
						cells[key] = .text(field.text)
					}
					continue
				}
				let entry = recognizer.recognize(field.text)
				guard let value = entry.value else {
					continue
				}
				cells[key] = value
				if let format = entry.format {
					if keysByFormat[format] == nil {
						formatOrder.append(format)
					}
					keysByFormat[format, default: []].append(key)
				}
			}
		}
		let view = SheetView(
			name: Names.defaultViewName(number: 1),
			rows: [rows.id],
			columns: [columns.id],
			selection: .cell(CellKey([rowItems[0].id, columnItems[0].id]))
		)
		var worksheet = Worksheet(name: name, categories: [rows, columns], formulas: [Formula(text: "")], cells: cells, views: [view], styles: StyleSet(font: font))
		for format in formatOrder {
			if let edit = worksheet.styling(cells: keysByFormat[format]!, in: view, with: Style(format: format)) {
				worksheet.apply(edit)
			}
		}
		return ImportedWorksheet(worksheet: worksheet, renamedItems: renamed)
	}
}

extension Model {
	/// The name of a worksheet added now: `Worksheet<n>` with the first free
	/// number from the count of worksheets on.
	public var addedWorksheetName: String {
		var number = worksheets.count + 1
		while partNameTaken(Names.defaultWorksheetName(number: number)) {
			number += 1
		}
		return Names.defaultWorksheetName(number: number)
	}
}
