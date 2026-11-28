// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation
import MyrioramaCore
import MyrioramaDrawing
import SwiftUI
#if os(macOS)
import AppKit
#endif

/// Emphasis a toggle command switches.
enum Emphasis: CaseIterable {
	case bold
	case italic
	case underline
	case strikethrough

	/// The symbol of its button: the letter drawn in the emphasis.
	var symbol: String {
		switch self {
		case .bold: "bold"
		case .italic: "italic"
		case .underline: "underline"
		case .strikethrough: "strikethrough"
		}
	}

	var keyPath: WritableKeyPath<Style, Bool?> {
		switch self {
		case .bold: \.bold
		case .italic: \.italic
		case .underline: \.underline
		case .strikethrough: \.strikethrough
		}
	}
}

/// Styles, formats and sizes of the selection.
extension WorksheetSession {
	/// The style the inspector and status bar show: that of the active
	/// cell, or of the active name when only names are selected; `nil` for
	/// a tile.
	var shownStyle: Style? {
		worksheet.shownStyle(of: resolvedSelection, in: view)
	}

	var canStyle: Bool {
		showsView && editor == nil && formulaEditor == nil && shownStyle != nil
	}

	/// Sets style fields on the whole selection as one step.
	func applyStyle(_ change: Style, actionName: LocalizedStringResource = Strings.actionChangeStyle) {
		guard canStyle, let edit = worksheet.styling(resolvedSelection, in: view, with: change) else {
			return
		}
		clearMessage()
		performEdit(edit, actionName)
	}

	/// ⌘B, ⌘I, ⌘U: when the active cell has the emphasis it goes from the
	/// whole selection, otherwise the whole selection gets it.
	func toggle(_ emphasis: Emphasis) {
		guard let style = shownStyle else {
			return
		}
		var change = Style()
		change[keyPath: emphasis.keyPath] = !(style[keyPath: emphasis.keyPath] ?? false)
		applyStyle(change)
	}

	func isOn(_ emphasis: Emphasis) -> Bool {
		shownStyle?[keyPath: emphasis.keyPath] == true
	}

	func setNumberFormat(_ format: NumberFormat) {
		applyStyle(Style(format: format), actionName: Strings.actionChangeFormat)
	}

	/// The style of the cell or name in the editor, with the font it falls
	/// back to; the editor shows the text in that font while it is typed.
	/// Category tiles have no styles.
	var editorStyle: (style: Style, fallback: FontSpec)? {
		let set = worksheet.styleSet(for: view)
		let resolver = StyleResolver(set: set, worksheet: worksheet)
		switch editor?.target {
		case .cell(let key):
			return (resolver.style(for: key), set.font)
		case .item(let category, let item, _):
			return view.arrangement.area(of: category).map { (resolver.nameStyle(NameKey(item: item, area: $0.area)), set.font) }
		case .group(let category, let group, _):
			return view.arrangement.area(of: category).map { (resolver.nameStyle(NameKey(group: group, area: $0.area)), set.font) }
		case .category, nil:
			return nil
		}
	}

	func setFont(family: String? = nil, size: Double? = nil) {
		applyStyle(Style(fontFamily: family, fontSize: size.map { min(max($0, FontSpec.sizeRange.lowerBound), FontSpec.sizeRange.upperBound) }))
	}

	func setAlignment(_ alignment: CellAlignment) {
		applyStyle(Style(alignment: alignment))
	}

	func setTextColor(_ color: TextColor) {
		applyStyle(Style(textColor: color))
	}

	func setFill(_ fill: Fill) {
		applyStyle(Style(fillColor: fill))
	}

	/// Whether the selection covers whole pages, which offers the line
	/// scopes of the whole view.
	var selectsWholeView: Bool {
		worksheet.styleScope(of: resolvedSelection, in: view).isWhole
	}

	/// The line scopes the inspector offers for the selection.
	var lineScopes: [LineScope] {
		if selectsWholeView {
			return [.allGrid, .allDividers, .topBottom, .leftRight]
		}
		if selectedItems != nil {
			return [.selectedItem, .levelGrid, .levelDivider]
		}
		return [.selectedItem]
	}

	/// The line set now for a scope of the selection: for the selected
	/// item `None` when unset, for the whole view `Thin`.
	func line(for scope: LineScope) -> LineSpec {
		let set = worksheet.styleSet(for: view)
		let styleScope = worksheet.styleScope(of: resolvedSelection, in: view)
		let thin = LineSpec(style: .thin)
		switch scope {
		case .selectedItem:
			if let name = styleScope.names.first {
				return set.names[name]?.line ?? .none
			}
			return shownStyle?.line ?? .none
		case .levelGrid:
			return styleScope.level.flatMap { set.levelLines[$0]?.grid } ?? thin
		case .levelDivider:
			return styleScope.level.flatMap { set.levelLines[$0]?.divider } ?? thin
		case .allGrid:
			return set.lines.grid ?? thin
		case .allDividers:
			return set.lines.divider ?? thin
		case .topBottom:
			return set.lines.topBottom ?? .none
		case .leftRight:
			return set.lines.leftRight ?? .none
		}
	}

	func setLine(_ line: LineSpec, scope: LineScope) {
		guard canStyle, let edit = worksheet.settingLine(line, scope: scope, of: resolvedSelection, in: view) else {
			return
		}
		clearMessage()
		performEdit(edit, Strings.actionChangeStyle)
	}

	/// `Clear… > Styles only`.
	func clearStyles() {
		guard let edit = worksheet.clearingStyles(of: resolvedSelection, in: view) else {
			return
		}
		clearMessage()
		performEdit(edit, Strings.actionClear)
	}

	// MARK: Sizes

	/// Items of the innermost category of an axis a resize of `entry`
	/// reaches: the selected ones when the entry's item is selected, all
	/// with select-all, else the entry's own.
	func itemsResized(_ axis: ViewLayout.Axis, entry: Int) -> [ItemID] {
		let layout = layout
		guard let category = layout.categories(axis).last, layout.entries(axis).indices.contains(entry) else {
			return []
		}
		let item = layout.entries(axis)[entry].last!
		if selectsWholeView {
			return worksheet.category(category)?.items.map(\.id) ?? [item]
		}
		if let items = selectedItems, items.category == category, items.items.contains(item) {
			return items.items
		}
		return [item]
	}

	/// Ends a drag of a boundary: below the minimum the items are hidden.
	func resize(_ axis: ViewLayout.Axis, entry: Int, to size: CGFloat) {
		let items = itemsResized(axis, entry: entry)
		guard !items.isEmpty, let category = layout.categories(axis).last else {
			return
		}
		if size < CGFloat(StyleSet.minimumSize) {
			hide(items, of: category)
			return
		}
		if let edit = worksheet.resizing(items, axis: axis, to: Double(size.rounded()), in: view) {
			performEdit(edit, Strings.actionResize)
		}
	}

	func resizeBand(of category: CategoryID, axis: ViewLayout.Axis, to size: CGFloat) {
		let area: Arrangement.Area = axis == .rows ? .rows : .columns
		if let edit = worksheet.resizingBand(of: category, area: area, to: Double(size.rounded()), in: view) {
			performEdit(edit, Strings.actionResize)
		}
	}

	/// Hides items dragged below the minimum size, as `Hide Items` does.
	private func hide(_ items: [ItemID], of category: CategoryID) {
		let selection = Selection.items(ItemSelection(category: category, items: items, active: items[0]))
		do {
			performEdit(try worksheet.hiding(selection, in: view), Strings.actionHideItems)
		} catch {
			refuse(error)
		}
	}

	/// The size text shown while a boundary is dragged.
	func showSize(_ size: CGFloat, axis: ViewLayout.Axis) {
		if size < CGFloat(StyleSet.minimumSize) {
			hint = Strings.resizeHide
		} else {
			let text = Units.current(in: settings).text(points: Double(size))
			hint = axis == .columns ? Strings.resizeWidth(text) : Strings.resizeHeight(text)
		}
	}

	/// Double click on a boundary: the widest text of the entry's cells and
	/// name in this view, with margins.
	func fitSize(_ axis: ViewLayout.Axis, entry: Int) {
		let layout = layout
		guard layout.entries(axis).indices.contains(entry), let category = layout.categories(axis).last else {
			return
		}
		let item = layout.entries(axis)[entry].last!
		let resolver = StyleResolver(set: worksheet.styleSet(for: view), worksheet: worksheet)
		let formatter = ValueFormatter(locale: locale)
		let results = calculation.results(of: worksheet.id)
		let others = axis == .columns ? layout.rows.indices : layout.columns.indices
		var widest = TextMeasure.width(worksheet.category(category)?.item(item)?.name ?? "", style: resolver.nameStyle(NameKey(item: item, area: axis == .columns ? .columns : .rows)), fallback: worksheet.styleSet(for: view).font)
		var tallest = CGFloat(worksheet.styleSet(for: view).font.size)
		for other in others {
			let key = axis == .columns ? layout.cellKey(row: other, column: entry) : layout.cellKey(row: entry, column: other)
			guard let value = worksheet.cells[key] ?? results[key] else {
				continue
			}
			let style = resolver.style(for: key)
			let text: String = if case .number(let number) = value { formatter.text(for: number, format: style.format ?? .general) } else { CellEntry.displayText(for: value, locale: locale) }
			widest = max(widest, TextMeasure.width(text, style: style, fallback: worksheet.styleSet(for: view).font))
			tallest = max(tallest, CGFloat(style.fontSize ?? 12))
		}
		let size = axis == .columns ? widest + 4 * GridMetrics.textMargin : (tallest * 1.5).rounded()
		if let edit = worksheet.resizing(itemsResized(axis, entry: entry), axis: axis, to: Double(max(size, CGFloat(StyleSet.minimumSize)).rounded(.up)), in: view) {
			performEdit(edit, Strings.actionResize)
		}
	}

	/// Double click on a band boundary: the widest name of the category.
	func fitBand(of category: CategoryID, axis: ViewLayout.Axis) {
		let area: Arrangement.Area = axis == .rows ? .rows : .columns
		let set = worksheet.styleSet(for: view)
		let resolver = StyleResolver(set: set, worksheet: worksheet)
		guard let items = worksheet.category(category)?.items else {
			return
		}
		let size: CGFloat
		if axis == .rows {
			size = items.map { TextMeasure.width($0.name, style: resolver.nameStyle(NameKey(item: $0.id, area: area)), fallback: set.font) }.max() ?? 0
		} else {
			size = CGFloat(set.font.size) * 1.5
		}
		resizeBand(of: category, axis: axis, to: (size + 4 * GridMetrics.textMargin).rounded(.up))
	}

	// MARK: Formats

	var customFormats: [String] {
		document.model.customFormats
	}

	/// Replaces the model's own formats as one step.
	func setCustomFormats(_ formats: [String]) {
		guard formats != customFormats else {
			return
		}
		performModel(.setCustomFormats(formats), Strings.actionEditFormats)
	}

	/// Value the format preview shows: the active cell's, else a sample.
	var formatPreviewValue: Double? {
		guard case .cells(let active, _) = resolvedSelection else {
			return nil
		}
		if case .number(let number)? = worksheet.cells[active] ?? calculation.value(at: active, in: worksheet) {
			return number
		}
		return nil
	}
}

/// Width of text in a style, measured with the system's fonts.
enum TextMeasure {
	@MainActor static func width(_ text: String, style: Style, fallback: FontSpec) -> CGFloat {
		#if os(macOS)
		let size = CGFloat(style.fontSize ?? fallback.size)
		let family = style.fontFamily ?? fallback.family
		var font = family.isEmpty ? NSFont.systemFont(ofSize: size) : NSFont(name: family, size: size) ?? NSFont.systemFont(ofSize: size)
		if style.bold == true {
			font = NSFontManager.shared.convert(font, toHaveTrait: .boldFontMask)
		}
		return ceil((text as NSString).size(withAttributes: [.font: font]).width)
		#else
		return CGFloat(text.count) * CGFloat(style.fontSize ?? fallback.size) * 0.6
		#endif
	}
}

/// Units of sizes shown to the user.
enum Units: String, CaseIterable {
	case inches
	case centimeters
	case points
	case picas

	/// The unit set, else the one of the region's measurement system.
	static func current(in defaults: UserDefaults) -> Units {
		if let raw = defaults.string(forKey: SettingsKey.units), let units = Units(rawValue: raw) {
			return units
		}
		return regionDefault
	}

	static var regionDefault: Units {
		Locale.current.measurementSystem == .metric ? .centimeters : .inches
	}

	/// A size in points written in this unit.
	func text(points: Double) -> String {
		let (value, places): (Double, Int) = switch self {
		case .inches: (points / 72, 2)
		case .centimeters: (points / 72 * 2.54, 2)
		case .points: (points, 0)
		case .picas: (points / 12, 1)
		}
		return String(localized: Strings.size(value.formatted(.number.precision(.fractionLength(places))), in: self))
	}
}
