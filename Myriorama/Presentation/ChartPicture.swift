// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import Charts
import MyrioramaCore
import MyrioramaDrawing
import SwiftUI

/// Where the parts of a drawn chart lie, in the chart's own coordinates:
/// the surface finds what a double click or a drag hits.
struct ChartLayout: Equatable {
	var title: CGRect?
	/// Legend entries by the items of their series or slice.
	var legend: [ChartLegendEntry] = []
	var pieCenter: CGPoint?
	var pieRadius: CGFloat = 0
}

struct ChartLegendEntry: Equatable {
	var items: [ItemID]
	var frame: CGRect
}

/// A chart drawn with Swift Charts: the title above, the legend beside the
/// plot area (inside it only in the center position).
struct ChartPicture: View {
	let data: ChartData
	let style: ObjectStyle
	let locale: Locale
	/// Receives where the parts lie after each layout.
	var onLayout: (ChartLayout) -> Void = { _ in }

	nonisolated static let coordinateSpace = "chartContent"
	/// Share of the plot's half side a pie fills, leaving room for
	/// exploded slices.
	static let pieShare = 0.85

	@State private var layout = ChartLayout()

	private var settings: ChartSettings { data.settings }

	var body: some View {
		VStack(spacing: 4) {
			if !settings.title.isEmpty {
				Text(verbatim: settings.title)
					.font(titleFont)
					.foregroundStyle(ObjectDrawing.ink(style.textColor))
					.lineLimit(1)
					.onGeometryChange(for: CGRect.self) { $0.frame(in: .named(Self.coordinateSpace)) } action: { frame in
						layout.title = frame
						onLayout(layout)
					}
			}
			arranged
		}
		.padding(6)
		.frame(maxWidth: .infinity, maxHeight: .infinity)
		.background(Color.white)
		.coordinateSpace(.named(Self.coordinateSpace))
		.environment(\.locale, locale)
		.environment(\.colorScheme, .light)
		.onChange(of: settings.title.isEmpty) { _, empty in
			if empty {
				layout.title = nil
				onLayout(layout)
			}
		}
	}

	private var showsLegend: Bool {
		settings.legend.visible && !legendItems.isEmpty
	}

	/// The plot with the legend in its place: a row above or below, a
	/// column at a side, or over the middle of the plot.
	@ViewBuilder
	private var arranged: some View {
		let position = settings.legend.position
		switch position {
		case .topLeft, .top, .topRight:
			VStack(spacing: 4) {
				if showsLegend {
					legend(horizontal: true)
						.frame(maxWidth: .infinity, alignment: Self.alignment(position))
				}
				plot
			}
		case .bottomLeft, .bottom, .bottomRight:
			VStack(spacing: 4) {
				plot
				if showsLegend {
					legend(horizontal: true)
						.frame(maxWidth: .infinity, alignment: Self.alignment(position))
				}
			}
		case .left:
			HStack(spacing: 4) {
				if showsLegend {
					legend(horizontal: false)
				}
				plot
			}
		case .right:
			HStack(spacing: 4) {
				plot
				if showsLegend {
					legend(horizontal: false)
				}
			}
		case .center:
			plot
		}
	}

	private var plot: some View {
		chart
			.chartXAxisLabel(position: .bottom, alignment: .center) {
				if !settings.xTitle.isEmpty {
					Text(verbatim: settings.xTitle)
				}
			}
			.chartYAxisLabel(position: .leading, alignment: .center) {
				if !settings.yTitle.isEmpty {
					Text(verbatim: settings.yTitle)
				}
			}
			.chartLegend(.hidden)
			.chartOverlay { proxy in
				GeometryReader { geometry in
					let frame = proxy.plotFrame.map { geometry[$0] } ?? .zero
					overlay(in: frame)
				}
			}
	}

	private var bodyFont: Font {
		StyleDrawing.font(Style(fontFamily: style.font.family, fontSize: style.font.size), fallback: style.font)
	}

	private var titleFont: Font {
		StyleDrawing.font(Style(fontFamily: style.font.family, fontSize: style.font.size * 1.25, bold: true), fallback: style.font)
	}

	// MARK: Marks

	private var keys: [String] {
		data.positions.map { Self.key($0.index) }
	}

	private static func key(_ index: Int) -> String {
		String(index)
	}

	private func color(_ series: ChartSeries) -> Color {
		StyleDrawing.color(series.color)
	}

	/// A value of a series as drawn against the first axis.
	private func plotted(_ series: ChartSeries, _ value: Double) -> Double {
		data.usesSecondAxis(series) ? data.secondScale.map(value, onto: data.valueScale) : value
	}

	@ViewBuilder
	private var chart: some View {
		switch settings.type {
		case .pie:
			Chart {
				ForEach(data.pieSlices, id: \.position) { slice in
					SectorMark(angle: .value("Value", slice.value), outerRadius: .ratio(Self.pieShare), angularInset: 1)
						.foregroundStyle(StyleDrawing.color(data.positions[slice.position].color))
						.offset(x: explodedOffset(slice).width, y: explodedOffset(slice).height)
						.annotation(position: .overlay) {
							Text(verbatim: pieLabel(slice))
								.font(.caption)
								.foregroundStyle(Self.labelColor(on: data.positions[slice.position].color))
						}
				}
			}
		case .scatter:
			Chart {
				ForEach(data.visibleSeries.filter { $0.index > 0 }) { series in
					ForEach(scatterPoints(series)) { point in
						PointMark(x: .value("X", point.x), y: .value("Y", point.y))
							.foregroundStyle(color(series))
					}
				}
			}
			.chartXScale(domain: data.scatterXScale.lower...data.scatterXScale.upper)
			.chartXAxis {
				AxisMarks(values: data.scatterXScale.ticks) { value in
					AxisGridLine()
					AxisValueLabel {
						Text(verbatim: format(value.as(Double.self) ?? 0))
					}
				}
			}
			.modifier(ValueAxis(data: data, horizontal: false, format: format))
		case .horizontalBar, .horizontalStackedBar:
			Chart {
				ForEach(data.visibleSeries) { series in
					ForEach(points(series, stacked: settings.type.isStacked)) { point in
						bar(series, position: point.id, value: point.value, horizontal: true)
					}
				}
			}
			.chartYScale(domain: keys)
			.chartYAxis {
				positionAxis
			}
			.modifier(ValueAxis(data: data, horizontal: true, format: format))
		default:
			Chart {
				verticalMarks
			}
			.chartXScale(domain: keys)
			.chartXAxis {
				positionAxis
			}
			.modifier(ValueAxis(data: data, horizontal: false, format: format))
		}
	}

	@ChartContentBuilder
	private var verticalMarks: some ChartContent {
		switch settings.type {
		case .line:
			ForEach(data.visibleSeries) { series in
				line(series)
			}
		case .area:
			ForEach(data.visibleSeries) { series in
				area(series)
			}
		case .mixed:
			ForEach(data.visibleSeries.filter { data.mixedType(of: $0) == .area }) { series in
				area(series)
			}
			ForEach(data.visibleSeries.filter { data.mixedType(of: $0) == .bar }) { series in
				ForEach(points(series, stacked: false)) { point in
					bar(series, position: point.id, value: point.value, horizontal: false)
				}
			}
			ForEach(data.visibleSeries.filter { data.mixedType(of: $0) == .line }) { series in
				line(series)
			}
		case .hlco:
			hlcoMarks
		default:
			ForEach(data.visibleSeries) { series in
				ForEach(points(series, stacked: settings.type.isStacked)) { point in
					bar(series, position: point.id, value: point.value, horizontal: false)
				}
			}
		}
	}

	/// A value at a position on the X axis.
	private struct Point: Identifiable {
		let id: Int
		let value: Double
	}

	/// Points of a series without a gap: a missing value breaks a line.
	private struct Run: Identifiable {
		let id: String
		let points: [Point]
	}

	private struct ScatterPoint: Identifiable {
		let id: Int
		let x: Double
		let y: Double
	}

	private struct Stroke: Identifiable {
		let id: Int
		let low: Double
		let high: Double
	}

	/// Positions and values of a series that have a value.
	private func points(_ series: ChartSeries, stacked: Bool) -> [Point] {
		series.values.indices.compactMap { position in
			let value = stacked ? data.stackedValue(series, at: position) : series.values[position]
			return value.map { Point(id: position, value: plotted(series, $0)) }
		}
	}

	private func runs(_ series: ChartSeries) -> [Run] {
		var runs: [Run] = []
		var current: [Point] = []
		for (position, value) in series.values.enumerated() {
			if let value {
				current.append(Point(id: position, value: plotted(series, value)))
			} else if !current.isEmpty {
				runs.append(Run(id: "\(series.index)-\(runs.count)", points: current))
				current = []
			}
		}
		if !current.isEmpty {
			runs.append(Run(id: "\(series.index)-\(runs.count)", points: current))
		}
		return runs
	}

	/// Bars of several series stand side by side, or on one another in
	/// stacked types.
	@ChartContentBuilder
	private func bar(_ series: ChartSeries, position: Int, value: Double, horizontal: Bool) -> some ChartContent {
		if settings.type.isStacked {
			if horizontal {
				BarMark(x: .value("Value", value), y: .value("Position", Self.key(position)))
					.foregroundStyle(color(series))
			} else {
				BarMark(x: .value("Position", Self.key(position)), y: .value("Value", value))
					.foregroundStyle(color(series))
			}
		} else if horizontal {
			BarMark(x: .value("Value", value), y: .value("Position", Self.key(position)))
				.foregroundStyle(color(series))
				.position(by: .value("Series", String(series.index)))
		} else {
			BarMark(x: .value("Position", Self.key(position)), y: .value("Value", value))
				.foregroundStyle(color(series))
				.position(by: .value("Series", String(series.index)))
		}
	}

	@ChartContentBuilder
	private func line(_ series: ChartSeries) -> some ChartContent {
		ForEach(runs(series)) { run in
			ForEach(run.points) { point in
				LineMark(x: .value("Position", Self.key(point.id)), y: .value("Value", point.value), series: .value("Series", run.id))
					.foregroundStyle(color(series))
					.symbol(Circle())
					.symbolSize(18)
			}
		}
	}

	@ChartContentBuilder
	private func area(_ series: ChartSeries) -> some ChartContent {
		ForEach(runs(series)) { run in
			ForEach(run.points) { point in
				AreaMark(x: .value("Position", Self.key(point.id)), y: .value("Value", point.value), series: .value("Series", run.id), stacking: .unstacked)
					.foregroundStyle(color(series).opacity(0.55))
			}
		}
	}

	/// The high–low stroke, the open tick on the left and the close tick on
	/// the right; the fifth series as bars against the second axis, the rest
	/// as lines.
	@ChartContentBuilder
	private var hlcoMarks: some ChartContent {
		let series = data.series
		let visible = Set(data.visibleSeries.map(\.index))
		if series.count > HLCORole.volume.index, visible.contains(HLCORole.volume.index) {
			let volume = series[HLCORole.volume.index]
			ForEach(points(volume, stacked: false)) { point in
				BarMark(x: .value("Position", Self.key(point.id)), y: .value("Value", point.value))
					.foregroundStyle(color(volume).opacity(0.5))
			}
		}
		if series.count > HLCORole.low.index {
			ForEach(hlcoStrokes) { stroke in
				RuleMark(x: .value("Position", Self.key(stroke.id)), yStart: .value("Low", stroke.low), yEnd: .value("High", stroke.high))
					.foregroundStyle(ObjectDrawing.ink(nil))
					.lineStyle(StrokeStyle(lineWidth: 1.5))
			}
		}
		if series.count > HLCORole.close.index, visible.contains(HLCORole.close.index) {
			ForEach(points(series[HLCORole.close.index], stacked: false)) { point in
				RectangleMark(x: .value("Position", Self.key(point.id)), y: .value("Value", point.value), width: 6, height: 1.5)
					.foregroundStyle(ObjectDrawing.ink(nil))
					.offset(x: 3)
			}
		}
		if series.count > HLCORole.open.index, visible.contains(HLCORole.open.index) {
			ForEach(points(series[HLCORole.open.index], stacked: false)) { point in
				RectangleMark(x: .value("Position", Self.key(point.id)), y: .value("Value", point.value), width: 6, height: 1.5)
					.foregroundStyle(ObjectDrawing.ink(nil))
					.offset(x: -3)
			}
		}
		ForEach(data.hlcoLines) { other in
			line(other)
		}
	}

	/// Positions with both a high and a low value.
	private var hlcoStrokes: [Stroke] {
		let high = data.series[HLCORole.high.index]
		let low = data.series[HLCORole.low.index]
		guard high.isVisible, low.isVisible else {
			return []
		}
		return data.positions.indices.compactMap { position in
			guard let h = high.values[position], let l = low.values[position] else {
				return nil
			}
			return Stroke(id: position, low: l, high: h)
		}
	}

	private func scatterPoints(_ series: ChartSeries) -> [ScatterPoint] {
		guard let xs = data.series.first?.values else {
			return []
		}
		return series.values.indices.compactMap { position in
			guard position < xs.count, let x = xs[position], let y = series.values[position] else {
				return nil
			}
			return ScatterPoint(id: position, x: x, y: y)
		}
	}

	private var positionAxis: some AxisContent {
		AxisMarks(values: keys) { value in
			AxisValueLabel {
				if let key = value.as(String.self), let index = Int(key), data.positions.indices.contains(index) {
					Text(verbatim: data.positions[index].name)
				}
			}
		}
	}

	private func format(_ value: Double) -> String {
		ValueFormatter(locale: locale).text(for: value, format: settings.yAxis.format ?? .general)
	}

	private func pieLabel(_ slice: PieSlice) -> String {
		switch settings.pieLabels {
		case .percent: (slice.share).formatted(.percent.precision(.fractionLength(1)).locale(locale))
		case .value: format(slice.value)
		}
	}

	private func explodedOffset(_ slice: PieSlice) -> CGSize {
		guard data.positions[slice.position].entry.exploded == true else {
			return .zero
		}
		let distance = layout.pieRadius * PieSlice.explodedShare
		return CGSize(width: sin(slice.middleAngle) * distance, height: -cos(slice.middleAngle) * distance)
	}

	// MARK: Legend and messages

	private struct LegendItem: Identifiable {
		let id: Int
		let items: [ItemID]
		let name: String
		let color: Color
	}

	private var legendItems: [LegendItem] {
		if settings.type == .pie {
			let shown = Set(data.pieSlices.map(\.position))
			return data.positions.filter { shown.contains($0.index) }.map { LegendItem(id: $0.index, items: $0.items, name: $0.name, color: StyleDrawing.color($0.color)) }
		}
		return data.visibleSeries.map { LegendItem(id: $0.index, items: $0.items, name: $0.name, color: color($0)) }
	}

	@ViewBuilder
	private func overlay(in plot: CGRect) -> some View {
		ZStack(alignment: Self.alignment(settings.legend.position)) {
			Color.clear
			if settings.type == .scatter, data.series.count < 2 {
				Text(Strings.scatterNeedsTwoSeries)
					.font(.callout)
					.foregroundStyle(.secondary)
					.frame(maxWidth: .infinity, maxHeight: .infinity)
			}
			if showsLegend, settings.legend.position == .center {
				legend(horizontal: false)
					.padding(6)
			}
		}
		.frame(width: plot.width, height: plot.height)
		.offset(x: plot.minX, y: plot.minY)
		.onChange(of: plot, initial: true) { _, plot in
			let radius = min(plot.width, plot.height) / 2 * Self.pieShare
			let center = CGPoint(x: plot.midX, y: plot.midY)
			guard layout.pieRadius != radius || layout.pieCenter != center else {
				return
			}
			layout.pieRadius = radius
			layout.pieCenter = settings.type == .pie ? center : nil
			onLayout(layout)
		}
	}

	private func legend(horizontal: Bool) -> some View {
		let stack = horizontal ? AnyLayout(HStackLayout(spacing: 8)) : AnyLayout(VStackLayout(alignment: .leading, spacing: 2))
		return stack {
			ForEach(legendItems) { item in
				HStack(spacing: 4) {
					RoundedRectangle(cornerRadius: 2)
						.fill(item.color)
						.frame(width: 10, height: 10)
					Text(verbatim: item.name)
						.font(bodyFont)
						.foregroundStyle(ObjectDrawing.ink(style.textColor))
						.lineLimit(1)
				}
				.onGeometryChange(for: CGRect.self) { $0.frame(in: .named(Self.coordinateSpace)) } action: { frame in
					layout.legend.removeAll { $0.items == item.items }
					layout.legend.append(ChartLegendEntry(items: item.items, frame: frame))
					onLayout(layout)
				}
			}
		}
		.padding(5)
		.background(Color.white.opacity(0.9))
		.border(Color.black.opacity(0.35), width: 0.5)
		.onChange(of: legendItems.map(\.items)) { _, shown in
			layout.legend.removeAll { !shown.contains($0.items) }
			onLayout(layout)
		}
	}

	/// Black on light slices, white on dark ones.
	static func labelColor(on color: StyleColor) -> Color {
		let luminance = 0.299 * Double(color.red) + 0.587 * Double(color.green) + 0.114 * Double(color.blue)
		return luminance > 150 ? .black : .white
	}

	static func alignment(_ position: LegendPosition) -> Alignment {
		switch position {
		case .topLeft: .topLeading
		case .top: .top
		case .topRight: .topTrailing
		case .left: .leading
		case .center: .center
		case .right: .trailing
		case .bottomLeft: .bottomLeading
		case .bottom: .bottom
		case .bottomRight: .bottomTrailing
		}
	}
}

/// The value axis: its scale and labels on the left (or along the bottom
/// for horizontal types), and the second axis on the right.
private struct ValueAxis: ViewModifier {
	let data: ChartData
	let horizontal: Bool
	let format: (Double) -> String

	func body(content: Content) -> some View {
		let scale = data.valueScale
		let domain = scale.lower...scale.upper
		if horizontal {
			content
				.chartXScale(domain: domain)
				.chartXAxis {
					AxisMarks(values: scale.ticks) { value in
						AxisGridLine()
						AxisValueLabel {
							Text(verbatim: format(value.as(Double.self) ?? 0))
						}
					}
				}
		} else {
			content
				.chartYScale(domain: domain)
				.chartYAxis {
					AxisMarks(position: .leading, values: scale.ticks) { value in
						AxisGridLine()
						AxisValueLabel {
							Text(verbatim: format(value.as(Double.self) ?? 0))
						}
					}
					if data.hasSecondAxis {
						let second = data.secondScale
						AxisMarks(position: .trailing, values: second.ticks.map { second.map($0, onto: scale) }) { value in
							AxisValueLabel {
								Text(verbatim: format(scale.map(value.as(Double.self) ?? 0, onto: second)))
							}
						}
					}
				}
		}
	}
}
