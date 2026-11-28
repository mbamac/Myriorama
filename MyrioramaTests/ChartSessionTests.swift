// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import CoreGraphics
import Foundation
import MyrioramaCore
import Testing
import UniformTypeIdentifiers
@testable import Myriorama

/// Charts through a window's session: making them, changing them, their
/// pictures and the clipboard.
@MainActor
struct ChartSessionTests {
	let document: MyrioramaDocument
	let undoManager = UndoManager()
	let session: WorksheetSession
	let pasteboard = MemoryPasteboard()

	/// Travel in the rows, the years in the columns, a second view the
	/// other way round.
	init() {
		let travel = ItemCategory(name: "Travel", letter: "A", nextNumber: 4, items: ["Planes", "Trains", "Automobiles"].map { Item(name: $0) })
		let hours = ItemCategory(name: "Hours", letter: "B", nextNumber: 3, items: ["This Year", "Next Year"].map { Item(name: $0) })
		var sheet = Worksheet(name: "Travel", categories: [travel, hours], formulas: [Formula(text: "")], views: [
			SheetView(name: "View1", rows: [travel.id], columns: [hours.id]),
			SheetView(name: "View2", rows: [hours.id], columns: [travel.id]),
		])
		let values: [[Double]] = [[745, 894], [890, 1068], [535, 642]]
		var cells: [CellKey: CellValue?] = [:]
		for (row, item) in travel.items.enumerated() {
			for (column, year) in hours.items.enumerated() {
				cells[CellKey([item.id, year.id])] = .number(values[row][column])
			}
		}
		sheet.apply(.setCells(cells))
		document = MyrioramaDocument(model: Model(worksheets: [sheet]))
		undoManager.groupsByEvent = false
		document.undoManager = undoManager
		session = WorksheetSession(document: document)
		session.pasteboard = pasteboard
		session.settings = UserDefaults(suiteName: "MyrioramaTests.\(UUID().uuidString)")!
		session.locale = Locale(identifier: "en_US")
	}

	private var presentation: PresentationSession {
		session.presentation
	}

	private var objects: [PresentationObject] {
		presentation.presentation?.objects ?? []
	}

	private var sheet: Worksheet {
		document.model.worksheets[0]
	}

	private func step(_ body: () -> Void) {
		undoManager.beginUndoGrouping()
		body()
		undoManager.endUndoGrouping()
	}

	/// Selects the row items of Travel in the first view.
	private func selectTravel() {
		let travel = sheet.categories[0]
		session.showView(sheet.views[0].id, of: sheet.id)
		session.select(.items(ItemSelection(category: travel.id, items: travel.items.map(\.id), active: travel.items[0].id)))
	}

	private func chartData() throws -> ChartData {
		let chart = try #require(objects.last?.chart)
		return try #require(session.chartData(of: chart))
	}

	@Test func chartOfRowItemsGoesIntoANewPresentationThenTheChosenOne() throws {
		selectTravel()
		#expect(session.canCreateChart)
		step { session.requestChart() }
		#expect(!session.chartRequested)
		#expect(document.model.presentations.count == 1)
		#expect(undoManager.undoActionName == String(localized: Strings.actionCreateChart))
		#expect(session.selectionName == "Chart")
		let chart = try #require(objects.first?.chart)
		#expect(chart.settings.type == .bar)
		#expect(chart.settings.series == .rows)
		#expect(chart.settings.title == "View1")
		#expect(objects[0].frame.width == Chart.defaultSize.width)
		let data = try chartData()
		#expect(data.series.map(\.name) == ["Planes", "Trains", "Automobiles"])
		#expect(data.positions.map(\.name) == ["This Year", "Next Year"])
		#expect(data.series.map(\.values) == [[745, 894], [890, 1068], [535, 642]])

		selectTravel()
		session.requestChart()
		#expect(session.chartRequested)
		step { session.createChart(in: document.model.presentations[0].id) }
		#expect(objects.count == 2)
		undoManager.undo()
		undoManager.undo()
		#expect(document.model.presentations.isEmpty)
	}

	@Test func titleLegendLabelAndTypeChangeInOneStepEach() throws {
		selectTravel()
		step { session.createChart(in: nil) }
		let id = objects[0].id
		let planes = try chartData().series[0].items

		presentation.chartLabelEditor = ChartLabelEditor(object: id, target: .title, frame: PageRect(x: 0, y: 0, width: 50, height: 20), text: "Travel hours")
		step { presentation.endChartLabelEditing() }
		#expect(objects[0].chart?.settings.title == "Travel hours")
		#expect(undoManager.undoActionName == String(localized: Strings.actionChangeChart))

		presentation.chartLabelEditor = ChartLabelEditor(object: id, target: .entry(planes), frame: PageRect(x: 0, y: 0, width: 50, height: 20), text: "Air")
		step { presentation.endChartLabelEditing() }
		#expect(try chartData().series.map(\.name) == ["Air", "Trains", "Automobiles"])

		// A label left as it was changes nothing.
		let revision = document.revision
		presentation.chartLabelEditor = ChartLabelEditor(object: id, target: .entry(planes), frame: PageRect(x: 0, y: 0, width: 50, height: 20), text: "Air")
		presentation.endChartLabelEditing()
		#expect(document.revision == revision)

		step { presentation.changeChart(id) { $0.type = .horizontalBar } }
		#expect(objects[0].chart?.settings.type == .horizontalBar)
		#expect(objects[0].chart?.settings.title == "Travel hours")
		undoManager.undo()
		#expect(objects[0].chart?.settings.type == .bar)
		undoManager.undo()
		#expect(try chartData().series[0].name == "Planes")
		undoManager.undo()
		#expect(objects[0].chart?.settings.title == "View1")
	}

	@Test func everyChartTypeDrawsAPicture() throws {
		selectTravel()
		step { session.createChart(in: nil) }
		let id = objects[0].id
		for type in ChartType.allCases {
			step { presentation.changeChart(id) { $0.type = type } }
			let picture = try #require(session.picture(ofChart: objects[0]), "\(type)")
			let image = try #require(PictureCache.decode(picture.data, type: picture.type), "\(type)")
			#expect(image.width == Int(objects[0].frame.width * 2), "\(type)")
		}
	}

	@Test func draggingAPieSliceOutExplodesIt() throws {
		selectTravel()
		step { session.createChart(in: nil) }
		let object = objects[0]
		step { presentation.changeChart(object.id) { $0.type = .pie } }
		let data = try chartData()
		let first = try #require(data.pieSlices.first)
		// A pie of radius 100 around the middle of the chart.
		let center = CGPoint(x: object.frame.width / 2, y: object.frame.height / 2)
		presentation.chartLayouts[object.id] = ChartLayout(pieCenter: center, pieRadius: 100)
		let angle = first.middleAngle
		let inside = PagePoint(x: object.frame.x + center.x + sin(angle) * 50, y: object.frame.y + center.y - cos(angle) * 50)
		let outside = PagePoint(x: inside.x + sin(angle) * 30, y: inside.y - cos(angle) * 30)
		step {
			presentation.beginDrag(at: inside, shift: false)
			presentation.dragChanged(to: outside, shift: false)
			presentation.endDrag(at: outside, shift: false, moved: true)
		}
		#expect(try chartData().positions[first.position].entry.exploded == true)
		#expect(objects[0].frame == object.frame)
		step {
			presentation.beginDrag(at: outside, shift: false)
			presentation.dragChanged(to: inside, shift: false)
			presentation.endDrag(at: inside, shift: false, moved: true)
		}
		#expect(try chartData().positions[first.position].entry.exploded == nil)
	}

	@Test func deletingTheViewOfAChartLeavesAPicture() {
		session.showView(sheet.views[1].id, of: sheet.id)
		session.select(.category(sheet.categories[0].id))
		step { session.createChart(in: nil) }
		#expect(objects.first?.chart != nil)
		session.showView(sheet.views[0].id, of: sheet.id)
		step { session.deleteView(sheet.views[1].id, of: sheet.id) }
		guard case .image(let data, let type) = document.model.presentations[0].objects[0].kind else {
			Issue.record("No picture")
			return
		}
		#expect(PictureCache.decode(data, type: type) != nil)
		#expect(session.message?.text.key == Strings.linkedObjectsBecamePictures.key)
		undoManager.undo()
		#expect(document.model.presentations[0].objects[0].chart != nil)
	}

	@Test func copiedChartsStayLinkedHereAndBecomePicturesElsewhere() {
		selectTravel()
		step { session.createChart(in: nil) }
		presentation.selectAll()
		session.copyObjects()
		step { session.pasteIntoPresentation() }
		#expect(objects.count == 2)
		#expect(objects[1].chart != nil)

		let other = MyrioramaDocument(model: Model.makeNew())
		let otherSession = WorksheetSession(document: other)
		otherSession.pasteboard = pasteboard
		otherSession.addPresentation()
		otherSession.pasteIntoPresentation()
		guard case .image = otherSession.presentation.presentation?.objects.first?.kind else {
			Issue.record("The chart did not become a picture")
			return
		}
	}

	@Test func aRegionOfMoreThan23SeriesMakesNoChart() {
		let travel = sheet.categories[0].id
		for number in 1...21 {
			step { document.perform(.worksheet(sheet.id, .insertItem(travel, Item(name: "Ship \(number)"), index: 3, cells: [:])), actionName: Strings.actionAddItem) }
		}
		selectTravel()
		#expect(!session.canCreateChart)
		session.requestChart()
		#expect(document.model.presentations.isEmpty)
		// Cells of 24 rows and 2 columns: the series run down the columns.
		let layout = session.layout
		session.select(.cells(active: layout.cellKey(row: 0, column: 0), corner: layout.cellKey(row: 23, column: 1)))
		#expect(session.canCreateChart)
	}
}
