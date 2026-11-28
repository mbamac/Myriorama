// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import MyrioramaCore
import MyrioramaDrawing
import SwiftUI

/// Settings of the one selected chart; each change is one Undo step.
struct ChartSettingsPage: View {
	let session: WorksheetSession
	@AppStorage(SettingsKey.customColors) private var customColors = CustomColors.defaultValue
	/// The series or slice the lower section shows, by its items.
	@State private var chosenEntry: [ItemID]?

	private var presentation: PresentationSession {
		session.presentation
	}

	var body: some View {
		if let object = presentation.selectedChart, let chart = object.chart {
			content(object, chart, data: session.chartData(of: chart))
		} else {
			Section {
				Text(Strings.noChartSelected)
					.foregroundStyle(.secondary)
			}
		}
	}

	@ViewBuilder
	private func content(_ object: PresentationObject, _ chart: Chart, data: ChartData?) -> some View {
		let settings = chart.settings
		let change = { (edit: (inout ChartSettings) -> Void) in
			presentation.changeChart(object.id, edit)
		}
		Section {
			TypeGallery(selection: settings.type) { type in
				change { $0.type = type }
			}
			Toggle(isOn: Binding { settings.percent } set: { on in change { $0.percent = on } }) {
				Text(Strings.chartPercent)
			}
			.disabled(!settings.type.isStacked)
			.accessibilityIdentifier("chart.percent")
			Picker(selection: Binding { settings.series } set: { axis in
				if allows(axis, chart) {
					change { $0.series = axis }
				}
			}) {
				Text(Strings.byRow)
					.tag(ChartSeriesAxis.rows)
					.disabled(!allows(.rows, chart))
				Text(Strings.byColumn)
					.tag(ChartSeriesAxis.columns)
					.disabled(!allows(.columns, chart))
			} label: {
				Text(Strings.assignSeries)
			}
			.pickerStyle(.segmented)
			.accessibilityIdentifier("chart.assignSeries")
		} header: {
			Text(Strings.chartType)
		}
		Section {
			DraftField(title: Strings.chartTitle, identifier: "chart.title", value: settings.title) { text in
				change { $0.title = text }
			}
			DraftField(title: Strings.xAxisTitle, identifier: "chart.xTitle", value: settings.xTitle) { text in
				change { $0.xTitle = text }
			}
			DraftField(title: Strings.yAxisTitle, identifier: "chart.yTitle", value: settings.yTitle) { text in
				change { $0.yTitle = text }
			}
		} header: {
			Text(Strings.titlesSection)
		}
		Section {
			Toggle(isOn: Binding { settings.legend.visible } set: { on in change { $0.legend.visible = on } }) {
				Text(Strings.showLegend)
			}
			.accessibilityIdentifier("chart.showLegend")
			LabeledContent {
				LegendPositionGrid(selection: settings.legend.position) { position in
					change { $0.legend.position = position }
				}
			} label: {
				Text(Strings.legendPosition)
			}
			.disabled(!settings.legend.visible)
			if settings.type == .pie {
				Picker(selection: Binding { settings.pieLabels } set: { labels in change { $0.pieLabels = labels } }) {
					Text(Strings.pieLabelsPercent)
						.tag(PieLabels.percent)
					Text(Strings.pieLabelsValue)
						.tag(PieLabels.value)
				} label: {
					Text(Strings.pieLabels)
				}
				.accessibilityIdentifier("chart.pieLabels")
			}
		} header: {
			Text(Strings.legendSection)
		}
		Section {
			Toggle(isOn: Binding { settings.yAxis.automatic } set: { on in change { $0.yAxis.automatic = on } }) {
				Text(Strings.axisAutomatic)
			}
			.accessibilityIdentifier("chart.axisAutomatic")
			.disabled(settings.type == .pie)
			Group {
				axisField(Strings.axisMinimum, "chart.axisMinimum", settings.yAxis.minimum) { value in change { $0.yAxis.minimum = value } }
				axisField(Strings.axisMaximum, "chart.axisMaximum", settings.yAxis.maximum) { value in change { $0.yAxis.maximum = value } }
				axisField(Strings.axisStep, "chart.axisStep", settings.yAxis.step) { value in change { $0.yAxis.step = value } }
			}
			.disabled(settings.yAxis.automatic || settings.type == .pie)
			Picker(selection: Binding { AxisFormat(settings.yAxis.format) } set: { format in change { $0.yAxis.format = format.numberFormat } }) {
				ForEach(AxisFormat.allCases, id: \.self) { format in
					Text(format.title)
						.tag(format)
				}
			} label: {
				Text(Strings.axisFormat)
			}
			.accessibilityIdentifier("chart.axisFormat")
		} header: {
			Text(Strings.yAxisSection)
		}
		if let data {
			entrySection(object, chart, data: data, change: change)
		}
	}

	/// Whether series running along `axis` stay within the limit.
	private func allows(_ axis: ChartSeriesAxis, _ chart: Chart) -> Bool {
		guard let sheet = session.document.model.worksheet(chart.worksheet), let source = sheet.hotviewSource(chart.link, pageItems: session.document.pageItems(of: chart.view, in: sheet.id)) else {
			return false
		}
		return (1...Chart.maximumSeries).contains(sheet.chartSeriesCount(source, axis: axis))
	}

	private struct EntryChoice: Hashable {
		let items: [ItemID]
		let name: String
		let color: StyleColor
	}

	@ViewBuilder
	private func entrySection(_ object: PresentationObject, _ chart: Chart, data: ChartData, change: @escaping ((inout ChartSettings) -> Void) -> Void) -> some View {
		let pie = chart.settings.type == .pie
		let choices = pie
			? data.positions.map { EntryChoice(items: $0.items, name: $0.name, color: $0.color) }
			: data.series.map { EntryChoice(items: $0.items, name: $0.name, color: $0.color) }
		let chosen = choices.first { $0.items == chosenEntry } ?? choices.first
		if let chosen {
			let entry = chart.settings.entry(for: chosen.items)
			let seriesChoice = data.series.first { $0.items == chosen.items }
			Section {
				Picker(selection: Binding { chosen.items } set: { chosenEntry = $0 }) {
					ForEach(choices, id: \.items) { choice in
						Text(verbatim: choice.name)
							.tag(choice.items)
					}
				} label: {
					Text(pie ? Strings.slicesSection : Strings.seriesSection)
				}
				.accessibilityIdentifier("chart.entry")
				DraftField(title: Strings.seriesLabel, identifier: "chart.entryLabel", value: entry.label ?? "") { text in
					change { $0.change(chosen.items) { $0.label = text.isEmpty ? nil : text } }
				}
				.id(chosen.items)
				ColorField(title: Strings.seriesColor, identifier: "chart.entryColor", palette: customColors.colors, automatic: Strings.paletteColor,
					value: { entry.color },
					set: { color in change { $0.change(chosen.items) { $0.color = color } } })
				Toggle(isOn: Binding { entry.hidden != true } set: { visible in change { $0.change(chosen.items) { $0.hidden = visible ? nil : true } } }) {
					Text(Strings.seriesVisible)
				}
				.accessibilityIdentifier("chart.entryVisible")
				if chart.settings.type == .mixed, let seriesChoice {
					Picker(selection: Binding { data.mixedType(of: seriesChoice) } set: { type in change { $0.change(chosen.items) { $0.mixedType = type } } }) {
						ForEach(MixedSeriesType.allCases, id: \.self) { type in
							Text(Strings.mixedTypeName(type))
								.tag(type)
						}
					} label: {
						Text(Strings.mixedType)
					}
					.accessibilityIdentifier("chart.mixedType")
				}
				if chart.settings.type.allowsSecondAxis, chart.settings.type != .hlco, seriesChoice != nil {
					Toggle(isOn: Binding { entry.secondAxis == true } set: { on in change { $0.change(chosen.items) { $0.secondAxis = on ? true : nil } } }) {
						Text(Strings.secondAxis)
					}
					.accessibilityIdentifier("chart.secondAxis")
				}
				if pie {
					Toggle(isOn: Binding { entry.exploded == true } set: { on in change { $0.change(chosen.items) { $0.exploded = on ? true : nil } } }) {
						Text(Strings.exploded)
					}
					.accessibilityIdentifier("chart.exploded")
				}
			} header: {
				Text(pie ? Strings.slicesSection : Strings.seriesSection)
			}
		}
	}

	private func axisField(_ title: LocalizedStringResource, _ identifier: String, _ value: Double, _ set: @escaping (Double) -> Void) -> some View {
		TextField(value: Binding { value } set: { set($0) }, format: .number) {
			Text(title)
		}
		.multilineTextAlignment(.trailing)
		.accessibilityIdentifier(identifier)
	}
}

/// The formats offered for the labels of the value axis.
enum AxisFormat: CaseIterable, Hashable {
	case general
	case number
	case thousands
	case currency
	case percent
	case scientific

	init(_ format: NumberFormat?) {
		guard case .number(let options) = format else {
			self = .general
			return
		}
		if options.scientific {
			self = .scientific
		} else if options.percent {
			self = .percent
		} else if options.currency {
			self = .currency
		} else if options.thousands {
			self = .thousands
		} else {
			self = .number
		}
	}

	var numberFormat: NumberFormat? {
		switch self {
		case .general: nil
		case .number: .number(NumberOptions(places: 2))
		case .thousands: .number(NumberOptions(places: 0, thousands: true))
		case .currency: .number(NumberOptions(places: 2, currency: true, thousands: true))
		case .percent: .number(NumberOptions(places: 0, percent: true))
		case .scientific: .number(NumberOptions(places: 2, scientific: true))
		}
	}

	var title: LocalizedStringResource {
		switch self {
		case .general: Strings.axisFormatGeneral
		case .number: Strings.axisFormatNumber
		case .thousands: Strings.axisFormatThousands
		case .currency: Strings.axisFormatCurrency
		case .percent: Strings.axisFormatPercent
		case .scientific: Strings.axisFormatScientific
		}
	}
}

/// A text field whose text applies when it is committed or loses the
/// keyboard, not with every key.
private struct DraftField: View {
	let title: LocalizedStringResource
	let identifier: String
	let value: String
	let commit: (String) -> Void
	@State private var draft = ""
	@FocusState private var focused: Bool

	var body: some View {
		TextField(text: $draft) {
			Text(title)
		}
		.autocorrectionDisabled()
		.focused($focused)
		.accessibilityIdentifier(identifier)
		.onSubmit {
			if draft != value {
				commit(draft)
			}
		}
		.onChange(of: focused) { _, isFocused in
			if !isFocused, draft != value {
				commit(draft)
			}
		}
		.onChange(of: value, initial: true) { _, value in
			draft = value
		}
	}
}

/// The ten types as buttons with a picture and a name.
private struct TypeGallery: View {
	let selection: ChartType
	let choose: (ChartType) -> Void

	var body: some View {
		// A lazy grid leaves its buttons out of accessibility while off
		// screen.
		Grid(horizontalSpacing: 4, verticalSpacing: 4) {
			// Four in a row fit the inspector's width.
			ForEach(0..<3, id: \.self) { row in
				GridRow {
					ForEach(ChartType.allCases[(row * 4)..<min(row * 4 + 4, ChartType.allCases.count)], id: \.self) { type in
						button(type)
					}
				}
			}
		}
		.accessibilityElement(children: .contain)
		.accessibilityLabel(Text(Strings.chartType))
	}

	private func button(_ type: ChartType) -> some View {
		Button {
			choose(type)
		} label: {
			VStack(spacing: 2) {
				Image(systemName: Self.symbol(type))
					.font(.title3)
					.frame(height: 20)
				Text(Strings.chartTypeName(type))
					.font(.caption2)
					.lineLimit(2)
					.multilineTextAlignment(.center)
			}
			.frame(maxWidth: .infinity, minHeight: 48)
			.background(type == selection ? Color.accentColor.opacity(0.2) : Color.clear, in: RoundedRectangle(cornerRadius: 5))
			.overlay(RoundedRectangle(cornerRadius: 5).stroke(type == selection ? Color.accentColor : Color.secondary.opacity(0.3), lineWidth: type == selection ? 1.5 : 0.5))
		}
		.buttonStyle(.plain)
		.accessibilityLabel(Text(Strings.chartTypeName(type)))
		.accessibilityAddTraits(type == selection ? .isSelected : [])
		.accessibilityIdentifier("chart.type.\(type.rawValue)")
	}

	static func symbol(_ type: ChartType) -> String {
		switch type {
		case .bar: "chart.bar.fill"
		case .stackedBar: "square.stack.3d.up.fill"
		case .horizontalBar: "align.horizontal.left.fill"
		case .horizontalStackedBar: "rectangle.split.3x1.fill"
		case .line: "chart.xyaxis.line"
		case .area: "chart.line.uptrend.xyaxis"
		case .mixed: "chart.bar.xaxis"
		case .pie: "chart.pie.fill"
		case .scatter: "chart.dots.scatter"
		case .hlco: "chart.line.flattrend.xyaxis"
		}
	}
}

/// Nine places of the legend, three by three.
private struct LegendPositionGrid: View {
	let selection: LegendPosition
	let choose: (LegendPosition) -> Void

	var body: some View {
		Grid(horizontalSpacing: 2, verticalSpacing: 2) {
			ForEach(0..<3, id: \.self) { row in
				GridRow {
					ForEach(0..<3, id: \.self) { column in
						let position = LegendPosition.allCases[row * 3 + column]
						Button {
							choose(position)
						} label: {
							RoundedRectangle(cornerRadius: 2)
								.fill(position == selection ? Color.accentColor : Color.secondary.opacity(0.25))
								.frame(width: 16, height: 12)
						}
						.buttonStyle(.plain)
						.accessibilityLabel(Text(Strings.legendPositionName(position)))
						.accessibilityAddTraits(position == selection ? .isSelected : [])
						.accessibilityIdentifier("chart.legend.\(position.rawValue)")
					}
				}
			}
		}
		.accessibilityElement(children: .contain)
		.accessibilityLabel(Text(Strings.legendPosition))
	}
}
