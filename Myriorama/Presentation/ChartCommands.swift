// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation
import MyrioramaCore
import SwiftUI
import UniformTypeIdentifiers

extension WorksheetSession {
	/// How many series a chart of the selection would have, from the grid
	/// shown: rows or columns of selected cells, lines holding the selected
	/// items, or the whole view. It counts refined items fully, so it may
	/// say more than the chart would have, never fewer.
	private var estimatedChartSeries: (rows: Int, columns: Int, axis: ChartSeriesAxis) {
		let layout = layout
		let view = view
		switch resolvedSelection {
		case .cells(let active, let corner):
			guard let a = layout.gridPosition(of: active), let b = layout.gridPosition(of: corner) else {
				return (0, 0, .rows)
			}
			let rows = abs(a.row - b.row) + 1
			let columns = abs(a.column - b.column) + 1
			return (rows, columns, rows > columns ? .columns : .rows)
		case .items(let items):
			let selected = Set(items.items)
			if view.rows.contains(items.category) {
				return (layout.rows.count { !selected.isDisjoint(with: $0) }, layout.columns.count, .rows)
			}
			if view.columns.contains(items.category) {
				return (layout.rows.count, layout.columns.count { !selected.isDisjoint(with: $0) }, .columns)
			}
			return (layout.rows.count, layout.columns.count, layout.rows.count > layout.columns.count ? .columns : .rows)
		case .category:
			return (layout.rows.count, layout.columns.count, layout.rows.count > layout.columns.count ? .columns : .rows)
		}
	}

	/// The chart `Create > Chart` makes of the selection; `nil` when it
	/// would have no series or more than a chart draws.
	func proposedChart() -> Chart? {
		guard canCreateHotview else {
			return nil
		}
		let region = worksheet.hotviewRegion(for: resolvedSelection, layout: layout)
		var chart = Chart(worksheet: worksheetID, view: viewID, region: region)
		guard let source = worksheet.hotviewSource(chart.link, pageItems: document.pageItems(of: viewID, in: worksheetID)) else {
			return nil
		}
		chart.settings.series = worksheet.chartSeriesAxis(for: resolvedSelection, source: source)
		chart.settings.title = view.name
		let count = worksheet.chartSeriesCount(source, axis: chart.settings.series)
		guard (1...Chart.maximumSeries).contains(count), !source.columns.isEmpty, !source.rows.isEmpty else {
			return nil
		}
		return chart
	}

	/// The menus ask often; the grid gives the answer without building the
	/// chart's own layout unless the estimate is over the limit.
	var canCreateChart: Bool {
		guard canCreateHotview else {
			return false
		}
		let estimate = estimatedChartSeries
		let count = estimate.axis == .rows ? estimate.rows : estimate.columns
		guard count >= 1, estimate.rows > 0, estimate.columns > 0 else {
			return false
		}
		return count <= Chart.maximumSeries || proposedChart() != nil
	}

	/// `Create > Chart`: into a new presentation, or chosen in a sheet when
	/// the model has some.
	func requestChart() {
		guard canCreateChart else {
			return
		}
		if document.model.presentations.isEmpty {
			createChart(in: nil)
		} else {
			chartRequested = true
		}
	}

	/// Makes a chart of the selection in `target`, or in a new presentation
	/// when `nil`, and shows it there selected.
	func createChart(in target: PresentationID?) {
		guard let chart = proposedChart() else {
			return
		}
		var edits: [ModelEdit] = []
		var model = document.model
		let targetID: PresentationID
		if let target, model.presentation(target) != nil {
			targetID = target
		} else {
			let added = model.addPresentation(paper: paper)
			model.apply(added.edit)
			edits.append(added.edit)
			targetID = added.presentation
		}
		let shown = model.presentation(targetID)!
		let size = shown.fitted(width: Chart.defaultSize.width, height: Chart.defaultSize.height)
		let object = PresentationObject(kind: .chart(chart), frame: shown.placement(width: size.width, height: size.height), style: .plain(font: AppSettings.defaultFont()))
		edits.append(.setObjects(targetID, shown.adding([object])))
		performModel(.sequence(edits), Strings.actionCreateChart)
		showPresentation(targetID)
		presentation.select([object.id])
	}

	/// What a chart draws now; `nil` when its view is gone.
	func chartData(of chart: Chart) -> ChartData? {
		guard let sheet = document.model.worksheet(chart.worksheet) else {
			return nil
		}
		return sheet.chartData(chart, pageItems: document.pageItems(of: chart.view, in: sheet.id), results: calculation.results(of: sheet.id))
	}

	/// PNG of a chart as it looks now, at twice its size.
	func picture(ofChart object: PresentationObject) -> (data: Data, type: String)? {
		guard let chart = object.chart, let data = chartData(of: chart) else {
			return nil
		}
		let content = ChartPicture(data: data, style: object.style, locale: locale)
			.frame(width: object.frame.width, height: object.frame.height)
		let renderer = ImageRenderer(content: content)
		renderer.scale = 2
		guard let image = renderer.cgImage, let png = PictureCache.png(image) else {
			return nil
		}
		return (png, UTType.png.identifier)
	}

	/// PNG of a hotview or a chart.
	func picture(ofLinked object: PresentationObject) -> (data: Data, type: String)? {
		if let hotview = object.hotview {
			return picture(of: hotview)
		}
		return picture(ofChart: object)
	}

	/// Edits turning hotviews and charts of a view (any view of the
	/// worksheet when `nil`) into pictures of their last state.
	func linkedPictureEdits(of worksheet: WorksheetID, view: ViewID?) -> [ModelEdit] {
		document.model.replacingLinkedObjects(of: worksheet, view: view) { picture(ofLinked: $0) }
	}
}
