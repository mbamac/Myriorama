// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation
import Testing
@testable import MyrioramaCore

/// Styles of cells and names, sizes, and their place in the file.
struct StyleTests {
	private func tutorial() throws -> Model {
		let url = URL(fileURLWithPath: #filePath)
			.deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
			.appending(path: "Myriorama/Resources/Tutorial.myriorama")
		// The sample's own bold cells are left out: each test starts plain.
		var model = try FileFormat.decode(try Data(contentsOf: url))
		model.worksheets[0].styles = StyleSet()
		return model
	}

	private func bold(_ sheet: Worksheet, _ view: SheetView, _ key: CellKey) -> Bool? {
		StyleResolver(set: sheet.styleSet(for: view), worksheet: sheet).style(for: key).bold
	}

	@Test func boldOnRefinedSelectionStylesOnlyThoseCells() throws {
		var sheet = try tutorial().worksheets[0]
		let view = sheet.views[0]
		let travel = sheet.named("Travel").id
		let country = sheet.named("Country").id
		let planes = sheet.item("Planes")
		let total = sheet.itemID("Europe.Total", in: "Country")
		let selection = Selection.items(ItemSelection(
			category: travel, items: [planes], active: planes,
			refinements: [ItemSelection.Refinement(category: country, items: [total])]
		))
		let edit = try #require(sheet.styling(selection, in: view, with: Style(bold: true)))
		sheet.apply(edit)
		let view0 = sheet.views[0]
		// The bold cells are those showing 745 and 894.
		let calculation = Calculation()
		var model = try tutorial()
		model.worksheets[0] = sheet
		calculation.recalculateAll(model)
		#expect(calculation.value(at: sheet.key(planes, sheet.item("This Year"), total), in: sheet) == .number(745))
		#expect(calculation.value(at: sheet.key(planes, sheet.item("Next Year"), total), in: sheet) == .number(894))
		#expect(bold(sheet, view0, sheet.key(planes, sheet.item("This Year"), total)) == true)
		#expect(bold(sheet, view0, sheet.key(planes, sheet.item("Next Year"), total)) == true)
		#expect(bold(sheet, view0, sheet.key(planes, sheet.item("This Year"), sheet.item("Canada"))) == false)
		#expect(bold(sheet, view0, sheet.key(sheet.item("Trains"), sheet.item("This Year"), total)) == false)
		// Both views share the styles while they apply styles to all views.
		#expect(bold(sheet, sheet.views[1], sheet.key(planes, sheet.item("This Year"), total)) == true)
	}

	@Test func cellSelectionStylesItsRectangleAndUndoRestores() throws {
		var sheet = try tutorial().worksheets[0]
		let view = sheet.views[0]
		let layout = ViewLayout(worksheet: sheet, view: view)
		let selection = Selection.cells(active: layout.cellKey(row: 0, column: 0), corner: layout.cellKey(row: 1, column: 0))
		let original = sheet
		let undo = sheet.apply(try #require(sheet.styling(selection, in: view, with: Style(italic: true, alignment: .center))))
		let resolver = StyleResolver(set: sheet.styles, worksheet: sheet)
		#expect(resolver.style(for: layout.cellKey(row: 0, column: 0)).italic == true)
		#expect(resolver.style(for: layout.cellKey(row: 1, column: 0)).alignment == .center)
		#expect(resolver.style(for: layout.cellKey(row: 2, column: 0)).italic == false)
		#expect(resolver.style(for: layout.cellKey(row: 0, column: 1)).italic == false)
		sheet.apply(undo)
		#expect(sheet == original)
	}

	@Test func laterRuleOverridesAndReplacesCoveredRule() throws {
		var sheet = try tutorial().worksheets[0]
		let view = sheet.views[0]
		let planes = sheet.item("Planes")
		let selection = Selection.items(ItemSelection(category: sheet.named("Travel").id, item: planes))
		sheet.apply(try #require(sheet.styling(selection, in: view, with: Style(bold: true))))
		sheet.apply(try #require(sheet.styling(selection, in: view, with: Style(bold: false))))
		#expect(sheet.styles.cellRules.count == 1)
		#expect(bold(sheet, sheet.views[0], sheet.key(planes, sheet.item("This Year"), sheet.item("Canada"))) == false)
		// A name of the item takes the same fields.
		let area = try #require(view.arrangement.area(of: sheet.named("Travel").id)?.area)
		#expect(sheet.styles.names[NameKey(item: planes, area: area)]?.bold == false)
	}

	@Test func numberFormatReachesCellsOnly() throws {
		var sheet = try tutorial().worksheets[0]
		let view = sheet.views[0]
		let planes = sheet.item("Planes")
		let selection = Selection.items(ItemSelection(category: sheet.named("Travel").id, item: planes))
		let currency = NumberFormat.number(NumberOptions(places: 2, currency: true))
		sheet.apply(try #require(sheet.styling(selection, in: view, with: Style(format: currency))))
		#expect(StyleResolver(set: sheet.styles, worksheet: sheet).style(for: sheet.key(planes, sheet.item("This Year"), sheet.item("Canada"))).format == currency)
		#expect(sheet.styles.names.isEmpty)
	}

	@Test func nameStyleFollowsAreaAfterPivot() throws {
		var sheet = try tutorial().worksheets[0]
		let travel = sheet.named("Travel").id
		let planes = sheet.item("Planes")
		let selection = Selection.items(ItemSelection(category: travel, items: [planes], active: planes, scope: .namesOnly))
		sheet.apply(try #require(sheet.styling(selection, in: sheet.views[0], with: Style(textColor: .color(StyleColor(red: 255, green: 0, blue: 0))))))
		let resolver = StyleResolver(set: sheet.styles, worksheet: sheet)
		#expect(resolver.nameStyle(NameKey(item: planes, area: .rows)).textColor == .color(StyleColor(red: 255, green: 0, blue: 0)))
		// Moved to the columns the name has the style of that place, and the
		// cells keep theirs.
		#expect(resolver.nameStyle(NameKey(item: planes, area: .columns)).textColor == .automatic)
		#expect(sheet.styles.cellRules.isEmpty)
	}

	@Test func newItemReplicatesStylesOfTheSelectedItem() throws {
		var sheet = try tutorial().worksheets[0]
		let travel = sheet.named("Travel").id
		let planes = sheet.item("Planes")
		let selection = Selection.items(ItemSelection(category: travel, item: planes))
		sheet.apply(try #require(sheet.styling(selection, in: sheet.views[0], with: Style(bold: true))))
		sheet.apply(try #require(sheet.resizing([planes], axis: .rows, to: 30, in: sheet.views[0])))
		let added = sheet.addItem(in: travel, next: planes, before: false)
		sheet.apply(added.edit)
		sheet.apply(try #require(sheet.replicatingStyles(of: planes, to: [added.item], in: travel)))
		#expect(bold(sheet, sheet.views[0], sheet.key(added.item, sheet.item("This Year"), sheet.item("Canada"))) == true)
		#expect(sheet.styles.names[NameKey(item: added.item, area: .rows)]?.bold == true)
		#expect(sheet.styles.height(of: added.item) == 30)
	}

	@Test func ownStylesWhenNotApplyingToAllViews() throws {
		var sheet = try tutorial().worksheets[0]
		var settings = sheet.views[1].settings
		settings.applyStylesToAllViews = false
		var switched = sheet
		let undo = switched.apply(.setViewSettings(sheet.views[1].id, settings))
		switched.apply(undo)
		#expect(switched == sheet)
		sheet.apply(.setViewSettings(sheet.views[1].id, settings))
		#expect(sheet.views[1].styles == sheet.styles)
		let planes = sheet.item("Planes")
		let selection = Selection.items(ItemSelection(category: sheet.named("Travel").id, item: planes))
		sheet.apply(try #require(sheet.styling(selection, in: sheet.views[1], with: Style(bold: true))))
		let key = sheet.key(planes, sheet.item("This Year"), sheet.itemID("Europe.Total", in: "Country"))
		#expect(bold(sheet, sheet.views[1], key) == true)
		#expect(bold(sheet, sheet.views[0], key) == false)
		#expect(sheet.styles.cellRules.isEmpty)
		// Applying to all views again drops the view's own styles.
		settings.applyStylesToAllViews = true
		let back = sheet.apply(.setViewSettings(sheet.views[1].id, settings))
		#expect(sheet.views[1].styles == nil)
		sheet.apply(back)
		#expect(bold(sheet, sheet.views[1], key) == true)
	}

	@Test func clearStylesRestoresDefaultsAndKeepsValues() throws {
		var sheet = try tutorial().worksheets[0]
		let view = sheet.views[0]
		let planes = sheet.item("Planes")
		let selection = Selection.items(ItemSelection(category: sheet.named("Travel").id, item: planes))
		sheet.apply(try #require(sheet.styling(selection, in: view, with: Style(bold: true, fillColor: .color(StyleColor(red: 1, green: 2, blue: 3))))))
		let cells = sheet.cells
		sheet.apply(try #require(sheet.clearingStyles(of: selection, in: view)))
		let style = StyleResolver(set: sheet.styles, worksheet: sheet).style(for: sheet.key(planes, sheet.item("This Year"), sheet.item("Canada")))
		#expect(style.bold == false)
		#expect(style.fillColor == Fill.none)
		#expect(sheet.styles.names[NameKey(item: planes, area: .rows)] == nil)
		#expect(sheet.cells == cells)
	}

	@Test func lineScopes() throws {
		var sheet = try tutorial().worksheets[0]
		let view = sheet.views[0]
		let planes = sheet.item("Planes")
		let travel = sheet.named("Travel").id
		let selection = Selection.items(ItemSelection(category: travel, item: planes))
		let thick = LineSpec(style: .thick)
		sheet.apply(try #require(sheet.settingLine(thick, scope: .selectedItem, of: selection, in: view)))
		#expect(sheet.styles.names[NameKey(item: planes, area: .rows)]?.line == thick)
		#expect(sheet.styles.cellRules.isEmpty)
		sheet.apply(try #require(sheet.settingLine(.none, scope: .levelGrid, of: selection, in: view)))
		#expect(sheet.styles.levelLines[LevelKey(category: travel, area: .rows)]?.grid == LineSpec.none)
		sheet.apply(try #require(sheet.settingLine(LineSpec(style: .double), scope: .topBottom, of: selection, in: view)))
		#expect(sheet.styles.lines.topBottom == LineSpec(style: .double))
	}

	@Test func gridStylesAgreeWithTheRulesCellByCell() throws {
		var sheet = try tutorial().worksheets[0]
		let view = sheet.views[0]
		let travel = sheet.named("Travel").id
		let country = sheet.named("Country").id
		let planes = sheet.item("Planes")
		let layout = ViewLayout(worksheet: sheet, view: view)
		// Rules on the rows, the columns, mixed areas and single cells.
		sheet.apply(try #require(sheet.styling(.items(ItemSelection(category: travel, item: planes)), in: view, with: Style(bold: true))))
		sheet.apply(try #require(sheet.styling(.items(ItemSelection(category: sheet.named("Hours").id, item: sheet.item("Next Year"))), in: view, with: Style(bold: false, italic: true))))
		sheet.apply(try #require(sheet.styling(.items(ItemSelection(category: travel, items: [planes], active: planes, refinements: [ItemSelection.Refinement(category: country, items: [sheet.item("Japan")])])), in: view, with: Style(alignment: .center))))
		sheet.apply(try #require(sheet.styling(cells: [layout.cellKey(row: 3, column: 1)], in: view, with: Style(format: .code("0.0")))))
		sheet.apply(try #require(sheet.styling(.cells(active: layout.cellKey(row: 1, column: 0), corner: layout.cellKey(row: 4, column: 1)), in: view, with: Style(fillColor: .color(StyleColor(red: 1, green: 2, blue: 3))))))
		let resolver = StyleResolver(set: sheet.styles, worksheet: sheet)
		let grid = GridStyles(set: sheet.styles, worksheet: sheet, layout: layout)
		for row in layout.rows.indices {
			for column in layout.columns.indices {
				#expect(grid.style(row: row, column: column) == resolver.style(for: layout.cellKey(row: row, column: column)), "row \(row), column \(column)")
			}
		}
	}

	@Test func sizesDefaultFromTheWorksheetFont() {
		let set = StyleSet(font: FontSpec(family: "", size: 12))
		#expect(set.defaultColumnWidth == 72)
		#expect(set.defaultRowHeight == 18)
		#expect(set.defaultRowBandWidth == 96)
		let large = StyleSet(font: FontSpec(family: "Helvetica", size: 20))
		#expect(large.defaultColumnWidth == 120)
		#expect(large.defaultRowHeight == 30)
		#expect(StyleSet().width(of: ItemID()) == 72)
	}

	@Test func stylesAndFormatsSurviveSaveAndReload() throws {
		var model = try tutorial()
		var sheet = model.worksheets[0]
		let planes = sheet.item("Planes")
		let travel = sheet.named("Travel").id
		let selection = Selection.items(ItemSelection(category: travel, item: planes))
		let view = sheet.views[0]
		sheet.apply(try #require(sheet.styling(selection, in: view, with: Style(
			format: .code("$,0.00;($,0.00)"), fontFamily: "Helvetica", fontSize: 14, bold: true, italic: true, underline: true,
			strikethrough: true, textColor: .color(StyleColor(red: 10, green: 20, blue: 30)), fillColor: .color(StyleColor(red: 200, green: 210, blue: 220)),
			alignment: .right
		))))
		sheet.apply(try #require(sheet.settingLine(LineSpec(style: .dashDot, color: StyleColor(red: 1, green: 1, blue: 1)), scope: .selectedItem, of: selection, in: view)))
		sheet.apply(try #require(sheet.settingLine(LineSpec(style: .medium), scope: .levelDivider, of: selection, in: view)))
		sheet.apply(try #require(sheet.resizing([sheet.item("This Year")], axis: .columns, to: 110, in: view)))
		sheet.apply(try #require(sheet.resizingBand(of: travel, area: .rows, to: 150, in: view)))
		var settings = sheet.views[1].settings
		settings.applyStylesToAllViews = false
		sheet.apply(.setViewSettings(sheet.views[1].id, settings))
		sheet.apply(try #require(sheet.styling(.items(ItemSelection(category: travel, item: sheet.item("Trains"))), in: sheet.views[1], with: Style(format: .region(.longDate)))))
		model.worksheets[0] = sheet
		model.apply(.setCustomFormats(["0.000", "Mon d"]))
		let reloaded = try FileFormat.decode(try FileFormat.encode(model))
		#expect(reloaded == model)
	}

	/// Fills are solid colours only: a fill pattern in an older file is
	/// left out and the rest of the style stays.
	@Test func fillPatternInAnOlderFileIsIgnored() throws {
		var model = try tutorial()
		var sheet = model.worksheets[0]
		let selection = Selection.items(ItemSelection(category: sheet.named("Travel").id, item: sheet.item("Planes")))
		sheet.apply(try #require(sheet.styling(selection, in: sheet.views[0], with: Style(bold: true))))
		model.worksheets[0] = sheet
		var json = try #require(try JSONSerialization.jsonObject(with: FileFormat.encode(model)) as? [String: Any])
		var sheets = try #require(json["worksheets"] as? [[String: Any]])
		var styles = try #require(sheets[0]["styles"] as? [String: Any])
		var names = try #require(styles["names"] as? [[String: Any]])
		var style = try #require(names.last?["style"] as? [String: Any])
		style["pattern"] = "diagonalGrid"
		names[names.count - 1]["style"] = style
		styles["names"] = names
		sheets[0]["styles"] = styles
		json["worksheets"] = sheets
		let reloaded = try FileFormat.decode(try JSONSerialization.data(withJSONObject: json))
		#expect(reloaded == model)
	}

	@Test func oldFileWithoutStylesOpensWithDefaults() throws {
		var json = try #require(try JSONSerialization.jsonObject(with: FileFormat.encode(try tutorial())) as? [String: Any])
		var sheets = try #require(json["worksheets"] as? [[String: Any]])
		sheets[0]["styles"] = nil
		json["worksheets"] = sheets
		let model = try FileFormat.decode(try JSONSerialization.data(withJSONObject: json))
		#expect(model.worksheets[0].styles == StyleSet())
		#expect(model.customFormats.isEmpty)
		#expect(model.worksheets[0].views.allSatisfy { $0.styles == nil })
	}

	@Test func entriesOfDeletedItemsAreDroppedWhenSaving() throws {
		var model = try tutorial()
		var sheet = model.worksheets[0]
		let travel = sheet.named("Travel").id
		let trains = sheet.item("Trains")
		sheet.apply(try #require(sheet.styling(.items(ItemSelection(category: travel, item: trains)), in: sheet.views[0], with: Style(bold: true))))
		sheet.apply(try sheet.deleteItems([trains], in: travel).edit)
		model.worksheets[0] = sheet
		let reloaded = try FileFormat.decode(try FileFormat.encode(model))
		#expect(reloaded.worksheets[0].styles.cellRules.isEmpty)
		#expect(reloaded.worksheets[0].styles.names.isEmpty)
	}

	@Test func unreadableStyleFieldsAreSkipped() throws {
		let json = #"{"cellRules":[{"target":[],"style":{"bold":true,"pattern":"stripes","fillColor":"red"}}],"font":{"family":"","size":200}}"#
		let set = try JSONDecoder().decode(StyleSet.self, from: Data(json.utf8))
		#expect(set.cellRules == [CellRule(target: StyleTarget(), style: Style(bold: true))])
		#expect(set.font.size == 72)
	}
}
