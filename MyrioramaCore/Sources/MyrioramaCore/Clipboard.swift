// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation

/// A cell value as the clipboard stores it.
public struct ClipValue: Codable, Equatable, Sendable {
	public var value: CellValue

	public init(_ value: CellValue) {
		self.value = value
	}

	private enum CodingKeys: String, CodingKey {
		case number, text, special
	}

	public init(from decoder: any Decoder) throws {
		let container = try decoder.container(keyedBy: CodingKeys.self)
		if let number = try container.decodeIfPresent(Double.self, forKey: .number) {
			value = .number(number)
		} else if let text = try container.decodeIfPresent(String.self, forKey: .text) {
			value = .text(text)
		} else {
			switch try container.decode(String.self, forKey: .special) {
			case "error": value = .error
			case "na": value = .na
			default: value = .blank
			}
		}
	}

	public func encode(to encoder: any Encoder) throws {
		var container = encoder.container(keyedBy: CodingKeys.self)
		switch value {
		case .number(let number): try container.encode(number, forKey: .number)
		case .text(let text): try container.encode(text, forKey: .text)
		case .error: try container.encode("error", forKey: .special)
		case .na: try container.encode("na", forKey: .special)
		case .blank: try container.encode("blank", forKey: .special)
		}
	}
}

/// Cells copied as a rectangle of one page: values and, from the program
/// itself, the styles they showed.
public struct CellBlock: Codable, Equatable, Sendable {
	/// Rows of values, `nil` for an empty cell; all rows equally long.
	public var values: [[ClipValue?]]
	/// Styles of the cells in the same shape; `nil` for text from other
	/// programs.
	public var styles: [[Style]]?

	public init(values: [[ClipValue?]], styles: [[Style]]? = nil) {
		self.values = values
		self.styles = styles
	}

	public var rowCount: Int {
		values.count
	}

	public var columnCount: Int {
		values.first?.count ?? 0
	}

	/// Rows become columns.
	public func transposed() -> CellBlock {
		func flip<T>(_ rows: [[T]]) -> [[T]] {
			guard let first = rows.first else {
				return []
			}
			return first.indices.map { column in rows.map { $0[column] } }
		}
		return CellBlock(values: flip(values), styles: styles.map(flip))
	}
}

/// One copied cell of an item: the items of the other categories, by
/// identity and by position, so the cell finds its place in the same
/// category and in another one.
public struct ClipCell: Codable, Equatable, Sendable {
	public var others: [ItemID]
	public var positions: [Int]
	public var value: ClipValue
	/// The fields of the cell's style other than the defaults.
	public var style: Style?
}

/// The styles of a copied item's names (by area) and its sizes.
public struct ItemClipStyle: Codable, Equatable, Sendable {
	public var names: [Arrangement.Area: Style]
	public var width: Double?
	public var height: Double?

	public init(names: [Arrangement.Area: Style] = [:], width: Double? = nil, height: Double? = nil) {
		self.names = names
		self.width = width
		self.height = height
	}
}

/// Items copied or cut with their cells.
public struct ItemClip: Codable, Equatable, Sendable {
	public var worksheet: WorksheetID
	public var category: CategoryID
	/// Names and identities in structural order.
	public var items: [Item]
	/// Cells of each item, in the order of `items`.
	public var cells: [[ClipCell]]
	/// Item counts of the other categories where the items came from, in
	/// the worksheet's category order.
	public var otherCounts: [Int]
	/// Styles of each item, in the order of `items`.
	public var styles: [ItemClipStyle]
	/// Cut items left the worksheet; pasted back into it they keep their
	/// identity.
	public var isCut: Bool
}

extension ItemClip {
	/// New items named by lines of text, without cells.
	public static func named(_ names: [String]) -> ItemClip {
		ItemClip(worksheet: WorksheetID(), category: CategoryID(), items: names.map { Item(name: $0) }, cells: names.map { _ in [] }, otherCounts: [], styles: [], isCut: false)
	}
}

/// What the program puts on the clipboard.
public enum ClipContent: Codable, Equatable, Sendable {
	case cells(CellBlock)
	case items(ItemClip)
	/// Item names of a names-only selection.
	case names([String])
	/// Texts of formula lines.
	case formulas([String])
}

/// The program's own clipboard type and the tab-separated text offered to
/// other programs.
public enum Clipboard {
	public static let typeIdentifier = "org.bartosiak.Myriorama.clip"

	public static func encode(_ content: ClipContent) throws -> Data {
		try JSONEncoder().encode(content)
	}

	public static func decode(_ data: Data) -> ClipContent? {
		try? JSONDecoder().decode(ClipContent.self, from: data)
	}

	/// Tab-separated text of a block: numbers as typed in the region, with
	/// all their digits; a field with a tab, a line break or a quotation mark
	/// goes in quotation marks, doubled inside.
	public static func text(of block: CellBlock, locale: Locale) -> String {
		block.values.map { row in
			row.map { cell in
				guard let cell else {
					return ""
				}
				let text = plainText(of: cell.value, locale: locale)
				return quoted(text)
			}.joined(separator: "\t")
		}.joined(separator: "\n")
	}

	/// A value as other programs read it: numbers as typed in the region,
	/// with all their digits; text as it is; Error and NA as they show.
	public static func plainText(of value: CellValue, locale: Locale) -> String {
		switch value {
		case .blank: ""
		case .text(let text): text
		case .error: CellEntry.errorText
		case .na: CellEntry.naText
		case .number: CellEntry.editingText(for: value, locale: locale)
		}
	}

	/// One field per line.
	public static func text(lines: [String]) -> String {
		lines.map(quoted).joined(separator: "\n")
	}

	private static func quoted(_ text: String) -> String {
		guard text.contains(where: { $0 == "\t" || $0 == "\n" || $0 == "\r" || $0 == "\"" }) else {
			return text
		}
		return "\"" + text.replacingOccurrences(of: "\"", with: "\"\"") + "\""
	}

	/// Rows of fields of tab-separated text; quoted fields may hold tabs,
	/// line breaks and doubled quotation marks. A final line break ends the
	/// last row instead of starting an empty one; short rows are filled with
	/// empty fields.
	public static func fields(of text: String) -> [[String]] {
		var rows: [[String]] = []
		var row: [String] = []
		var field = ""
		var quoted = false
		var atFieldStart = true
		var characters = Array(text.replacingOccurrences(of: "\r\n", with: "\n"))[...]
		while let character = characters.popFirst() {
			if quoted {
				if character == "\"" {
					if characters.first == "\"" {
						characters.removeFirst()
						field.append("\"")
					} else {
						quoted = false
					}
				} else {
					field.append(character)
				}
				continue
			}
			switch character {
			case "\"" where atFieldStart:
				quoted = true
				atFieldStart = false
			case "\t":
				row.append(field)
				field = ""
				atFieldStart = true
			case "\n", "\r":
				row.append(field)
				rows.append(row)
				row = []
				field = ""
				atFieldStart = true
			default:
				field.append(character)
				atFieldStart = false
			}
		}
		if !atFieldStart || !row.isEmpty || !field.isEmpty {
			row.append(field)
			rows.append(row)
		}
		let width = rows.map(\.count).max() ?? 0
		return rows.map { $0 + Array(repeating: "", count: width - $0.count) }
	}

	/// A block of text from another program, each field read as if typed
	/// into a cell.
	public static func block(fromText text: String, recognizer: EntryRecognizer) -> CellBlock? {
		let rows = fields(of: text)
		guard !rows.isEmpty, rows[0].count > 0 else {
			return nil
		}
		return CellBlock(values: rows.map { row in
			row.map { field in recognizer.recognize(field).value.map(ClipValue.init) }
		})
	}
}

// MARK: Cells

/// How `Paste Special…` combines pasted values with the cells' own.
public enum PasteOperation: String, CaseIterable, Sendable {
	case replace
	case add
	case subtract
	/// Only cells that show nothing take a value.
	case emptyCellsOnly
}

public struct PasteOptions: Equatable, Sendable {
	public var values: Bool
	public var styles: Bool
	public var operation: PasteOperation
	public var transpose: Bool

	public init(values: Bool = true, styles: Bool = true, operation: PasteOperation = .replace, transpose: Bool = false) {
		self.values = values
		self.styles = styles
		self.operation = operation
		self.transpose = transpose
	}
}

/// Result of pasting cells.
public struct PastedCells: Equatable, Sendable {
	public var edit: WorksheetEdit?
	/// The cells the block covered, row by row.
	public var keys: [CellKey]
	/// Columns of the covered rectangle.
	public var columnCount: Int
	/// Part of the block fell outside the grid.
	public var truncated: Bool
}

extension Worksheet {
	/// The block of cells between two grid corners on the page of `pages`:
	/// shown values (results included) and shown styles.
	public func cellBlock(rows: [Int], columns: [Int], pages: [ItemID], layout: ViewLayout, view: SheetView, value: (CellKey) -> CellValue?) -> CellBlock {
		let resolver = StyleResolver(set: styleSet(for: view), worksheet: self)
		var values: [[ClipValue?]] = []
		var styles: [[Style]] = []
		for row in rows {
			var rowValues: [ClipValue?] = []
			var rowStyles: [Style] = []
			for column in columns {
				let key = layout.cellKey(row: row, column: column, pages: pages)
				rowValues.append(value(key).map(ClipValue.init))
				rowStyles.append(resolver.style(for: key))
			}
			values.append(rowValues)
			styles.append(rowStyles)
		}
		return CellBlock(values: values, styles: styles)
	}

	/// Pastes a block from the grid position of `active` on its page, cut to
	/// the cells of the grid. `shown` gives what a cell shows (its result or
	/// entered value), which `Add`, `Subtract` and `Paste into empty cells
	/// only` combine with.
	public func pasting(_ block: CellBlock, at active: CellKey, layout: ViewLayout, view: SheetView, options: PasteOptions, shown: (CellKey) -> CellValue?) -> PastedCells {
		let block = options.transpose ? block.transposed() : block
		guard let (top, left) = layout.gridPosition(of: active) else {
			return PastedCells(edit: nil, keys: [], columnCount: 0, truncated: true)
		}
		let pages = layout.pageItems(of: active)
		let rowCount = min(block.rowCount, layout.rows.count - top)
		let columnCount = min(block.columnCount, layout.columns.count - left)
		let truncated = rowCount < block.rowCount || columnCount < block.columnCount
		var changes: [CellKey: CellValue?] = [:]
		var keys: [CellKey] = []
		var styleRules: [(key: CellKey, style: Style)] = []
		for row in 0..<max(rowCount, 0) {
			for column in 0..<max(columnCount, 0) {
				let key = layout.cellKey(row: top + row, column: left + column, pages: pages)
				keys.append(key)
				let source = block.values[row][column]?.value
				if options.values, let value = combined(source, with: shown(key), operation: options.operation) {
					changes[key] = value
				}
				if options.styles, let styles = block.styles {
					styleRules.append((key, styles[row][column]))
				}
			}
		}
		var edits: [WorksheetEdit] = []
		if let edit = setCells(changes) {
			edits.append(edit)
		}
		if !styleRules.isEmpty, let edit = settingCellStyles(styleRules, in: view) {
			edits.append(edit)
		}
		return PastedCells(edit: edits.isEmpty ? nil : .sequence(edits), keys: keys, columnCount: max(columnCount, 0), truncated: truncated)
	}

	/// The value a cell gets, or `nil` when it keeps its own. An empty
	/// source empties the cell when replacing.
	private func combined(_ source: CellValue?, with target: CellValue?, operation: PasteOperation) -> CellValue?? {
		func number(_ value: CellValue?) -> Double {
			if case .number(let number) = value {
				return number
			}
			return 0
		}
		switch operation {
		case .replace:
			return .some(source)
		case .add:
			return .some(.number(number(target) + number(source)))
		case .subtract:
			return .some(.number(number(target) - number(source)))
		case .emptyCellsOnly:
			guard target == nil || target == .blank, let source else {
				return nil
			}
			return .some(source)
		}
	}

	/// Gives cells exactly the styles copied with them: one rule per style,
	/// over the cells that take it.
	func settingCellStyles(_ rules: [(key: CellKey, style: Style)], in view: SheetView) -> WorksheetEdit? {
		var set = styleSet(for: view)
		addCellStyles(rules, to: &set)
		return settingStyles(set, in: view)
	}

	/// Adds the rules giving cells the styles they were copied with.
	func addCellStyles(_ rules: [(key: CellKey, style: Style)], to set: inout StyleSet) {
		var order: [Style] = []
		var keysByStyle: [Style: [CellKey]] = [:]
		for (key, style) in rules {
			if keysByStyle[style] == nil {
				order.append(style)
			}
			keysByStyle[style, default: []].append(key)
		}
		let resolver = StyleResolver(set: set, worksheet: self)
		for style in order {
			let keys = keysByStyle[style]!
			// Only the fields the cells do not already show: pasting the
			// default look adds no rule.
			let current = keys.map { resolver.style(for: $0) }
			let change = style.differing(from: current)
			guard !change.isEmpty else {
				continue
			}
			set.addRule(CellRule(target: StyleTarget(factors: [StyleTarget.Factor(categories: categories.map(\.id), tuples: Set(keys.map(\.items)))]), style: change))
		}
	}
}

extension Style {
	/// The fields of this style that some of `others` show differently.
	func differing(from others: [Style]) -> Style {
		var result = Style()
		if others.contains(where: { $0.format != format }) { result.format = format }
		if others.contains(where: { $0.fontFamily != fontFamily }) { result.fontFamily = fontFamily }
		if others.contains(where: { $0.fontSize != fontSize }) { result.fontSize = fontSize }
		if others.contains(where: { $0.bold != bold }) { result.bold = bold }
		if others.contains(where: { $0.italic != italic }) { result.italic = italic }
		if others.contains(where: { $0.underline != underline }) { result.underline = underline }
		if others.contains(where: { $0.strikethrough != strikethrough }) { result.strikethrough = strikethrough }
		if others.contains(where: { $0.textColor != textColor }) { result.textColor = textColor }
		if others.contains(where: { $0.fillColor != fillColor }) { result.fillColor = fillColor }
		if others.contains(where: { $0.alignment != alignment }) { result.alignment = alignment }
		return result
	}
}

// MARK: Items

/// Result of pasting items.
public struct PastedItems: Equatable, Sendable {
	public var edit: WorksheetEdit
	/// The pasted items in structural order.
	public var items: [ItemID]
	/// Cells were left out: the other categories did not match in number of
	/// items (or of categories).
	public var partial: Bool
}

extension Worksheet {
	/// The selected items of a category with all their cells.
	public func itemClip(_ itemIDs: [ItemID], in categoryID: CategoryID, cut: Bool, view: SheetView? = nil) -> ItemClip {
		let slot = slot(of: categoryID)!
		let set = styleSet(for: view ?? views[0])
		let resolver = StyleResolver(set: set, worksheet: self)
		let category = categories[slot]
		let wanted = Set(itemIDs)
		let items = category.items.filter { wanted.contains($0.id) }
		var byItem: [ItemID: [ClipCell]] = [:]
		var positions: [[ItemID: Int]] = categories.map { category in
			Dictionary(uniqueKeysWithValues: category.items.enumerated().map { ($1.id, $0) })
		}
		positions.remove(at: slot)
		for (key, value) in cells.values where wanted.contains(key.items[slot]) {
			var others = key.items
			others.remove(at: slot)
			let places = others.enumerated().map { positions[$0.offset][$0.element] ?? 0 }
			let style = resolver.style(for: key).differing(from: [resolver.defaults])
			byItem[key.items[slot], default: []].append(ClipCell(others: others, positions: places, value: ClipValue(value), style: style.isEmpty ? nil : style))
		}
		return ItemClip(
			worksheet: id, category: categoryID,
			items: items.map { Item(id: $0.id, name: $0.name) },
			cells: items.map { byItem[$0.id] ?? [] },
			otherCounts: categories.enumerated().filter { $0.offset != slot }.map(\.element.items.count),
			styles: items.map { item in
				var names: [Arrangement.Area: Style] = [:]
				for area in Arrangement.Area.allCases {
					names[area] = set.names[NameKey(item: item.id, area: area)]
				}
				return ItemClipStyle(names: names, width: set.columnWidths[item.id], height: set.rowHeights[item.id])
			},
			isCut: cut
		)
	}

	/// Inserts copied or cut items after `anchor` (beside `anchorGroup` when
	/// its name is active), in the anchor's group as when adding items.
	/// Cut items pasted back into their category keep their identity, so
	/// formulas find them again; other pastes make new items. Cells follow
	/// the items of the other categories, in another category by position.
	/// Taken names get ` 2`, ` 3`.
	public func pastingItems(_ clip: ItemClip, after anchor: ItemID, group anchorGroup: GroupID? = nil, in categoryID: CategoryID, view: SheetView? = nil) -> PastedItems {
		let slot = slot(of: categoryID)!
		let category = categories[slot]
		var parent = category.item(anchor)!.group
		if let anchorGroup {
			parent = category.group(anchorGroup)?.parent
		} else if category.isSummary(anchor), let group = parent {
			parent = category.group(group)?.parent
		}
		let index: Int
		if let anchorGroup, let bounds = category.leafBounds(of: anchorGroup) {
			index = bounds.upperBound + 1
		} else {
			index = category.index(of: anchor)! + 1
		}
		let sameCategory = clip.worksheet == id && clip.category == categoryID
		let existing = Set(categories.flatMap(\.items).map(\.id))
		let keepsIdentity = sameCategory && clip.isCut && !clip.items.contains { existing.contains($0.id) }
		var others = categories
		others.remove(at: slot)
		let otherIDs = others.map { Set($0.items.map(\.id)) }
		var taken: [String] = []
		var partial = false
		var edits: [WorksheetEdit] = []
		var pasted: [ItemID] = []
		var cellStyles: [(item: Int, key: CellKey, style: Style)] = []
		for (offset, source) in clip.items.enumerated() {
			let name = freeName(source.name, in: categoryID, parent: parent, taken: taken)
			taken.append(name)
			let item = Item(id: keepsIdentity ? source.id : ItemID(), name: name, group: parent)
			var cells: [CellKey: CellValue] = [:]
			for cell in clip.cells[offset] {
				var otherItems: [ItemID]
				if sameCategory {
					otherItems = cell.others
					guard otherItems.count == others.count, otherItems.enumerated().allSatisfy({ otherIDs[$0.offset].contains($0.element) }) else {
						partial = true
						continue
					}
				} else {
					guard cell.positions.count == others.count,
						cell.positions.enumerated().allSatisfy({ others[$0.offset].items.indices.contains($0.element) })
					else {
						partial = true
						continue
					}
					otherItems = cell.positions.enumerated().map { others[$0.offset].items[$0.element].id }
				}
				otherItems.insert(item.id, at: slot)
				cells[CellKey(otherItems)] = cell.value.value
				if let style = cell.style {
					cellStyles.append((offset, CellKey(otherItems), style))
				}
			}
			edits.append(.insertItem(categoryID, item, index: index + offset, cells: cells))
			pasted.append(item.id)
		}
		if !sameCategory, clip.cells.contains(where: { !$0.isEmpty }), clip.otherCounts != others.map(\.items.count) {
			partial = true
		}
		// A copy whose original is in the category takes the original's
		// styles (below); elsewhere, or when the original is gone, the copy
		// brings its styles: names, sizes and the look of its cells.
		let bringsStyles = clip.items.indices.filter { !sameCategory || (!keepsIdentity && category.item(clip.items[$0].id) == nil) }
		if !keepsIdentity, !bringsStyles.isEmpty, clip.styles.count == clip.items.count {
			var styled = self
			styled.apply(.sequence(edits))
			let target = view ?? views[0]
			var set = styled.styleSet(for: target)
			for offset in bringsStyles {
				let (style, item) = (clip.styles[offset], pasted[offset])
				for (area, nameStyle) in style.names {
					set.names[NameKey(item: item, area: area)] = nameStyle
				}
				set.columnWidths[item] = style.width
				set.rowHeights[item] = style.height
			}
			let defaults = Style.defaults(font: set.font)
			let brought = Set(bringsStyles)
			styled.addCellStyles(cellStyles.filter { brought.contains($0.item) }.map { ($0.key, defaults.overridden(by: $0.style)) }, to: &set)
			if let edit = styled.settingStyles(set, in: target) {
				edits.append(edit)
			}
		}
		if sameCategory, !keepsIdentity {
			// A copy within the worksheet takes the styles of its original.
			var styled = self
			styled.apply(.sequence(edits))
			for (source, copy) in zip(clip.items, pasted) where category.item(source.id) != nil {
				if let edit = styled.replicatingStyles(of: source.id, to: [copy], in: categoryID) {
					edits.append(edit)
					styled.apply(edit)
				}
			}
		}
		return PastedItems(edit: .sequence(edits), items: pasted, partial: partial)
	}

	/// `name`, or with the first free suffix ` 2`, ` 3`… when taken.
	func freeName(_ name: String, in categoryID: CategoryID, parent: GroupID?, taken: [String]) -> String {
		func isFree(_ candidate: String) -> Bool {
			isMemberNameFree(candidate, in: categoryID, parent: parent) && !taken.contains { Names.same($0, candidate) }
		}
		if isFree(name) {
			return name
		}
		var number = 2
		while !isFree(name + " \(number)") {
			number += 1
		}
		return name + " \(number)"
	}

	/// Gives the items, in order, the names from the list; stops at the
	/// first name that is refused, keeping the names before it.
	public func renamingItems(_ itemIDs: [ItemID], in categoryID: CategoryID, to names: [String]) -> (edit: WorksheetEdit?, refused: NameError?) {
		var worksheet = self
		var edits: [WorksheetEdit] = []
		for (item, name) in zip(itemIDs, names) {
			do {
				if let edit = try worksheet.renameItem(item, in: categoryID, to: name) {
					worksheet.apply(edit)
					edits.append(edit)
				}
			} catch {
				return (edits.isEmpty ? nil : .sequence(edits), error)
			}
		}
		return (edits.isEmpty ? nil : .sequence(edits), nil)
	}
}
