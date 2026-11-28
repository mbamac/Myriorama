// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation
import Testing
@testable import MyrioramaCore

struct SelectionTests {
	private func setup() throws -> (Worksheet, ViewLayout) {
		let worksheet = try makeCountryModel().worksheets[0]
		return (worksheet, ViewLayout(worksheet: worksheet, view: worksheet.views[0]))
	}

	@Test func itemSelectionCoversItsCellsInEveryOuterItem() throws {
		let (worksheet, layout) = try setup()
		let planes = worksheet.item("Planes")
		let selection = Selection.items(ItemSelection(category: worksheet.named("Travel").id, item: planes))
		let coverage = SelectionCoverage(selection: selection, layout: layout, worksheet: worksheet)
		let covered = layout.rows.indices.filter { coverage.coversCell(row: $0, column: 0) }
		#expect(covered == [0, 3, 6, 9])
		#expect(coverage.mark(.rows, level: 1, entry: 3) == .selected)
		#expect(coverage.mark(.rows, level: 1, entry: 4) == .none)
		#expect(worksheet.selectionName(selection) == "Planes")
	}

	@Test func shiftClickOnOtherCategoryRefinesToOccurrences() throws {
		let (worksheet, layout) = try setup()
		let travel = worksheet.named("Travel").id
		let hours = worksheet.named("Hours").id
		let planes = ItemSelection(category: travel, item: worksheet.item("Planes"))
		let refined = worksheet.shiftSelecting(.item(worksheet.item("This Year")), of: hours, in: planes)
		let selection = Selection.items(refined)
		#expect(worksheet.selectionName(selection) == "Planes:This Year")
		let coverage = SelectionCoverage(selection: selection, layout: layout, worksheet: worksheet)
		#expect(coverage.coversCell(row: 0, column: 0))
		#expect(!coverage.coversCell(row: 0, column: 1))
		#expect(coverage.mark(.columns, level: 0, entry: 0) == .refining)
		#expect(coverage.mark(.columns, level: 0, entry: 1) == .none)
	}

	@Test func refinementInSameAreaNarrowsOccurrences() throws {
		let (worksheet, layout) = try setup()
		let planes = ItemSelection(category: worksheet.named("Travel").id, item: worksheet.item("Planes"))
		let refined = worksheet.shiftSelecting(.item(worksheet.item("France")), of: worksheet.named("Country").id, in: planes)
		let coverage = SelectionCoverage(selection: .items(refined), layout: layout, worksheet: worksheet)
		#expect(layout.rows.indices.filter { coverage.coversCell(row: $0, column: 0) } == [6])
		#expect(coverage.mark(.rows, level: 1, entry: 6) == .selected)
		#expect(coverage.mark(.rows, level: 1, entry: 0) == .none)
		#expect(coverage.mark(.rows, level: 0, entry: 6) == .refining)
	}

	@Test func shiftClickInSameCategoryExtendsAndNarrows() throws {
		let (worksheet, _) = try setup()
		let country = worksheet.named("Country").id
		var selection = ItemSelection(category: country, item: worksheet.item("Japan"))
		selection = worksheet.shiftSelecting(.item(worksheet.item("Germany")), of: country, in: selection)
		#expect(selection.items == ["Japan", "France", "Germany"].map(worksheet.item))
		selection = worksheet.shiftSelecting(.item(worksheet.item("France")), of: country, in: selection)
		#expect(selection.items == ["Japan", "France"].map(worksheet.item))
		selection = worksheet.shiftSelecting(.item(worksheet.item("Canada")), of: country, in: selection)
		#expect(selection.items == ["Canada", "Japan"].map(worksheet.item))
		#expect(selection.active == worksheet.item("Japan"))
	}

	@Test func namesOnlyAndCellsOnlyScopes() throws {
		let (worksheet, layout) = try setup()
		var items = ItemSelection(category: worksheet.named("Travel").id, item: worksheet.item("Planes"))
		items.scope = .namesOnly
		var coverage = SelectionCoverage(selection: .items(items), layout: layout, worksheet: worksheet)
		#expect(!coverage.coversCell(row: 0, column: 0))
		#expect(coverage.mark(.rows, level: 1, entry: 0) == .selected)
		items.scope = .cellsOnly
		coverage = SelectionCoverage(selection: .items(items), layout: layout, worksheet: worksheet)
		#expect(coverage.coversCell(row: 0, column: 0))
		#expect(coverage.mark(.rows, level: 1, entry: 0) == .none)
	}

	@Test func cellRectangleCoversCellsBetweenCorners() throws {
		let (worksheet, layout) = try setup()
		let selection = Selection.cells(active: layout.cellKey(row: 4, column: 1), corner: layout.cellKey(row: 2, column: 0))
		let coverage = SelectionCoverage(selection: selection, layout: layout, worksheet: worksheet)
		#expect(coverage.coversCell(row: 2, column: 0))
		#expect(coverage.coversCell(row: 4, column: 1))
		#expect(!coverage.coversCell(row: 5, column: 1))
		#expect(worksheet.selectionName(selection) == worksheet.cellName(layout.cellKey(row: 4, column: 1)))
	}

	@Test func cellRectangleCanSpanPages() throws {
		var worksheet = try makeCountryModel().worksheets[0]
		let travel = worksheet.named("Travel").id
		worksheet.apply(try #require(try worksheet.moveCategory(travel, in: worksheet.views[0].id, to: .pages, at: 0)))
		var view = worksheet.views[0]
		let layout = ViewLayout(worksheet: worksheet, view: view)
		let corner = layout.cellKey(row: 1, column: 0, pages: [worksheet.item("Trains")])
		let selection = Selection.cells(active: layout.cellKey(row: 0, column: 0), corner: corner)
		view.pageItems[travel] = worksheet.item("Trains")
		let second = ViewLayout(worksheet: worksheet, view: view)
		#expect(SelectionCoverage(selection: selection, layout: second, worksheet: worksheet).coversCell(row: 1, column: 0))
		view.pageItems[travel] = worksheet.item("Automobiles")
		let third = ViewLayout(worksheet: worksheet, view: view)
		#expect(!SelectionCoverage(selection: selection, layout: third, worksheet: worksheet).coversCell(row: 1, column: 0))
	}

	@Test func categorySelectionIsNamedAfterCategory() throws {
		let (worksheet, _) = try setup()
		#expect(worksheet.selectionName(.category(worksheet.named("Hours").id)) == "Hours")
	}
}
