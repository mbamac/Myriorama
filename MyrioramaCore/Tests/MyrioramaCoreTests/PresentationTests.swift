// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation
import Testing
@testable import MyrioramaCore

private func shape(_ kind: ObjectKind = .rectangle, _ x: Double, _ y: Double, _ width: Double, _ height: Double) -> PresentationObject {
	PresentationObject(kind: kind, frame: PageRect(x: x, y: y, width: width, height: height), style: .shape())
}

private func line(from start: PagePoint, to end: PagePoint) -> PresentationObject {
	PresentationObject(kind: .line(start: Corner.of(start, from: end)), frame: PageRect(start, end), style: .shape())
}

/// A model with one presentation holding `objects`.
private func modelWithPresentation(_ objects: [PresentationObject] = []) -> (Model, PresentationID) {
	var model = Model.makeNew()
	let added = model.addPresentation()
	model.apply(added.edit)
	model.apply(.setObjects(added.presentation, objects))
	return (model, added.presentation)
}

struct PresentationModelTests {
	@Test func newPresentationTakesTheSmallestFreeNumberAndStartsEmpty() throws {
		var model = Model.makeNew()
		let first = model.addPresentation()
		model.apply(first.edit)
		let second = model.addPresentation()
		model.apply(second.edit)
		#expect(model.presentations.map(\.name) == ["Presentation1", "Presentation2"])
		#expect(model.presentations[0].objects.isEmpty)
		model.apply(.removePresentation(first.presentation))
		#expect(model.addedPresentationName == "Presentation1")
	}

	@Test func partNamesAreUniqueAcrossWorksheetsAndPresentations() throws {
		var (model, id) = modelWithPresentation()
		#expect(throws: NameError.inUse("worksheet1")) {
			try model.renamePresentation(id, to: "worksheet1")
		}
		model.apply(try #require(try model.renamePresentation(id, to: "Report")))
		#expect(throws: NameError.inUse("Report")) {
			try model.renameWorksheet(model.worksheets[0].id, to: "Report")
		}
		model.apply(.renamePresentation(id, "Worksheet2"))
		#expect(model.addedWorksheetName == "Worksheet3")
	}

	@Test func presentationEditsReturnTheirInverse() throws {
		let (model, id) = modelWithPresentation([shape(.oval, 10, 10, 50, 40)])
		var settings = model.presentations[0].settings
		settings.horizontalPages = 3
		settings.showGrid = true
		let edits: [ModelEdit] = [
			.renamePresentation(id, "Slides"),
			.setObjects(id, [shape(.rectangle, 0, 0, 5, 5)]),
			.setPresentationSettings(id, settings),
			.setPresentationNote(id, "For the board."),
			.insertPresentation(Presentation(name: "Other"), index: 0),
			.removePresentation(id),
		]
		for edit in edits {
			var changed = model
			let inverse = changed.apply(edit)
			#expect(changed != model, "\(edit)")
			changed.apply(inverse)
			#expect(changed == model, "\(edit)")
		}
	}

	@Test func presentationEditsNeitherRecalculateNorChangeStructure() {
		let edit = ModelEdit.setObjects(PresentationID(), [])
		#expect(edit.changedCellsOnly == [:])
		#expect(!edit.changesStructure)
	}
}

struct PresentationFileTests {
	/// One object of every kind, a group, styles and settings.
	private func richModel() throws -> Model {
		let model = try makeTravelModel()
		let sheet = model.worksheets[0]
		var style = ObjectStyle.shape()
		style.line = LineSpec(style: .dashed, color: StyleColor(red: 200, green: 10, blue: 10))
		style.arrows = .both
		style.fill = .color(StyleColor(red: 1, green: 2, blue: 3))
		style.shadow = .large
		style.font = FontSpec(family: "Helvetica", size: 18)
		style.bold = true
		style.alignment = .center
		let hotview = Hotview(worksheet: sheet.id, view: sheet.views[0].id, region: .items(category: sheet.rowCategory.id, items: [sheet.rowCategory.items[0].id], refinements: []))
		let objects = [
			PresentationObject(kind: .line(start: .bottomLeft), frame: PageRect(x: 10, y: 20, width: 100, height: 30), style: style),
			shape(.oval, 5, 5, 40, 40),
			PresentationObject(kind: .text("Quarterly\nreport"), frame: PageRect(x: 50, y: 60, width: 144, height: 36), style: style),
			PresentationObject(kind: .image(data: Data([0x89, 0x50, 0x4E, 0x47]), type: "public.png"), frame: PageRect(x: 0, y: 200, width: 64, height: 32), style: .plain()),
			PresentationObject(kind: .hotview(hotview), frame: PageRect(x: 24, y: 300, width: 300, height: 120), style: .plain()),
			.group([shape(.rectangle, 400, 10, 20, 20), shape(.oval, 430, 40, 10, 10)]),
		]
		var settings = PresentationSettings(gridWidth: 12, gridHeight: 8, showGrid: true, alignToGrid: true, horizontalPages: 2, verticalPages: 3, showPageBreaks: false, paper: PageSize(width: 595, height: 842))
		settings.alignToGrid = true
		var result = model
		result.presentations = [Presentation(name: "Presentation1", objects: objects, settings: settings, note: "Draft")]
		return result
	}

	@Test func savedPresentationReadsBackEqual() throws {
		let model = try richModel()
		let read = try FileFormat.decode(try FileFormat.encode(model))
		#expect(read == model)
		#expect(read.presentations[0].settings.pageWidth == 595 - 72)
	}

	@Test func modelWithoutPresentationsWritesNoPresentationField() throws {
		let data = try FileFormat.encode(Model.makeNew())
		#expect(!String(decoding: data, as: UTF8.self).contains("presentations"))
		#expect(try FileFormat.decode(data).presentations.isEmpty)
	}

	@Test func unknownObjectKindMakesTheFileUnreadable() throws {
		let text = String(decoding: try FileFormat.encode(try richModel()), as: UTF8.self)
		let changed = text.replacingOccurrences(of: "\"oval\":{}", with: "\"sticker\":{}")
		#expect(changed != text)
		#expect(throws: FileFormatError.unreadable) {
			try FileFormat.decode(Data(changed.utf8))
		}
	}

	@Test func repeatedObjectIdentifiersMakeTheFileUnreadable() throws {
		var model = try richModel()
		model.presentations[0].objects.append(model.presentations[0].objects[1])
		#expect(throws: FileFormatError.unreadable) {
			try FileFormat.decode(try FileFormat.encode(model))
		}
	}

	@Test func hotviewOfAMissingViewIsRead() throws {
		var model = try richModel()
		let hotview = Hotview(worksheet: WorksheetID(), view: ViewID(), region: .wholeView)
		model.presentations[0].objects.append(PresentationObject(kind: .hotview(hotview), frame: PageRect(x: 0, y: 0, width: 10, height: 10), style: .plain()))
		let read = try FileFormat.decode(try FileFormat.encode(model))
		#expect(read.presentations[0].hotviews.contains(hotview))
	}
}

struct PresentationOrderTests {
	let a = shape(.rectangle, 0, 0, 10, 10)
	let b = shape(.oval, 20, 0, 10, 10)
	let c = shape(.rectangle, 40, 0, 10, 10)
	let d = shape(.oval, 60, 0, 10, 10)

	private var presentation: Presentation {
		Presentation(name: "P", objects: [a, b, c, d])
	}

	@Test func bringToFrontKeepsTheOrderOfTheSelection() throws {
		let objects = try #require(presentation.bringingToFront([a.id, c.id]))
		#expect(objects.map(\.id) == [b.id, d.id, a.id, c.id])
		#expect(presentation.bringingToFront([d.id]) == nil)
	}

	@Test func sendToBackKeepsTheOrderOfTheSelection() throws {
		let objects = try #require(presentation.sendingToBack([b.id, d.id]))
		#expect(objects.map(\.id) == [b.id, d.id, a.id, c.id])
		#expect(presentation.sendingToBack([a.id]) == nil)
	}

	@Test func groupStandsWhereItsTopmostMemberStood() throws {
		let grouped = try #require(presentation.grouping([a.id, c.id]))
		#expect(grouped.objects.count == 3)
		#expect(grouped.objects.map(\.id) == [b.id, grouped.group, d.id])
		let group = grouped.objects[1]
		#expect(group.members.map(\.id) == [a.id, c.id])
		#expect(group.frame == PageRect(x: 0, y: 0, width: 50, height: 10))
	}

	@Test func groupingNeedsTwoObjects() {
		#expect(presentation.grouping([a.id]) == nil)
	}

	@Test func ungroupPutsTheMembersBackInPlaceOneLevelAtATime() throws {
		let inner = try #require(presentation.grouping([a.id, b.id]))
		let nested = try #require(Presentation(name: "P", objects: inner.objects).grouping([inner.group, c.id]))
		let once = try #require(Presentation(name: "P", objects: nested.objects).ungrouping([nested.group]))
		#expect(once.objects.map(\.id) == [inner.group, c.id, d.id])
		#expect(once.members == [inner.group, c.id])
		let twice = try #require(Presentation(name: "P", objects: once.objects).ungrouping([inner.group]))
		#expect(twice.objects == [a, b, c, d])
	}

	@Test func groupMovesAndScalesItsMembers() throws {
		let group = PresentationObject.group([a, c])
		let moved = group.moved(dx: 5, dy: 7)
		#expect(moved.members.map(\.frame) == [PageRect(x: 5, y: 7, width: 10, height: 10), PageRect(x: 45, y: 7, width: 10, height: 10)])
		let scaled = group.reframed(PageRect(x: 0, y: 0, width: 100, height: 20))
		#expect(scaled.members.map(\.frame) == [PageRect(x: 0, y: 0, width: 20, height: 20), PageRect(x: 80, y: 0, width: 20, height: 20)])
	}

	@Test func styleOfAGroupChangesItsMembers() {
		let group = PresentationObject.group([a, b])
		let red = StyleColor(red: 255, green: 0, blue: 0)
		let styled = group.restyled { $0.fill = .color(red) }
		#expect(styled.members.allSatisfy { $0.style.fill == .color(red) })
		#expect(styled.styleSource.id == a.id)
	}
}

struct PresentationSelectionTests {
	@Test func clickHitsTheTopmostObjectAndLinesNearby() {
		let low = shape(.rectangle, 0, 0, 100, 100)
		let high = shape(.oval, 50, 50, 100, 100)
		let diagonal = line(from: PagePoint(x: 200, y: 0), to: PagePoint(x: 300, y: 100))
		let presentation = Presentation(name: "P", objects: [low, high, diagonal])
		#expect(presentation.object(at: PagePoint(x: 60, y: 60)) == high.id)
		#expect(presentation.object(at: PagePoint(x: 10, y: 10)) == low.id)
		#expect(presentation.object(at: PagePoint(x: 252, y: 48)) == diagonal.id)
		// Inside the line's frame but far from the line itself.
		#expect(presentation.object(at: PagePoint(x: 290, y: 10)) == nil)
	}

	@Test func rectangleSelectsOnlyObjectsWhollyInside() {
		let inside = shape(.rectangle, 10, 10, 20, 20)
		let across = shape(.rectangle, 25, 25, 20, 20)
		let presentation = Presentation(name: "P", objects: [inside, across])
		#expect(presentation.objects(within: PageRect(x: 0, y: 0, width: 40, height: 40)) == [inside.id])
	}
}

struct PresentationGeometryTests {
	@Test func shiftDrawsLinesAtFortyFiveDegreeStepsAndSquares() {
		let start = PagePoint(x: 0, y: 0)
		let flat = ObjectGeometry.drawn(.line, from: start, to: PagePoint(x: 100, y: 10), constrained: true)
		#expect(flat.frame.height == 0)
		#expect(flat.frame.width == hypot(100, 10))
		let diagonal = ObjectGeometry.drawn(.line, from: start, to: PagePoint(x: 100, y: 90), constrained: true)
		#expect(abs(diagonal.frame.width - diagonal.frame.height) < 1e-9)
		#expect(diagonal.start == .topLeft)
		let square = ObjectGeometry.drawn(.rectangle, from: PagePoint(x: 50, y: 50), to: PagePoint(x: 10, y: 80), constrained: true)
		#expect(square.frame == PageRect(x: 10, y: 50, width: 40, height: 40))
	}

	@Test func lineDrawnUpwardsStartsAtItsBottomCorner() {
		let drawn = ObjectGeometry.drawn(.line, from: PagePoint(x: 0, y: 50), to: PagePoint(x: 80, y: 0), constrained: false)
		let object = PresentationObject(kind: .line(start: drawn.start), frame: drawn.frame, style: .shape())
		#expect(object.endPoints?.start == PagePoint(x: 0, y: 50))
		#expect(object.endPoints?.end == PagePoint(x: 80, y: 0))
	}

	@Test func clickWithoutDraggingGivesTheDefaultSize() {
		#expect(ObjectGeometry.clicked(.oval, at: PagePoint(x: 5, y: 6)) == PageRect(x: 5, y: 6, width: 72, height: 72))
		#expect(ObjectGeometry.clicked(.line, at: PagePoint(x: 5, y: 6)) == PageRect(x: 5, y: 6, width: 72, height: 0))
		#expect(ObjectGeometry.clicked(.text, at: PagePoint(x: 0, y: 0)) == PageRect(x: 0, y: 0, width: 144, height: 36))
	}

	@Test func sideHandlesChangeOneAxisAndCornersKeepProportionsWithShift() {
		let object = shape(.rectangle, 10, 10, 100, 50)
		let wider = ObjectGeometry.resized(object, handle: .right, to: PagePoint(x: 150, y: 999), keepAspect: false)
		#expect(wider.frame == PageRect(x: 10, y: 10, width: 140, height: 50))
		let proportional = ObjectGeometry.resized(object, handle: .corner(.bottomRight), to: PagePoint(x: 210, y: 70), keepAspect: true)
		#expect(proportional.frame == PageRect(x: 10, y: 10, width: 200, height: 100))
		let free = ObjectGeometry.resized(object, handle: .corner(.bottomRight), to: PagePoint(x: 210, y: 70), keepAspect: false)
		#expect(free.frame == PageRect(x: 10, y: 10, width: 200, height: 60))
	}

	@Test func draggingAHandlePastTheOppositeEdgeTurnsTheObjectOver() {
		let object = shape(.rectangle, 10, 10, 100, 50)
		let turned = ObjectGeometry.resized(object, handle: .left, to: PagePoint(x: 150, y: 0), keepAspect: false)
		#expect(turned.frame == PageRect(x: 110, y: 10, width: 40, height: 50))
		let flat = ObjectGeometry.resized(object, handle: .bottom, to: PagePoint(x: 0, y: 10), keepAspect: false)
		#expect(flat.frame.height == PresentationObject.minimumSize)
	}

	@Test func lineHandlesMoveOneEnd() {
		let object = line(from: PagePoint(x: 0, y: 0), to: PagePoint(x: 100, y: 0))
		let moved = ObjectGeometry.resized(object, handle: .end, to: PagePoint(x: -50, y: 40), keepAspect: false)
		#expect(moved.endPoints?.start == PagePoint(x: 0, y: 0))
		#expect(moved.endPoints?.end == PagePoint(x: -50, y: 40))
		#expect(ObjectGeometry.handles(of: object) == [.start, .end])
	}

	@Test func shiftMovesAlongTheAxisOfTheLargerOffset() {
		#expect(ObjectGeometry.axisConstrained(dx: 30, dy: -10) == (30, 0))
		#expect(ObjectGeometry.axisConstrained(dx: 3, dy: -10) == (0, -10))
	}

	@Test func gridDefaultsAndSnapping() {
		let settings = PresentationSettings()
		#expect(settings.gridWidth == 6)
		#expect(settings.gridHeight == 6)
		#expect(!settings.showGrid)
		#expect(!settings.alignToGrid)
		#expect(settings.showPageBreaks)
		#expect(settings.horizontalPages == 1 && settings.verticalPages == 1)
		#expect(settings.snapped(PagePoint(x: 8.9, y: 2.9)) == PagePoint(x: 6, y: 0))
	}

	@Test func pagesAreThePaperInPortraitWithoutHalfInchMargins() {
		let settings = PresentationSettings(horizontalPages: 2, verticalPages: 3, paper: PageSize(width: 792, height: 612))
		#expect(settings.pageWidth == 540)
		#expect(settings.pageHeight == 720)
		#expect(settings.pagesRect == PageRect(x: 0, y: 0, width: 1080, height: 2160))
	}

	@Test func surfaceGrowsToObjectsOutsideThePages() {
		var presentation = Presentation(name: "P", objects: [shape(.rectangle, 600, -20, 50, 50)])
		presentation.settings = PresentationSettings()
		#expect(presentation.surface == PageRect(x: 0, y: -20, width: 650, height: 740))
	}

	@Test func placementMovesAwayFromAnObjectOfTheSameFrame() {
		let presentation = Presentation(name: "P", objects: [shape(.rectangle, 24, 24, 100, 50)])
		#expect(presentation.placement(width: 100, height: 50) == PageRect(x: 36, y: 36, width: 100, height: 50))
		#expect(presentation.placement(width: 10, height: 50) == PageRect(x: 24, y: 24, width: 10, height: 50))
		let fitted = presentation.fitted(width: 1080, height: 100)
		#expect(fitted.width == 540)
		#expect(fitted.height == 50)
	}

	@Test func arrowheadGrowsWithTheLineWeight() {
		var style = ObjectStyle.shape()
		#expect(style.arrowLength == 9)
		style.line.style = .thick
		#expect(style.arrowLength == 15)
	}

	@Test func shadowsComeInThreeSizes() {
		#expect(ObjectShadow.allCases.map(\.offset) == [0, 2, 5])
	}

	@Test func textBlocksStartLeftAlignedWithoutALine() {
		let style = ObjectStyle.plain()
		#expect(style.alignment == .left)
		#expect(style.line.style == .none)
		#expect(ObjectStyle.shape().line.style == .thin)
		#expect(ObjectStyle.shape().fill == .none)
	}
}

/// The state after grouping France and Germany as Europe with a Total,
/// Travel outside Country in the rows and Hours in the columns.
func europeModel() throws -> Model {
	var model = try makeCountryModel()
	var worksheet = model.worksheets[0]
	worksheet.apply(.setFormulas(worksheet.formulasSettingText("Next Year = This Year * 1.2", at: 0)))
	let country = worksheet.named("Country").id
	let created = try worksheet.createGroup(items: [worksheet.item("France"), worksheet.item("Germany")], groups: [], in: country)
	worksheet.apply(created.edit)
	worksheet.apply(try #require(try worksheet.renameGroup(created.group, in: country, to: "Europe")))
	_ = try worksheet.addSummary(.total, to: "Europe", in: "Country")
	worksheet.apply(.setArrangement(worksheet.views[0].id, Arrangement(rows: [worksheet.named("Travel").id, country], columns: [worksheet.named("Hours").id])))
	model.worksheets[0] = worksheet
	return model
}

struct HotviewTests {
	private func shownValues(_ model: Model, _ hotview: Hotview) throws -> [[Double]] {
		let sheet = model.worksheets[0]
		let source = try #require(sheet.hotviewSource(hotview, pageItems: [:]))
		let results = calculated(model).results(of: sheet.id)
		return source.rows.map { row in
			source.columns.map { column in
				let key = source.layout.cellKey(row: row, column: column)
				if case .number(let value) = sheet.cells[key] ?? results[key] {
					return value
				}
				return .nan
			}
		}
	}

	@Test func hotviewOfTheEuropeTotalFollowsTheData() throws {
		var model = try europeModel()
		let sheet = model.worksheets[0]
		let total = sheet.item("Total")
		let selection = Selection.items(ItemSelection(category: sheet.named("Country").id, item: total))
		let region = sheet.hotviewRegion(for: selection, layout: ViewLayout(worksheet: sheet, view: sheet.views[0]))
		let hotview = Hotview(worksheet: sheet.id, view: sheet.views[0].id, region: region)
		let source = try #require(sheet.hotviewSource(hotview, pageItems: [:]))
		#expect(source.layout.rows.count == 3)
		#expect(source.layout.rows.allSatisfy { $0.contains(total) })
		#expect(try shownValues(model, hotview) == [[745, 894], [890, 1068], [535, 642]])

		let france = sheet.key(sheet.item("Planes"), sheet.item("This Year"), sheet.item("France"))
		model.worksheets[0].apply(.setCells([france: .number(500)]))
		#expect(try shownValues(model, hotview)[0] == [925, 1110])
	}

	@Test func selectAllCellsMakesAHotviewOfTheWholeView() throws {
		let model = try europeModel()
		let sheet = model.worksheets[0]
		let layout = ViewLayout(worksheet: sheet, view: sheet.views[0])
		let all = Selection.cells(active: layout.cellKey(row: 0, column: 0), corner: layout.cellKey(row: layout.rows.count - 1, column: layout.columns.count - 1))
		#expect(sheet.hotviewRegion(for: all, layout: layout) == .wholeView)
		#expect(sheet.hotviewRegion(for: .category(sheet.named("Hours").id), layout: layout) == .wholeView)
	}

	@Test func hotviewOfCellsShowsTheirRectangle() throws {
		let model = try europeModel()
		let sheet = model.worksheets[0]
		let layout = ViewLayout(worksheet: sheet, view: sheet.views[0])
		let cells = Selection.cells(active: layout.cellKey(row: 1, column: 1), corner: layout.cellKey(row: 2, column: 1))
		let region = sheet.hotviewRegion(for: cells, layout: layout)
		let source = try #require(sheet.hotviewSource(Hotview(worksheet: sheet.id, view: sheet.views[0].id, region: region), pageItems: [:]))
		#expect(source.rows == 1..<3)
		#expect(source.columns == 1..<2)
	}

	@Test func hotviewOfCellsThatAreGoneShowsTheWholeView() throws {
		let model = try europeModel()
		let sheet = model.worksheets[0]
		let gone = CellKey(sheet.categories.map { _ in ItemID() })
		let source = try #require(sheet.hotviewSource(Hotview(worksheet: sheet.id, view: sheet.views[0].id, region: .cells(active: gone, corner: gone)), pageItems: [:]))
		#expect(source.rows == 0..<source.layout.rows.count)
	}

	@Test func hotviewOfAViewThatIsGoneHasNoSource() throws {
		let model = try europeModel()
		#expect(model.worksheets[0].hotviewSource(Hotview(worksheet: model.worksheets[0].id, view: ViewID(), region: .wholeView), pageItems: [:]) == nil)
	}

	@Test func deletingTheSourceTurnsHotviewsIntoPictures() throws {
		var model = try europeModel()
		let sheet = model.worksheets[0]
		let hotview = Hotview(worksheet: sheet.id, view: sheet.views[0].id, region: .wholeView)
		let inGroup = PresentationObject.group([PresentationObject(kind: .hotview(hotview), frame: PageRect(x: 0, y: 0, width: 10, height: 10), style: .plain()), shape(.oval, 20, 0, 5, 5)])
		model.presentations = [Presentation(name: "P", objects: [inGroup])]
		let edits = model.replacingLinkedObjects(of: sheet.id, view: sheet.views[0].id) { _ in (Data([1, 2, 3]), "public.png") }
		#expect(edits.count == 1)
		for edit in edits {
			model.apply(edit)
		}
		#expect(model.presentations[0].hotviews.isEmpty)
		#expect(model.presentations[0].objects[0].members[0].kind == .image(data: Data([1, 2, 3]), type: "public.png"))
		#expect(model.replacingLinkedObjects(of: sheet.id, view: nil) { _ in nil }.isEmpty)
	}
}
