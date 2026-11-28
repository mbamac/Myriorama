// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation
import Testing
@testable import MyrioramaCore

/// Prices of eight days: days in the rows, the series in the columns.
func hlcoSheet() -> Worksheet {
	let days = (1...8).map { "Day \($0)" }
	let columns = ["High", "Low", "Close", "Open", "Trading", "Average Price"]
	var sheet = makeSheet([("Day", days), ("Price", columns)])
	let values: [[Double]] = [
		[37, 38, 39, 44, 46, 52, 56, 58],
		[27, 24, 26, 36, 40, 45, 45, 50],
		[35, 36, 38, 40, 42, 48, 52, 56],
		[29, 35, 36, 38, 40, 47, 48, 52],
		[30000, 28000, 45000, 40000, 42000, 35000, 38000, 48000],
		[32, 31, 32.5, 40, 43, 48.5, 50.5, 54],
	]
	var changes: [CellKey: CellValue?] = [:]
	for (column, series) in values.enumerated() {
		for (day, value) in series.enumerated() {
			changes[sheet.cellKey([days[day], columns[column]])] = .number(value)
		}
	}
	sheet.apply(.setCells(changes))
	return sheet
}

/// A chart of `selection` in the first view, with series as a new chart
/// would have them.
private func makeChart(of selection: Selection, in sheet: Worksheet, type: ChartType = .bar) throws -> Chart {
	let view = sheet.views[0]
	let region = sheet.hotviewRegion(for: selection, layout: ViewLayout(worksheet: sheet, view: view))
	var chart = Chart(worksheet: sheet.id, view: view.id, region: region)
	let source = try #require(sheet.hotviewSource(chart.link, pageItems: [:]))
	chart.settings.series = sheet.chartSeriesAxis(for: selection, source: source)
	chart.settings.type = type
	return chart
}

private func data(_ chart: Chart, _ model: Model) throws -> ChartData {
	let sheet = model.worksheets[0]
	return try #require(sheet.chartData(chart, pageItems: [:], results: calculated(model).results(of: sheet.id)))
}

private func wholeView(_ sheet: Worksheet) -> Selection {
	let layout = ViewLayout(worksheet: sheet, view: sheet.views[0])
	return .cells(active: layout.cellKey(row: 0, column: 0), corner: layout.cellKey(row: layout.rows.count - 1, column: layout.columns.count - 1))
}

struct ChartSeriesTests {
	@Test func rowItemSelectionMakesOneSeriesPerRow() throws {
		var model = try europeModel()
		let sheet = model.worksheets[0]
		let total = Selection.items(ItemSelection(category: sheet.named("Country").id, item: sheet.item("Total")))
		let chart = try makeChart(of: total, in: sheet)
		#expect(chart.settings.series == .rows)
		let shown = try data(chart, model)
		#expect(shown.series.map(\.name) == ["Planes", "Trains", "Automobiles"])
		#expect(shown.positions.map(\.name) == ["This Year", "Next Year"])
		#expect(shown.series.map(\.values) == [[745, 894], [890, 1068], [535, 642]])

		// Series by column, then by row again: the same three series.
		var turned = chart
		turned.settings.series = .columns
		#expect(try data(turned, model).series.map(\.name) == ["This Year", "Next Year"])
		#expect(try data(turned, model).series.map(\.values) == [[745, 890, 535], [894, 1068, 642]])
		turned.settings.series = .rows
		#expect(try data(turned, model) == shown)

		// The chart follows the data.
		let france = sheet.key(sheet.item("Planes"), sheet.item("This Year"), sheet.item("France"))
		model.worksheets[0].apply(.setCells([france: .number(500)]))
		#expect(try data(chart, model).series[0].values == [925, 1110])
	}

	@Test func assigningSeriesByRowGivesTheSameChartFromCells() throws {
		let model = try europeModel()
		let sheet = model.worksheets[0]
		let layout = ViewLayout(worksheet: sheet, view: sheet.views[0])
		let totals = layout.rows.indices.filter { layout.rows[$0].contains(sheet.item("Total")) }
		let cells = Selection.cells(active: layout.cellKey(row: totals[0], column: 0), corner: layout.cellKey(row: totals[0], column: 1))
		var chart = try makeChart(of: cells, in: sheet)
		// One row, two columns: series in the rows.
		#expect(chart.settings.series == .rows)
		chart.settings.series = .columns
		#expect(try data(chart, model).series.map(\.name) == ["This Year", "Next Year"])
		chart.settings.series = .rows
		let shown = try data(chart, model)
		#expect(shown.series.map(\.values) == [[745, 894]])
		#expect(shown.positions.map(\.name) == ["This Year", "Next Year"])
	}

	@Test func columnItemsGiveSeriesInColumns() throws {
		let model = try europeModel()
		let sheet = model.worksheets[0]
		let years = Selection.items(ItemSelection(category: sheet.named("Hours").id, item: sheet.item("This Year")))
		let chart = try makeChart(of: years, in: sheet)
		#expect(chart.settings.series == .columns)
		#expect(try data(chart, model).series.map(\.name) == ["This Year"])
	}

	@Test func cellSelectionAssignsSeriesByShape() throws {
		let sheet = hlcoSheet()
		let layout = ViewLayout(worksheet: sheet, view: sheet.views[0])
		func axis(rows: Int, columns: Int) throws -> ChartSeriesAxis {
			let cells = Selection.cells(active: layout.cellKey(row: 0, column: 0), corner: layout.cellKey(row: rows - 1, column: columns - 1))
			return try makeChart(of: cells, in: sheet).settings.series
		}
		#expect(try axis(rows: 3, columns: 2) == .columns)
		#expect(try axis(rows: 2, columns: 3) == .rows)
		#expect(try axis(rows: 2, columns: 2) == .rows)
	}

	@Test func namesJoinSeveralCategoriesWithAColon() throws {
		let model = try europeModel()
		let sheet = model.worksheets[0]
		let chart = try makeChart(of: wholeView(sheet), in: sheet)
		// More rows than columns: the rows lie along the X axis.
		#expect(chart.settings.series == .columns)
		let shown = try data(chart, model)
		#expect(shown.positions.first?.name == "Planes:Canada")
		#expect(shown.positions.contains { $0.name == "Automobiles:Total" })
	}

	@Test func labelsReplaceNamesAndStayWithTheirItems() throws {
		let model = try europeModel()
		let sheet = model.worksheets[0]
		let total = Selection.items(ItemSelection(category: sheet.named("Country").id, item: sheet.item("Total")))
		var chart = try makeChart(of: total, in: sheet)
		let planes = try data(chart, model).series[0].items
		chart.settings.change(planes) { $0.label = "Air" }
		#expect(try data(chart, model).series.map(\.name) == ["Air", "Trains", "Automobiles"])
		chart.settings.change(planes) { $0.label = "" }
		#expect(chart.settings.entries.isEmpty)
	}

	@Test func hiddenItemsAreNotCharted() throws {
		var model = try europeModel()
		let sheet = model.worksheets[0]
		let total = Selection.items(ItemSelection(category: sheet.named("Country").id, item: sheet.item("Total")))
		let chart = try makeChart(of: total, in: sheet)
		model.worksheets[0].views[0].hidden.append(HiddenItem(category: sheet.named("Travel").id, item: sheet.item("Trains")))
		#expect(try data(chart, model).series.map(\.name) == ["Planes", "Automobiles"])
	}

	@Test func aChartDrawsAtMost23Series() throws {
		let names = (1...30).map { "S\($0)" }
		let sheet = makeSheet([("Series", names), ("Value", ["A", "B"])])
		let model = Model(worksheets: [sheet])
		let layout = ViewLayout(worksheet: sheet, view: sheet.views[0])
		let cells = Selection.cells(active: layout.cellKey(row: 0, column: 0), corner: layout.cellKey(row: 23, column: 1))
		var chart = try makeChart(of: cells, in: sheet)
		chart.settings.series = .rows
		let shown = try data(chart, model)
		#expect(shown.regionSeries == 24)
		#expect(shown.series.count == 23)
		let source = try #require(sheet.hotviewSource(chart.link, pageItems: [:]))
		#expect(sheet.chartSeriesCount(source, axis: .rows) == 24)
		#expect(sheet.chartSeriesCount(source, axis: .columns) == 2)
	}

	@Test func emptyAndTextCellsGiveNoPoint() throws {
		var sheet = makeSheet([("Series", ["A"]), ("Value", ["X", "Y", "Z"])])
		sheet.apply(.setCells([sheet.cellKey(["A", "X"]): .number(1), sheet.cellKey(["A", "Y"]): .text("n/a")]))
		let model = Model(worksheets: [sheet])
		let chart = try makeChart(of: wholeView(sheet), in: sheet)
		#expect(try data(chart, model).series[0].values == [1, nil, nil])
	}
}

struct ChartTypeTests {
	@Test func hlcoSeriesTakeTheirRolesFromTheirOrder() throws {
		let sheet = hlcoSheet()
		let model = Model(worksheets: [sheet])
		let chart = try makeChart(of: wholeView(sheet), in: sheet, type: .hlco)
		#expect(chart.settings.series == .columns)
		let shown = try data(chart, model)
		#expect(shown.positions.map(\.name) == (1...8).map { "Day \($0)" })
		#expect(shown.series.map(\.name) == ["High", "Low", "Close", "Open", "Trading", "Average Price"])
		#expect(shown.series[HLCORole.high.index].values == [37, 38, 39, 44, 46, 52, 56, 58])
		#expect(shown.series[HLCORole.low.index].values == [27, 24, 26, 36, 40, 45, 45, 50])
		#expect(shown.series[HLCORole.close.index].values == [35, 36, 38, 40, 42, 48, 52, 56])
		#expect(shown.series[HLCORole.open.index].values == [29, 35, 36, 38, 40, 47, 48, 52])
		#expect(shown.series[HLCORole.volume.index].values == [30000, 28000, 45000, 40000, 42000, 35000, 38000, 48000])
		#expect(shown.series[5].values == [32, 31, 32.5, 40, 43, 48.5, 50.5, 54])
		#expect(shown.series.map(shown.usesSecondAxis) == [false, false, false, false, true, false])
		#expect(shown.hlcoLines.map(\.name) == ["Average Price"])
		#expect(shown.hasSecondAxis)
		#expect(shown.secondScale.upper >= 48000)
		#expect(shown.valueScale.upper >= 58 && shown.valueScale.upper < 100)
	}

	@Test func mixedChartsStartWithBarsThenLines() throws {
		let sheet = hlcoSheet()
		let model = Model(worksheets: [sheet])
		var chart = try makeChart(of: wholeView(sheet), in: sheet, type: .mixed)
		var shown = try data(chart, model)
		#expect(shown.series.map(shown.mixedType) == [.bar, .bar, .line, .line, .line, .line])
		chart.settings.change(shown.series[5].items) { $0.mixedType = .area }
		shown = try data(chart, model)
		#expect(shown.mixedType(of: shown.series[5]) == .area)

		let two = makeSheet([("Day", ["1", "2", "3"]), ("Price", ["A", "B"])])
		let small = try data(try makeChart(of: wholeView(two), in: two, type: .mixed), Model(worksheets: [two]))
		#expect(small.series.map(small.mixedType) == [.bar, .line])
	}

	@Test func secondAxisOnlyWhenASeriesUsesIt() throws {
		let sheet = hlcoSheet()
		let model = Model(worksheets: [sheet])
		var chart = try makeChart(of: wholeView(sheet), in: sheet, type: .line)
		#expect(try !data(chart, model).hasSecondAxis)
		let trading = try data(chart, model).series[4].items
		chart.settings.change(trading) { $0.secondAxis = true }
		#expect(try data(chart, model).hasSecondAxis)
		chart.settings.type = .horizontalBar
		#expect(try !data(chart, model).hasSecondAxis)
	}

	@Test func pieShowsTheFirstVisibleSeries() throws {
		let model = try europeModel()
		let sheet = model.worksheets[0]
		let total = Selection.items(ItemSelection(category: sheet.named("Country").id, item: sheet.item("Total")))
		var chart = try makeChart(of: total, in: sheet, type: .pie)
		chart.settings.series = .columns
		var shown = try data(chart, model)
		#expect(shown.pieSeries?.name == "This Year")
		#expect(shown.pieSlices.map(\.value) == [745, 890, 535])
		#expect(abs(shown.pieSlices.last!.endAngle - 2 * .pi) < 1e-9)
		chart.settings.change(shown.series[0].items) { $0.hidden = true }
		shown = try data(chart, model)
		#expect(shown.pieSeries?.name == "Next Year")
	}

	@Test func aPieSliceIsFoundByItsAngle() {
		let slices = [PieSlice(position: 0, value: 1, share: 0.25, startAngle: 0, endAngle: .pi / 2), PieSlice(position: 1, value: 3, share: 0.75, startAngle: .pi / 2, endAngle: 2 * .pi)]
		let center = PagePoint(x: 100, y: 100)
		// Right of the centre lies a quarter clockwise from the top.
		#expect(PieSlice.slice(at: PagePoint(x: 130, y: 90), center: center, radius: 50, in: slices)?.position == 0)
		#expect(PieSlice.slice(at: PagePoint(x: 80, y: 120), center: center, radius: 50, in: slices)?.position == 1)
		#expect(PieSlice.slice(at: PagePoint(x: 200, y: 100), center: center, radius: 50, in: slices) == nil)
		#expect(slices[0].dragsOutward(from: PagePoint(x: 120, y: 90), to: PagePoint(x: 140, y: 70)))
		#expect(!slices[0].dragsOutward(from: PagePoint(x: 140, y: 70), to: PagePoint(x: 120, y: 90)))
	}

	@Test func scatterTakesTheFirstSeriesAsX() throws {
		let sheet = hlcoSheet()
		let model = Model(worksheets: [sheet])
		let shown = try data(try makeChart(of: wholeView(sheet), in: sheet, type: .scatter), model)
		#expect(shown.scatterXScale.lower <= 37 && shown.scatterXScale.upper >= 58)
		#expect(!shown.axisValues(second: false).contains(37))
	}

	@Test func stackedPercentSharesOfAPosition() throws {
		let model = try europeModel()
		let sheet = model.worksheets[0]
		let total = Selection.items(ItemSelection(category: sheet.named("Country").id, item: sheet.item("Total")))
		var chart = try makeChart(of: total, in: sheet, type: .stackedBar)
		var shown = try data(chart, model)
		#expect(shown.valueScale.upper >= 745 + 890 + 535)
		chart.settings.percent = true
		shown = try data(chart, model)
		let shares = shown.series.compactMap { shown.stackedValue($0, at: 0) }
		#expect(abs(shares.reduce(0, +) - 100) < 1e-9)
		#expect(shown.valueScale == ChartScale(lower: 0, upper: 100, step: 20))
	}

	@Test func ownAxisRangeOnlyWhenItMakesSense() throws {
		let sheet = hlcoSheet()
		let model = Model(worksheets: [sheet])
		var chart = try makeChart(of: wholeView(sheet), in: sheet, type: .line)
		chart.settings.yAxis = ChartAxis(automatic: false, minimum: 20, maximum: 60, step: 10)
		#expect(try data(chart, model).valueScale == ChartScale(lower: 20, upper: 60, step: 10))
		chart.settings.yAxis.step = 0
		#expect(try data(chart, model).valueScale != ChartScale(lower: 20, upper: 60, step: 0))
	}
}

struct ChartScaleTests {
	@Test func automaticScalesAreRound() {
		#expect(ChartScale.automatic([745, 894, 890, 1068, 535, 642]) == ChartScale(lower: 0, upper: 1250, step: 250))
		#expect(ChartScale.automatic([-3, 7]) == ChartScale(lower: -4, upper: 8, step: 2))
		#expect(ChartScale.automatic([]) == ChartScale(lower: 0, upper: 1, step: 0.2))
		#expect(ChartScale.automatic([0, 12]).ticks == [0, 2.5, 5, 7.5, 10, 12.5])
		#expect(ChartScale.automatic([37, 58], includingZero: false) == ChartScale(lower: 35, upper: 60, step: 5))
	}

	@Test func secondAxisValuesMapOntoTheFirst() {
		let first = ChartScale(lower: 0, upper: 60, step: 10)
		let second = ChartScale(lower: 0, upper: 60000, step: 10000)
		#expect(second.map(30000, onto: first) == 30)
	}

	@Test func paletteGives23DistinctColours() {
		let colours = (0..<Chart.maximumSeries).map(ChartPalette.color)
		#expect(Set(colours).count == 23)
	}
}

struct ChartFileTests {
	@Test func chartReadsBackEqual() throws {
		var model = try europeModel()
		let sheet = model.worksheets[0]
		var settings = ChartSettings(type: .mixed, percent: false, series: .columns, title: "Hours", xTitle: "Travel", yTitle: "Hours", legend: ChartLegend(visible: false, position: .bottomLeft), yAxis: ChartAxis(automatic: false, minimum: 0, maximum: 2000, step: 250, format: .number(NumberOptions(places: 0, thousands: true))), pieLabels: .value)
		settings.change([sheet.item("This Year")]) {
			$0.label = "Now"
			$0.color = StyleColor(red: 1, green: 2, blue: 3)
			$0.mixedType = .area
			$0.secondAxis = true
			$0.exploded = true
		}
		let chart = Chart(worksheet: sheet.id, view: sheet.views[0].id, region: .items(category: sheet.named("Country").id, items: [sheet.item("Total")], refinements: []), settings: settings)
		let object = PresentationObject(kind: .chart(chart), frame: PageRect(x: 24, y: 24, width: 360, height: 252), style: .plain())
		model.presentations = [Presentation(name: "Presentation1", objects: [object, .group([object.withNewIdentifiers(), PresentationObject(kind: .oval, frame: PageRect(x: 0, y: 0, width: 5, height: 5), style: .shape())])])]
		let read = try FileFormat.decode(try FileFormat.encode(model))
		#expect(read == model)
		#expect(read.presentations[0].charts.count == 2)
	}

	@Test func deletingTheSourceTurnsChartsIntoPictures() throws {
		var model = try europeModel()
		let sheet = model.worksheets[0]
		let chart = Chart(worksheet: sheet.id, view: sheet.views[0].id, region: .wholeView)
		model.presentations = [Presentation(name: "P", objects: [PresentationObject(kind: .chart(chart), frame: PageRect(x: 0, y: 0, width: 10, height: 10), style: .plain())])]
		let edits = model.replacingLinkedObjects(of: sheet.id, view: nil) { object in
			object.chart == nil ? nil : (Data([7]), "public.png")
		}
		for edit in edits {
			model.apply(edit)
		}
		#expect(model.presentations[0].charts.isEmpty)
		#expect(model.presentations[0].objects[0].kind == .image(data: Data([7]), type: "public.png"))
	}
}
