// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation

/// What `Export Text…` writes.
public struct TextExportOptions: Equatable, Sendable {
	/// Header lines and the labels of rows.
	public var itemNames: Bool
	/// Values as their cells show them instead of raw values.
	public var formattedValues: Bool
	/// An empty line between blocks (pages and views).
	public var viewSeparator: Bool
	public var delimiter: TextDelimiter

	public init(itemNames: Bool = true, formattedValues: Bool = false, viewSeparator: Bool = false, delimiter: TextDelimiter = .tab) {
		self.itemNames = itemNames
		self.formattedValues = formattedValues
		self.viewSeparator = viewSeparator
		self.delimiter = delimiter
	}
}

/// A view to export with the worksheet it belongs to.
public struct ExportedView: Sendable {
	public var worksheet: Worksheet
	public var view: SheetView

	public init(worksheet: Worksheet, view: SheetView) {
		self.worksheet = worksheet
		self.view = view
	}
}

public enum TextExport {
	/// The suggested extension of an exported file.
	public static func pathExtension(for delimiter: TextDelimiter) -> String {
		switch delimiter {
		case .tab: "tsv"
		case .comma: "csv"
		default: "txt"
		}
	}

	/// Delimited text of the views' values as their grids show them: hidden
	/// items left out, collapsed groups as their summary. Each page of a
	/// view is a block of rows; the column headers stand once, before the
	/// first block of each view. Every line ends with a line feed. `value`
	/// gives a cell's value, results of formulas included.
	public static func text(of views: [ExportedView], options: TextExportOptions, locale: Locale, value: (Worksheet, CellKey) -> CellValue?) -> String {
		let writer = Writer(options: options, locale: locale)
		var blocks: [[String]] = []
		for exported in views {
			blocks += writer.blocks(of: exported, value: value)
		}
		var lines: [String] = []
		for (index, block) in blocks.enumerated() {
			if index > 0, options.viewSeparator {
				lines.append("")
			}
			lines += block
		}
		return lines.map { $0 + "\n" }.joined()
	}

	private struct Writer {
		let options: TextExportOptions
		let recognizer: EntryRecognizer
		let formatter: ValueFormatter
		let separator: String

		init(options: TextExportOptions, locale: Locale) {
			self.options = options
			recognizer = EntryRecognizer(locale: locale)
			formatter = ValueFormatter(locale: locale)
			separator = String(options.delimiter.character)
		}

		/// One block per page, the first with the headers.
		func blocks(of exported: ExportedView, value: (Worksheet, CellKey) -> CellValue?) -> [[String]] {
			let worksheet = exported.worksheet
			let layout = ViewLayout(worksheet: worksheet, view: exported.view)
			let resolver = options.formattedValues ? StyleResolver(set: worksheet.styleSet(for: exported.view), worksheet: worksheet) : nil
			let labels = Labels(worksheet: worksheet)
			var pages: [[ItemID]] = [[]]
			for choices in layout.pageChoices {
				pages = pages.flatMap { prefix in choices.map { prefix + [$0] } }
			}
			var blocks: [[String]] = []
			for (pageIndex, page) in pages.enumerated() {
				var lines: [String] = []
				if pageIndex == 0, options.itemNames {
					lines += header(layout: layout, worksheet: worksheet, labels: labels)
				}
				for row in layout.rows.indices {
					var fields: [String] = []
					if options.itemNames {
						fields += layout.rows[row].map { quoted(labels.label($0), force: false) }
					}
					for column in layout.columns.indices {
						let key = layout.cellKey(row: row, column: column, pages: page)
						fields.append(field(value(worksheet, key), format: resolver?.style(for: key).format))
					}
					lines.append(fields.joined(separator: separator))
				}
				blocks.append(lines)
			}
			return blocks
		}

		/// One line per column category, outermost first; the fields before
		/// the columns hold the row categories' names on the last line.
		private func header(layout: ViewLayout, worksheet: Worksheet, labels: Labels) -> [String] {
			let rowNames = layout.rowCategories.map { quoted(worksheet.category($0)?.name ?? "", force: false) }
			let blank = Array(repeating: "", count: rowNames.count)
			if layout.columnCategories.isEmpty {
				return rowNames.isEmpty ? [] : [(rowNames + [""]).joined(separator: separator)]
			}
			let last = layout.columnCategories.count - 1
			return layout.columnCategories.indices.map { level in
				let names = layout.columns.map { quoted(labels.label($0[level]), force: false) }
				return ((level == last ? rowNames : blank) + names).joined(separator: separator)
			}
		}

		/// A value as a field: raw (numbers in the region's notation, with
		/// all their digits) or as the cell shows it in `format`.
		private func field(_ value: CellValue?, format: NumberFormat?) -> String {
			switch value {
			case nil, .blank:
				// Between spaces an empty field would vanish: runs of spaces
				// read as one separator.
				return options.delimiter == .space ? "\"\"" : ""
			case .error:
				return CellEntry.errorText
			case .na:
				return CellEntry.naText
			case .number(let number):
				let text = options.formattedValues ? formatter.text(for: number, format: format ?? .general) : Clipboard.plainText(of: .number(number), locale: recognizer.locale)
				return quoted(text, force: false)
			case .text(let text):
				// Raw text that would be read back as something else keeps
				// its type through quotation marks.
				let force = !options.formattedValues && recognizer.recognize(text).value != .text(text)
				return quoted(text, force: force)
			}
		}

		/// The field in quotation marks, doubled inside, when it holds the
		/// delimiter, a quotation mark, a line break or blanks at its ends,
		/// which reading would take for structure or drop.
		private func quoted(_ text: String, force: Bool) -> String {
			let delimiter = options.delimiter.character
			let needs = force
				|| text.contains { $0 == delimiter || $0 == "\"" || $0.isNewline }
				|| text.first.map { $0 == " " || $0 == "\t" } == true
				|| text.last.map { $0 == " " || $0 == "\t" } == true
			guard needs else {
				return text
			}
			return "\"" + text.replacingOccurrences(of: "\"", with: "\"\"") + "\""
		}
	}

	/// Names of items with the groups around them: `Group.Item`, outermost
	/// group first.
	private struct Labels {
		private var byItem: [ItemID: String] = [:]

		init(worksheet: Worksheet) {
			for category in worksheet.categories {
				let groupNames = Dictionary(uniqueKeysWithValues: category.groups.map { ($0.id, $0.name) })
				let chains = category.groupChains()
				for item in category.items {
					let path = (chains[item.id] ?? []).compactMap { groupNames[$0] } + [item.name]
					byItem[item.id] = path.joined(separator: ".")
				}
			}
		}

		func label(_ item: ItemID) -> String {
			byItem[item] ?? ""
		}
	}
}
