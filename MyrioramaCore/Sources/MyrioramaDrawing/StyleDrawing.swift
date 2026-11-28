// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import MyrioramaCore
import SwiftUI

/// Turns resolved styles into what the canvases draw: fonts, colors, fills
/// and lines.
public enum StyleDrawing {
	private struct FontKey: Hashable {
		var family: String
		var size: Double
		var bold: Bool
		var italic: Bool
	}

	/// Fonts made once: a font built per cell and frame costs SwiftUI
	/// comparisons when it resolves the text.
	@MainActor private static var fonts: [FontKey: Font] = [:]

	@MainActor public static func font(_ style: Style, fallback: FontSpec) -> Font {
		let key = FontKey(family: style.fontFamily ?? fallback.family, size: style.fontSize ?? fallback.size, bold: style.bold == true, italic: style.italic == true)
		if let font = fonts[key] {
			return font
		}
		var font = key.family.isEmpty ? Font.system(size: CGFloat(key.size)) : Font.custom(key.family, size: CGFloat(key.size))
		if key.bold {
			font = font.bold()
		}
		if key.italic {
			font = font.italic()
		}
		fonts[key] = font
		return font
	}

	public static func color(_ color: StyleColor) -> Color {
		Color(.sRGB, red: Double(color.red) / 255, green: Double(color.green) / 255, blue: Double(color.blue) / 255)
	}

	/// The text of a cell or name with its font, emphasis and color. The
	/// automatic color is the canvas's own, so it is not set: each attribute
	/// costs when SwiftUI resolves the text.
	@MainActor public static func text(_ string: String, style: Style, fallback: FontSpec, color: Color? = nil) -> Text {
		var text = Text(verbatim: string).font(font(style, fallback: fallback)).monospacedDigit()
		if style.underline == true {
			text = text.underline()
		}
		if style.strikethrough == true {
			text = text.strikethrough()
		}
		if let color {
			return text.foregroundStyle(color)
		}
		if case .color(let custom)? = style.textColor {
			return text.foregroundStyle(Self.color(custom))
		}
		return text
	}

	/// Fills a cell or name with its solid color.
	public static func fill(_ rect: CGRect, style: Style, in context: inout GraphicsContext) {
		if case .color(let color)? = style.fillColor {
			context.fill(Path(rect), with: .color(Self.color(color)))
		}
	}

	/// Strokes segments in a line style; `nil` color takes the grid gray.
	public static func stroke(_ path: Path, line: LineSpec, in context: inout GraphicsContext, double: Path? = nil, gridColor: Color = GridStyle.gridLine) {
		let color = line.color.map(color) ?? gridColor
		switch line.style {
		case .none:
			return
		case .double:
			context.stroke(path, with: .color(color), lineWidth: 1)
			if let double {
				context.stroke(double, with: .color(color), lineWidth: 1)
			}
		case .dashed:
			context.stroke(path, with: .color(color), style: StrokeStyle(lineWidth: 1, dash: [4, 2]))
		case .dotted:
			context.stroke(path, with: .color(color), style: StrokeStyle(lineWidth: 1, dash: [1, 2]))
		case .dashDot:
			context.stroke(path, with: .color(color), style: StrokeStyle(lineWidth: 1, dash: [4, 2, 1, 2]))
		default:
			context.stroke(path, with: .color(color), lineWidth: CGFloat(line.style.width))
		}
	}

	/// Collects edges by line, so each line style is stroked once.
	public struct Edges {
		private(set) var paths: [LineSpec: (main: Path, second: Path)] = [:]

		public init() {}

		public mutating func vertical(x: CGFloat, from top: CGFloat, to bottom: CGFloat, line: LineSpec) {
			guard line.style != .none else {
				return
			}
			var entry = paths[line] ?? (Path(), Path())
			entry.main.move(to: CGPoint(x: x, y: top))
			entry.main.addLine(to: CGPoint(x: x, y: bottom))
			// Only a double line has a second stroke.
			if line.style == .double {
				entry.second.move(to: CGPoint(x: x - 2, y: top))
				entry.second.addLine(to: CGPoint(x: x - 2, y: bottom))
			}
			paths[line] = entry
		}

		public mutating func horizontal(y: CGFloat, from left: CGFloat, to right: CGFloat, line: LineSpec) {
			guard line.style != .none else {
				return
			}
			var entry = paths[line] ?? (Path(), Path())
			entry.main.move(to: CGPoint(x: left, y: y))
			entry.main.addLine(to: CGPoint(x: right, y: y))
			if line.style == .double {
				entry.second.move(to: CGPoint(x: left, y: y - 2))
				entry.second.addLine(to: CGPoint(x: right, y: y - 2))
			}
			paths[line] = entry
		}

		public func stroke(in context: inout GraphicsContext, gridColor: Color = GridStyle.gridLine) {
			for (line, entry) in paths {
				StyleDrawing.stroke(entry.main, line: line, in: &context, double: entry.second, gridColor: gridColor)
			}
		}
	}
}

/// Lines at the end edges of entries of one axis (right of columns,
/// bottom of rows) that come from items and levels, without the lines of
/// single cells: the item line of the outermost item ending there, then the
/// level grid line of the outermost level, then the line for all, then
/// the default one.
public struct EntryLines {
	public let styles: StyleSet
	public let layout: ViewLayout
	public let axis: ViewLayout.Axis
	public let fallback: LineSpec?

	public init(styles: StyleSet, layout: ViewLayout, axis: ViewLayout.Axis, fallback: LineSpec?) {
		self.styles = styles
		self.layout = layout
		self.axis = axis
		self.fallback = fallback
	}

	public func line(after entry: Int) -> LineSpec? {
		let categories = layout.categories(axis)
		let area: Arrangement.Area = axis == .rows ? .rows : .columns
		let entries = layout.entries(axis)
		guard entries.indices.contains(entry) else {
			return styles.lines.grid ?? fallback
		}
		for (level, _) in categories.enumerated() {
			let range = layout.headerRange(axis, level: level, entry: entry)
			if range.upperBound - 1 == entry, let line = styles.names[NameKey(item: entries[entry][level], area: area)]?.line {
				return line
			}
		}
		for (level, category) in categories.enumerated() {
			let range = layout.headerRange(axis, level: level, entry: entry)
			if range.upperBound - 1 == entry, let line = styles.levelLines[LevelKey(category: category, area: area)]?.grid {
				return line
			}
		}
		return styles.lines.grid ?? fallback
	}
}
