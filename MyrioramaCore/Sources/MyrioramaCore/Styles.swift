// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation

/// A color in sRGB, written `#RRGGBB`.
public struct StyleColor: Hashable, Sendable, Codable, CustomStringConvertible {
	public var red: UInt8
	public var green: UInt8
	public var blue: UInt8

	public init(red: UInt8, green: UInt8, blue: UInt8) {
		self.red = red
		self.green = green
		self.blue = blue
	}

	public init?(hex: String) {
		guard hex.count == 7, hex.hasPrefix("#"), let value = UInt32(hex.dropFirst(), radix: 16) else {
			return nil
		}
		red = UInt8(value >> 16 & 0xFF)
		green = UInt8(value >> 8 & 0xFF)
		blue = UInt8(value & 0xFF)
	}

	public var description: String {
		String(format: "#%02X%02X%02X", red, green, blue)
	}

	public init(from decoder: any Decoder) throws {
		let text = try decoder.singleValueContainer().decode(String.self)
		guard let color = StyleColor(hex: text) else {
			throw DecodingError.dataCorrupted(.init(codingPath: decoder.codingPath, debugDescription: "Not a color."))
		}
		self = color
	}

	public func encode(to encoder: any Encoder) throws {
		var container = encoder.singleValueContainer()
		try container.encode(description)
	}
}

/// The fill of a cell or name: none, or a color.
public enum Fill: Hashable, Sendable, Codable {
	case none
	case color(StyleColor)

	public init(from decoder: any Decoder) throws {
		let text = try decoder.singleValueContainer().decode(String.self)
		if text == "none" {
			self = .none
		} else if let color = StyleColor(hex: text) {
			self = .color(color)
		} else {
			throw DecodingError.dataCorrupted(.init(codingPath: decoder.codingPath, debugDescription: "Not a fill."))
		}
	}

	public func encode(to encoder: any Encoder) throws {
		var container = encoder.singleValueContainer()
		switch self {
		case .none:
			try container.encode("none")
		case .color(let color):
			try container.encode(color.description)
		}
	}
}

/// The color of text: the system's (following the appearance) or a fixed one.
public enum TextColor: Hashable, Sendable, Codable {
	case automatic
	case color(StyleColor)

	public init(from decoder: any Decoder) throws {
		let text = try decoder.singleValueContainer().decode(String.self)
		if text == "automatic" {
			self = .automatic
		} else if let color = StyleColor(hex: text) {
			self = .color(color)
		} else {
			throw DecodingError.dataCorrupted(.init(codingPath: decoder.codingPath, debugDescription: "Not a text color."))
		}
	}

	public func encode(to encoder: any Encoder) throws {
		var container = encoder.singleValueContainer()
		switch self {
		case .automatic:
			try container.encode("automatic")
		case .color(let color):
			try container.encode(color.description)
		}
	}
}

public enum CellAlignment: String, Hashable, Sendable, Codable, CaseIterable {
	case smart
	case left
	case center
	case right
}

public enum LineStyle: String, Hashable, Sendable, Codable, CaseIterable {
	case none
	case thin
	case medium
	case thick
	case double
	case dashed
	case dotted
	case dashDot

	/// Width of the drawn line in points.
	public var width: Double {
		switch self {
		case .none: 0
		case .medium: 2
		case .thick, .double: 3
		default: 1
		}
	}
}

/// A grid or divider line: its style and color (`nil` for the system
/// gray of grid lines).
public struct LineSpec: Hashable, Sendable, Codable {
	public var style: LineStyle
	public var color: StyleColor?

	public init(style: LineStyle, color: StyleColor? = nil) {
		self.style = style
		self.color = color
	}

	public static let none = LineSpec(style: .none)
}

/// The font of a worksheet: family (empty for the system font) and size.
public struct FontSpec: Hashable, Sendable, Codable {
	public static let sizeRange = 6.0...72.0
	public static let standard = FontSpec(family: "", size: 12)

	public var family: String
	public var size: Double

	public init(family: String, size: Double) {
		self.family = family
		self.size = min(max(size, Self.sizeRange.lowerBound), Self.sizeRange.upperBound)
	}

	private enum CodingKeys: String, CodingKey {
		case family, size
	}

	public init(from decoder: any Decoder) throws {
		let container = try decoder.container(keyedBy: CodingKeys.self)
		self.init(family: try container.decodeIfPresent(String.self, forKey: .family) ?? "", size: try container.decodeIfPresent(Double.self, forKey: .size) ?? 12)
	}
}

/// Style fields; a missing field takes its value from what lies beneath
/// (earlier rules, then the defaults).
public struct Style: Hashable, Sendable {
	public var format: NumberFormat?
	public var fontFamily: String?
	public var fontSize: Double?
	public var bold: Bool?
	public var italic: Bool?
	public var underline: Bool?
	public var strikethrough: Bool?
	public var textColor: TextColor?
	public var fillColor: Fill?
	public var alignment: CellAlignment?
	/// The grid line of the styled cells or items.
	public var line: LineSpec?

	public init(format: NumberFormat? = nil, fontFamily: String? = nil, fontSize: Double? = nil, bold: Bool? = nil, italic: Bool? = nil, underline: Bool? = nil, strikethrough: Bool? = nil, textColor: TextColor? = nil, fillColor: Fill? = nil, alignment: CellAlignment? = nil, line: LineSpec? = nil) {
		self.format = format
		self.fontFamily = fontFamily
		self.fontSize = fontSize
		self.bold = bold
		self.italic = italic
		self.underline = underline
		self.strikethrough = strikethrough
		self.textColor = textColor
		self.fillColor = fillColor
		self.alignment = alignment
		self.line = line
	}

	public var isEmpty: Bool {
		self == Style()
	}

	/// This style with the fields `other` sets taken from it.
	public func overridden(by other: Style) -> Style {
		Style(
			format: other.format ?? format, fontFamily: other.fontFamily ?? fontFamily, fontSize: other.fontSize ?? fontSize,
			bold: other.bold ?? bold, italic: other.italic ?? italic, underline: other.underline ?? underline,
			strikethrough: other.strikethrough ?? strikethrough, textColor: other.textColor ?? textColor,
			fillColor: other.fillColor ?? fillColor, alignment: other.alignment ?? alignment,
			line: other.line ?? line
		)
	}

	/// Whether `other` sets every field this style sets, so this style no
	/// longer shows where both apply.
	public func isCovered(by other: Style) -> Bool {
		let covered: [Bool] = [
			format == nil || other.format != nil, fontFamily == nil || other.fontFamily != nil, fontSize == nil || other.fontSize != nil,
			bold == nil || other.bold != nil, italic == nil || other.italic != nil, underline == nil || other.underline != nil,
			strikethrough == nil || other.strikethrough != nil, textColor == nil || other.textColor != nil,
			fillColor == nil || other.fillColor != nil,
			alignment == nil || other.alignment != nil, line == nil || other.line != nil,
		]
		return !covered.contains(false)
	}

	/// The default style of cells for a worksheet font.
	public static func defaults(font: FontSpec) -> Style {
		Style(format: .general, fontFamily: font.family, fontSize: font.size, bold: false, italic: false, underline: false, strikethrough: false, textColor: .automatic, fillColor: Fill.none, alignment: .smart)
	}
}

extension Style: Codable {
	private enum CodingKeys: String, CodingKey {
		case format, fontFamily, fontSize, bold, italic, underline, strikethrough, textColor, fillColor, alignment, line
	}

	/// A field that cannot be read is left out instead of refusing the file.
	public init(from decoder: any Decoder) throws {
		let container = try decoder.container(keyedBy: CodingKeys.self)
		func field<T: Decodable>(_ type: T.Type, _ key: CodingKeys) -> T? {
			(try? container.decodeIfPresent(type, forKey: key)) ?? nil
		}
		self.init(
			format: field(NumberFormat.self, .format), fontFamily: field(String.self, .fontFamily),
			fontSize: field(Double.self, .fontSize).map { min(max($0, FontSpec.sizeRange.lowerBound), FontSpec.sizeRange.upperBound) },
			bold: field(Bool.self, .bold), italic: field(Bool.self, .italic), underline: field(Bool.self, .underline),
			strikethrough: field(Bool.self, .strikethrough), textColor: field(TextColor.self, .textColor), fillColor: field(Fill.self, .fillColor),
			alignment: field(CellAlignment.self, .alignment), line: field(LineSpec.self, .line)
		)
	}

	public func encode(to encoder: any Encoder) throws {
		var container = encoder.container(keyedBy: CodingKeys.self)
		try container.encodeIfPresent(format, forKey: .format)
		try container.encodeIfPresent(fontFamily, forKey: .fontFamily)
		try container.encodeIfPresent(fontSize, forKey: .fontSize)
		try container.encodeIfPresent(bold, forKey: .bold)
		try container.encodeIfPresent(italic, forKey: .italic)
		try container.encodeIfPresent(underline, forKey: .underline)
		try container.encodeIfPresent(strikethrough, forKey: .strikethrough)
		try container.encodeIfPresent(textColor, forKey: .textColor)
		try container.encodeIfPresent(fillColor, forKey: .fillColor)
		try container.encodeIfPresent(alignment, forKey: .alignment)
		try container.encodeIfPresent(line, forKey: .line)
	}
}

/// Cells of a style rule: a product of factors. A cell is in a factor when
/// its items of the factor's categories form one of the tuples; categories
/// without a factor take all their items.
public struct StyleTarget: Hashable, Sendable, Codable {
	public struct Factor: Hashable, Sendable {
		public var categories: [CategoryID]
		public var tuples: Set<[ItemID]>

		public init(categories: [CategoryID], tuples: Set<[ItemID]>) {
			self.categories = categories
			self.tuples = tuples
		}
	}

	public var factors: [Factor]

	public init(factors: [Factor] = []) {
		self.factors = factors
	}

	public init(from decoder: any Decoder) throws {
		factors = try decoder.singleValueContainer().decode([Factor].self)
	}

	public func encode(to encoder: any Encoder) throws {
		var container = encoder.singleValueContainer()
		try container.encode(factors)
	}
}

extension StyleTarget.Factor: Codable {
	private enum CodingKeys: String, CodingKey {
		case categories, tuples
	}

	public init(from decoder: any Decoder) throws {
		let container = try decoder.container(keyedBy: CodingKeys.self)
		let categories = try container.decode([CategoryID].self, forKey: .categories)
		self.categories = categories
		let tuples = try container.decode([[ItemID]].self, forKey: .tuples)
		guard tuples.allSatisfy({ $0.count == categories.count }) else {
			throw DecodingError.dataCorruptedError(forKey: .tuples, in: container, debugDescription: "Tuple does not match its categories.")
		}
		self.tuples = Set(tuples)
	}

	public func encode(to encoder: any Encoder) throws {
		var container = encoder.container(keyedBy: CodingKeys.self)
		try container.encode(categories, forKey: .categories)
		let sorted = tuples.sorted { $0.map(\.uuid.uuidString).joined() < $1.map(\.uuid.uuidString).joined() }
		try container.encode(sorted, forKey: .tuples)
	}
}

public struct CellRule: Hashable, Sendable, Codable {
	public var target: StyleTarget
	public var style: Style

	public init(target: StyleTarget, style: Style) {
		self.target = target
		self.style = style
	}
}

/// The name of an item or a group in one area of the views.
public struct NameKey: Hashable, Sendable, Codable {
	/// The identifier of the item or group.
	public var part: UUID
	public var area: Arrangement.Area

	public init(item: ItemID, area: Arrangement.Area) {
		part = item.uuid
		self.area = area
	}

	public init(group: GroupID, area: Arrangement.Area) {
		part = group.uuid
		self.area = area
	}
}

/// A category in one area of the views.
public struct LevelKey: Hashable, Sendable, Codable {
	public var category: CategoryID
	public var area: Arrangement.Area

	public init(category: CategoryID, area: Arrangement.Area) {
		self.category = category
		self.area = area
	}
}

/// Lines of one category level.
public struct LevelLines: Hashable, Sendable, Codable {
	public var grid: LineSpec?
	public var divider: LineSpec?

	public init(grid: LineSpec? = nil, divider: LineSpec? = nil) {
		self.grid = grid
		self.divider = divider
	}
}

/// Lines of the whole view.
public struct ViewLines: Hashable, Sendable, Codable {
	public var grid: LineSpec?
	public var divider: LineSpec?
	public var topBottom: LineSpec?
	public var leftRight: LineSpec?

	public init(grid: LineSpec? = nil, divider: LineSpec? = nil, topBottom: LineSpec? = nil, leftRight: LineSpec? = nil) {
		self.grid = grid
		self.divider = divider
		self.topBottom = topBottom
		self.leftRight = leftRight
	}
}

/// Styles and sizes of a worksheet, or of one view that does not apply
/// styles to all views.
public struct StyleSet: Hashable, Sendable {
	public var cellRules: [CellRule]
	public var names: [NameKey: Style]
	public var levelLines: [LevelKey: LevelLines]
	public var lines: ViewLines
	public var columnWidths: [ItemID: Double]
	public var rowHeights: [ItemID: Double]
	public var nameAreas: [LevelKey: Double]
	public var font: FontSpec

	public init(cellRules: [CellRule] = [], names: [NameKey: Style] = [:], levelLines: [LevelKey: LevelLines] = [:], lines: ViewLines = ViewLines(), columnWidths: [ItemID: Double] = [:], rowHeights: [ItemID: Double] = [:], nameAreas: [LevelKey: Double] = [:], font: FontSpec = .standard) {
		self.cellRules = cellRules
		self.names = names
		self.levelLines = levelLines
		self.lines = lines
		self.columnWidths = columnWidths
		self.rowHeights = rowHeights
		self.nameAreas = nameAreas
		self.font = font
	}

	/// Smallest size of a column, row or band of names.
	public static let minimumSize = 3.0

	public var defaultColumnWidth: Double {
		(font.size * 6).rounded()
	}

	public var defaultRowHeight: Double {
		(font.size * 1.5).rounded()
	}

	public var defaultRowBandWidth: Double {
		(font.size * 8).rounded()
	}

	public func width(of column: ItemID) -> Double {
		columnWidths[column] ?? defaultColumnWidth
	}

	public func height(of row: ItemID) -> Double {
		rowHeights[row] ?? defaultRowHeight
	}

	public func bandSize(of category: CategoryID, in area: Arrangement.Area) -> Double {
		nameAreas[LevelKey(category: category, area: area)] ?? (area == .rows ? defaultRowBandWidth : defaultRowHeight)
	}

	/// Appends a rule, dropping earlier rules of the same target that it
	/// covers entirely.
	public mutating func addRule(_ rule: CellRule) {
		cellRules.removeAll { $0.target == rule.target && $0.style.isCovered(by: rule.style) }
		// Single cells given the same style one after another (formats of
		// typed entries) share one rule, so the rules do not grow per cell.
		if let last = cellRules.last, last.style == rule.style, last.target.factors.count == 1, rule.target.factors.count == 1,
			last.target.factors[0].categories == rule.target.factors[0].categories
		{
			cellRules[cellRules.count - 1].target.factors[0].tuples.formUnion(rule.target.factors[0].tuples)
			return
		}
		cellRules.append(rule)
	}
}

extension StyleSet: Codable {
	private enum CodingKeys: String, CodingKey {
		case cellRules, names, levelLines, lines, columnWidths, rowHeights, nameAreas, font
	}

	private struct NameEntry: Codable {
		var part: UUID
		var area: Arrangement.Area
		var style: Style
	}

	private struct LevelLineEntry: Codable {
		var category: CategoryID
		var area: Arrangement.Area
		var grid: LineSpec?
		var divider: LineSpec?
	}

	private struct SizeEntry: Codable {
		var item: ItemID
		var size: Double
	}

	private struct AreaEntry: Codable {
		var category: CategoryID
		var area: Arrangement.Area
		var size: Double
	}

	public init(from decoder: any Decoder) throws {
		let container = try decoder.container(keyedBy: CodingKeys.self)
		func list<T: Decodable>(_ type: T.Type, _ key: CodingKeys) -> [T] {
			(try? container.decodeIfPresent([T].self, forKey: key)) ?? nil ?? []
		}
		cellRules = list(CellRule.self, .cellRules)
		names = Dictionary(list(NameEntry.self, .names).map { (NameKey(part: $0.part, area: $0.area), $0.style) }, uniquingKeysWith: { _, last in last })
		levelLines = Dictionary(list(LevelLineEntry.self, .levelLines).map { (LevelKey(category: $0.category, area: $0.area), LevelLines(grid: $0.grid, divider: $0.divider)) }, uniquingKeysWith: { _, last in last })
		lines = (try? container.decodeIfPresent(ViewLines.self, forKey: .lines)) ?? nil ?? ViewLines()
		func size(_ value: Double) -> Double {
			max(value, Self.minimumSize)
		}
		columnWidths = Dictionary(list(SizeEntry.self, .columnWidths).map { ($0.item, size($0.size)) }, uniquingKeysWith: { _, last in last })
		rowHeights = Dictionary(list(SizeEntry.self, .rowHeights).map { ($0.item, size($0.size)) }, uniquingKeysWith: { _, last in last })
		nameAreas = Dictionary(list(AreaEntry.self, .nameAreas).map { (LevelKey(category: $0.category, area: $0.area), size($0.size)) }, uniquingKeysWith: { _, last in last })
		font = (try? container.decodeIfPresent(FontSpec.self, forKey: .font)) ?? nil ?? .standard
	}

	public func encode(to encoder: any Encoder) throws {
		var container = encoder.container(keyedBy: CodingKeys.self)
		func uuid(_ value: UUID) -> String {
			value.uuidString
		}
		if !cellRules.isEmpty {
			try container.encode(cellRules, forKey: .cellRules)
		}
		if !names.isEmpty {
			let entries = names.map { NameEntry(part: $0.key.part, area: $0.key.area, style: $0.value) }
				.sorted { ($0.part.uuidString, $0.area.rawValue) < ($1.part.uuidString, $1.area.rawValue) }
			try container.encode(entries, forKey: .names)
		}
		if !levelLines.isEmpty {
			let entries = levelLines.map { LevelLineEntry(category: $0.key.category, area: $0.key.area, grid: $0.value.grid, divider: $0.value.divider) }
				.sorted { ($0.category.uuid.uuidString, $0.area.rawValue) < ($1.category.uuid.uuidString, $1.area.rawValue) }
			try container.encode(entries, forKey: .levelLines)
		}
		if lines != ViewLines() {
			try container.encode(lines, forKey: .lines)
		}
		func sizes(_ values: [ItemID: Double]) -> [SizeEntry] {
			values.map { SizeEntry(item: $0.key, size: $0.value) }.sorted { $0.item.uuid.uuidString < $1.item.uuid.uuidString }
		}
		if !columnWidths.isEmpty {
			try container.encode(sizes(columnWidths), forKey: .columnWidths)
		}
		if !rowHeights.isEmpty {
			try container.encode(sizes(rowHeights), forKey: .rowHeights)
		}
		if !nameAreas.isEmpty {
			let entries = nameAreas.map { AreaEntry(category: $0.key.category, area: $0.key.area, size: $0.value) }
				.sorted { ($0.category.uuid.uuidString, $0.area.rawValue) < ($1.category.uuid.uuidString, $1.area.rawValue) }
			try container.encode(entries, forKey: .nameAreas)
		}
		try container.encode(font, forKey: .font)
	}
}

extension NameKey {
	init(part: UUID, area: Arrangement.Area) {
		self.part = part
		self.area = area
	}
}
