// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation

/// One series of a chart: a row or column of its region.
public struct ChartSeries: Hashable, Sendable, Identifiable {
	/// Position among the series, which picks the colour and the role.
	public let index: Int
	public let items: [ItemID]
	/// The label set for the series, else its names.
	public let name: String
	/// One value per position on the X axis; `nil` draws no point.
	public let values: [Double?]
	public let entry: ChartEntry

	public var id: Int { index }

	public var isVisible: Bool { entry.hidden != true }

	public var color: StyleColor { entry.color ?? ChartPalette.color(at: index) }
}

/// A position on the X axis, which is also a slice of a pie.
public struct ChartPosition: Hashable, Sendable, Identifiable {
	public let index: Int
	public let items: [ItemID]
	public let name: String
	public let entry: ChartEntry

	public var id: Int { index }

	public var color: StyleColor { entry.color ?? ChartPalette.color(at: index) }
}

/// What a chart draws: its series and the positions of their values.
public struct ChartData: Hashable, Sendable {
	/// At most `Chart.maximumSeries`, hidden ones too.
	public let series: [ChartSeries]
	public let positions: [ChartPosition]
	/// Series the region gives, also those beyond the limit.
	public let regionSeries: Int
	public let settings: ChartSettings

	public init(series: [ChartSeries], positions: [ChartPosition], regionSeries: Int, settings: ChartSettings) {
		self.series = series
		self.positions = positions
		self.regionSeries = regionSeries
		self.settings = settings
	}

	public var visibleSeries: [ChartSeries] {
		series.filter(\.isVisible)
	}

	/// How a series of a mixed chart is drawn: as set, else with four
	/// series or more the first two as bars, with fewer the first one.
	public func mixedType(of series: ChartSeries) -> MixedSeriesType {
		if let type = series.entry.mixedType {
			return type
		}
		let bars = self.series.count >= 4 ? 2 : 1
		return series.index < bars ? .bar : .line
	}

	/// Whether a series is measured against the second value axis; in an
	/// HLCO chart, always the fifth.
	public func usesSecondAxis(_ series: ChartSeries) -> Bool {
		guard settings.type.allowsSecondAxis else {
			return false
		}
		if settings.type == .hlco {
			return series.index == HLCORole.volume.index
		}
		return series.entry.secondAxis == true
	}

	/// Visible series an HLCO chart draws as lines: those after the
	/// volume.
	public var hlcoLines: [ChartSeries] {
		visibleSeries.filter { $0.index > HLCORole.volume.index }
	}

	/// Whether any visible series uses the second axis.
	public var hasSecondAxis: Bool {
		visibleSeries.contains(where: usesSecondAxis)
	}

	/// The value a stacked chart draws: in the 100% variant, the share of
	/// the sum of the position's absolute values, in percent.
	public func stackedValue(_ series: ChartSeries, at position: Int) -> Double? {
		guard let value = series.values[position] else {
			return nil
		}
		guard settings.percent else {
			return value
		}
		let total = visibleSeries.reduce(0) { $0 + abs($1.values[position] ?? 0) }
		return total > 0 ? value / total * 100 : 0
	}

	/// The values the value axis must show: on the second axis or the
	/// first.
	public func axisValues(second: Bool) -> [Double] {
		let type = settings.type
		let measured = visibleSeries.filter { usesSecondAxis($0) == second }
		if type.isStacked {
			// Positive values pile up from zero, negative ones down.
			return positions.indices.flatMap { position -> [Double] in
				let values = measured.compactMap { stackedValue($0, at: position) }
				return [values.filter { $0 > 0 }.reduce(0, +), values.filter { $0 < 0 }.reduce(0, +)]
			}
		}
		if type == .scatter {
			return measured.filter { $0.index > 0 }.flatMap { $0.values.compactMap { $0 } }
		}
		return measured.flatMap { $0.values.compactMap { $0 } }
	}

	/// The scale of the value axis: one's own range, or automatic.
	public var valueScale: ChartScale {
		if settings.type.isStacked, settings.percent, !settings.yAxis.usesOwnRange {
			let values = axisValues(second: false)
			return ChartScale(lower: values.contains { $0 < 0 } ? -100 : 0, upper: 100, step: 20)
		}
		if settings.yAxis.usesOwnRange {
			return ChartScale(lower: settings.yAxis.minimum, upper: settings.yAxis.maximum, step: settings.yAxis.step)
		}
		return ChartScale.automatic(axisValues(second: false))
	}

	/// The scale of the second value axis.
	public var secondScale: ChartScale {
		ChartScale.automatic(axisValues(second: true))
	}

	/// The scale of the X axis of a scatter chart: the first series.
	public var scatterXScale: ChartScale {
		ChartScale.automatic(series.first?.values.compactMap { $0 } ?? [], includingZero: false)
	}

	/// The series a pie shows: the first visible one.
	public var pieSeries: ChartSeries? {
		visibleSeries.first
	}

	/// The slices of the pie: positive values, clockwise from the top.
	public var pieSlices: [PieSlice] {
		guard let series = pieSeries else {
			return []
		}
		let shown = positions.filter { $0.entry.hidden != true }.compactMap { position -> (Int, Double)? in
			guard let value = series.values[position.index], value > 0 else {
				return nil
			}
			return (position.index, value)
		}
		let total = shown.reduce(0) { $0 + $1.1 }
		guard total > 0 else {
			return []
		}
		var start = 0.0
		return shown.map { position, value in
			let end = start + value / total * 2 * .pi
			defer { start = end }
			return PieSlice(position: position, value: value, share: value / total, startAngle: start, endAngle: end)
		}
	}
}

/// The roles of series in an HLCO chart, by position.
public enum HLCORole: Int, CaseIterable, Sendable {
	case high
	case low
	case close
	case open
	/// Bars against the second axis.
	case volume

	public var index: Int { rawValue }
}

/// A slice of a pie; angles in radians clockwise from the top.
public struct PieSlice: Hashable, Sendable {
	public let position: Int
	public let value: Double
	/// Of the whole pie, 0–1.
	public let share: Double
	public let startAngle: Double
	public let endAngle: Double

	public var middleAngle: Double { (startAngle + endAngle) / 2 }

	/// How far an exploded slice moves out, as a share of the radius.
	public static let explodedShare = 0.1

	/// The slice under `point`, seen from the pie's `center`, within
	/// `radius`; exploded slices reach further out.
	public static func slice(at point: PagePoint, center: PagePoint, radius: Double, in slices: [PieSlice]) -> PieSlice? {
		let dx = point.x - center.x
		let dy = point.y - center.y
		guard hypot(dx, dy) <= radius * (1 + explodedShare) else {
			return nil
		}
		var angle = atan2(dx, -dy)
		if angle < 0 {
			angle += 2 * .pi
		}
		return slices.first { angle >= $0.startAngle && angle < $0.endAngle }
	}

	/// Whether a drag from `start` to `end` moves outward from the centre
	/// along the slice.
	public func dragsOutward(from start: PagePoint, to end: PagePoint) -> Bool {
		let along = (end.x - start.x) * sin(middleAngle) - (end.y - start.y) * cos(middleAngle)
		return along > 0
	}
}

/// A range of values with a step between labels.
public struct ChartScale: Hashable, Sendable {
	public let lower: Double
	public let upper: Double
	public let step: Double

	public init(lower: Double, upper: Double, step: Double) {
		self.lower = lower
		self.upper = upper
		self.step = step
	}

	/// The label values from the lower end to the upper one.
	public var ticks: [Double] {
		guard step > 0, upper > lower else {
			return [lower]
		}
		let count = Int(((upper - lower) / step + 1e-9).rounded(.down))
		return (0...count).map { lower + Double($0) * step }
	}

	/// A range of round values around `values`, with about five steps of
	/// 1, 2, 2.5 or 5 times a power of ten; with zero unless told not to.
	public static func automatic(_ values: [Double], includingZero: Bool = true) -> ChartScale {
		var low = values.min() ?? 0
		var high = values.max() ?? 1
		if includingZero {
			low = min(low, 0)
			high = max(high, 0)
		}
		if low == high {
			if low == 0 {
				high = 1
			} else {
				let room = abs(low) / 2
				low -= room
				high += room
			}
		}
		let rough = (high - low) / 5
		let magnitude = pow(10, (log10(rough)).rounded(.down))
		let normal = rough / magnitude
		let factor: Double = normal <= 1 ? 1 : normal <= 2 ? 2 : normal <= 2.5 ? 2.5 : normal <= 5 ? 5 : 10
		let step = factor * magnitude
		let lower = (low / step).rounded(.down) * step
		let upper = (high / step).rounded(.up) * step
		return ChartScale(lower: lower, upper: upper == lower ? lower + step : upper, step: step)
	}

	/// `value` of this scale on `other` at the same height, for series
	/// drawn against a second axis.
	public func map(_ value: Double, onto other: ChartScale) -> Double {
		guard upper > lower else {
			return other.lower
		}
		return other.lower + (value - lower) / (upper - lower) * (other.upper - other.lower)
	}
}

extension Worksheet {
	/// Which way series run in a chart made from `selection`: rows for
	/// row items, columns for column items; otherwise columns when the
	/// region has more rows than columns, else rows.
	public func chartSeriesAxis(for selection: Selection, source: HotviewSource) -> ChartSeriesAxis {
		if case .items(let items) = selection {
			if source.view.rows.contains(items.category) {
				return .rows
			}
			if source.view.columns.contains(items.category) {
				return .columns
			}
		}
		return source.rows.count > source.columns.count ? .columns : .rows
	}

	/// How many series the region of `source` gives running along `axis`.
	public func chartSeriesCount(_ source: HotviewSource, axis: ChartSeriesAxis) -> Int {
		axis == .rows ? source.rows.count : source.columns.count
	}

	/// What a chart draws, from the cells and the calculated `results`;
	/// `nil` when its view is gone.
	public func chartData(_ chart: Chart, pageItems: [CategoryID: ItemID], results: [CellKey: CellValue]) -> ChartData? {
		guard let source = hotviewSource(chart.link, pageItems: pageItems) else {
			return nil
		}
		let layout = source.layout
		let settings = chart.settings
		let byRows = settings.series == .rows
		let seriesLines = byRows ? Array(source.rows) : Array(source.columns)
		let positionLines = byRows ? Array(source.columns) : Array(source.rows)
		let seriesItems = seriesLines.map { byRows ? layout.rows[$0] : layout.columns[$0] }
		let positionItems = positionLines.map { byRows ? layout.columns[$0] : layout.rows[$0] }
		let seriesNames = chartNames(seriesItems)
		let positionNames = chartNames(positionItems)
		let series = seriesLines.prefix(Chart.maximumSeries).enumerated().map { index, line in
			let values = positionLines.map { other -> Double? in
				let key = byRows ? layout.cellKey(row: line, column: other) : layout.cellKey(row: other, column: line)
				if case .number(let number) = cells[key] ?? results[key] {
					return number
				}
				return nil
			}
			let entry = settings.entry(for: seriesItems[index])
			return ChartSeries(index: index, items: seriesItems[index], name: Self.label(entry, else: seriesNames[index]), values: values, entry: entry)
		}
		let positions = positionItems.enumerated().map { index, items in
			let entry = settings.entry(for: items)
			return ChartPosition(index: index, items: items, name: Self.label(entry, else: positionNames[index]), entry: entry)
		}
		return ChartData(series: series, positions: positions, regionSeries: seriesLines.count, settings: settings)
	}

	private static func label(_ entry: ChartEntry, else name: String) -> String {
		if let label = entry.label, !label.isEmpty {
			return label
		}
		return name
	}

	/// Names of rows or columns: their item names joined by `:`, without
	/// levels that have one item only; all of them when every level has.
	func chartNames(_ lines: [[ItemID]]) -> [String] {
		let depth = lines.first?.count ?? 0
		let varying = (0..<depth).filter { level in Set(lines.map { $0[level] }).count > 1 }
		let levels = varying.isEmpty ? Array(0..<depth) : varying
		return lines.map { items in
			levels.map { itemName(items[$0]) }.joined(separator: ":")
		}
	}

	private func itemName(_ id: ItemID) -> String {
		for category in categories {
			if let item = category.item(id) {
				return item.name
			}
		}
		return ""
	}
}
