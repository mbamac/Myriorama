// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation
import MyrioramaCore

/// Interface texts of charts. The words are in `Localizable.xcstrings`.
nonisolated extension Strings {
	static let createChart = LocalizedStringResource("command.createChart")
	static let actionCreateChart = LocalizedStringResource("action.createChart")
	static let actionChangeChart = LocalizedStringResource("action.changeChart")
	static let addChartTitle = LocalizedStringResource("chart.addTitle")
	static let linkedObjectsBecamePictures = LocalizedStringResource("status.linkedObjectsBecamePictures")
	static let chartObject = LocalizedStringResource("object.chart")
	static let scatterNeedsTwoSeries = LocalizedStringResource("chart.scatterNeedsTwoSeries")
	static let chartTitleEditor = LocalizedStringResource("chart.titleEditor")
	static let chartLabelEditor = LocalizedStringResource("chart.labelEditor")

	static func chartOf(_ worksheet: String, _ view: String) -> LocalizedStringResource {
		LocalizedStringResource("object.chartOf \(worksheet) \(view)")
	}

	/// One series read out: its name, then its values.
	static func chartSeriesValues(_ name: String, values: String) -> LocalizedStringResource {
		LocalizedStringResource("chart.seriesValues \(name) \(values)")
	}

	/// What a chart shows: its type and title, the positions along the X
	/// axis, the series, then its place.
	static func chartDescription(_ head: String, positions: String, series: String, place: String) -> LocalizedStringResource {
		LocalizedStringResource("chart.description \(head) \(positions) \(series) \(place)")
	}

	static func chartTypeAndTitle(_ type: String, _ title: String) -> LocalizedStringResource {
		LocalizedStringResource("chart.typeAndTitle \(type) \(title)")
	}

	/// A slice of a pie read out: its name, value and share.
	static func chartSliceValue(_ name: String, value: String, share: String) -> LocalizedStringResource {
		LocalizedStringResource("chart.sliceValue \(name) \(value) \(share)")
	}

	static let editChartTitle = LocalizedStringResource("chart.editTitle")

	static func moreValues(_ count: Int) -> LocalizedStringResource {
		LocalizedStringResource("chart.moreValues \(count)")
	}

	// Inspector
	static let inspectorChart = LocalizedStringResource("inspector.chart")
	static let noChartSelected = LocalizedStringResource("chart.noneSelected")
	static let chartType = LocalizedStringResource("chart.type")
	static let chartPercent = LocalizedStringResource("chart.percent")
	static let assignSeries = LocalizedStringResource("chart.assignSeries")
	static let byRow = LocalizedStringResource("chart.byRow")
	static let byColumn = LocalizedStringResource("chart.byColumn")
	static let chartTitle = LocalizedStringResource("chart.title")
	static let xAxisTitle = LocalizedStringResource("chart.xAxisTitle")
	static let yAxisTitle = LocalizedStringResource("chart.yAxisTitle")
	static let titlesSection = LocalizedStringResource("chart.titles")
	static let legendSection = LocalizedStringResource("chart.legend")
	static let showLegend = LocalizedStringResource("chart.showLegend")
	static let legendPosition = LocalizedStringResource("chart.legendPosition")
	static let pieLabels = LocalizedStringResource("chart.pieLabels")
	static let pieLabelsPercent = LocalizedStringResource("chart.pieLabelsPercent")
	static let pieLabelsValue = LocalizedStringResource("chart.pieLabelsValue")
	static let yAxisSection = LocalizedStringResource("chart.yAxis")
	static let axisAutomatic = LocalizedStringResource("chart.axisAutomatic")
	static let axisMinimum = LocalizedStringResource("chart.axisMinimum")
	static let axisMaximum = LocalizedStringResource("chart.axisMaximum")
	static let axisStep = LocalizedStringResource("chart.axisStep")
	static let axisFormat = LocalizedStringResource("chart.axisFormat")
	static let seriesSection = LocalizedStringResource("chart.series")
	static let slicesSection = LocalizedStringResource("chart.slices")
	static let seriesLabel = LocalizedStringResource("chart.seriesLabel")
	static let seriesColor = LocalizedStringResource("chart.seriesColor")
	static let seriesVisible = LocalizedStringResource("chart.seriesVisible")
	static let mixedType = LocalizedStringResource("chart.mixedType")
	static let secondAxis = LocalizedStringResource("chart.secondAxis")
	static let exploded = LocalizedStringResource("chart.exploded")
	static let paletteColor = LocalizedStringResource("chart.paletteColor")

	static func chartTypeName(_ type: ChartType) -> LocalizedStringResource {
		switch type {
		case .bar: LocalizedStringResource("chart.typeBar")
		case .stackedBar: LocalizedStringResource("chart.typeStackedBar")
		case .horizontalBar: LocalizedStringResource("chart.typeHorizontalBar")
		case .horizontalStackedBar: LocalizedStringResource("chart.typeHorizontalStackedBar")
		case .line: LocalizedStringResource("chart.typeLine")
		case .area: LocalizedStringResource("chart.typeArea")
		case .mixed: LocalizedStringResource("chart.typeMixed")
		case .pie: LocalizedStringResource("chart.typePie")
		case .scatter: LocalizedStringResource("chart.typeScatter")
		case .hlco: LocalizedStringResource("chart.typeHLCO")
		}
	}

	static func mixedTypeName(_ type: MixedSeriesType) -> LocalizedStringResource {
		switch type {
		case .bar: LocalizedStringResource("chart.typeBar")
		case .line: LocalizedStringResource("chart.typeLine")
		case .area: LocalizedStringResource("chart.typeArea")
		}
	}

	static func legendPositionName(_ position: LegendPosition) -> LocalizedStringResource {
		switch position {
		case .topLeft: LocalizedStringResource("chart.legendTopLeft")
		case .top: LocalizedStringResource("chart.legendTop")
		case .topRight: LocalizedStringResource("chart.legendTopRight")
		case .left: LocalizedStringResource("chart.legendLeft")
		case .center: LocalizedStringResource("chart.legendCenter")
		case .right: LocalizedStringResource("chart.legendRight")
		case .bottomLeft: LocalizedStringResource("chart.legendBottomLeft")
		case .bottom: LocalizedStringResource("chart.legendBottom")
		case .bottomRight: LocalizedStringResource("chart.legendBottomRight")
		}
	}

	static let axisFormatGeneral = LocalizedStringResource("format.general")
	static let axisFormatNumber = LocalizedStringResource("chart.formatNumber")
	static let axisFormatThousands = LocalizedStringResource("chart.formatThousands")
	static let axisFormatCurrency = LocalizedStringResource("chart.formatCurrency")
	static let axisFormatPercent = LocalizedStringResource("chart.formatPercent")
	static let axisFormatScientific = LocalizedStringResource("chart.formatScientific")
}
