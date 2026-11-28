// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation

/// The kinds of charts.
public enum ChartType: String, Codable, Hashable, Sendable, CaseIterable {
	case bar
	case stackedBar
	case horizontalBar
	case horizontalStackedBar
	case line
	case area
	case mixed
	case pie
	case scatter
	case hlco

	/// Values of a position stacked on one another.
	public var isStacked: Bool {
		self == .stackedBar || self == .horizontalStackedBar
	}

	/// Types with a second value axis on the right.
	public var allowsSecondAxis: Bool {
		switch self {
		case .bar, .stackedBar, .line, .area, .mixed, .hlco: true
		case .horizontalBar, .horizontalStackedBar, .pie, .scatter: false
		}
	}
}

/// Which way of the grid makes the series.
public enum ChartSeriesAxis: String, Codable, Hashable, Sendable, CaseIterable {
	/// Each row is a series; the columns lie along the X axis.
	case rows
	case columns
}

/// Where the legend stands inside the plot area.
public enum LegendPosition: String, Codable, Hashable, Sendable, CaseIterable {
	case topLeft, top, topRight
	case left, center, right
	case bottomLeft, bottom, bottomRight
}

/// How a series of a mixed chart is drawn.
public enum MixedSeriesType: String, Codable, Hashable, Sendable, CaseIterable {
	case bar
	case line
	case area
}

/// What the slices of a pie say.
public enum PieLabels: String, Codable, Hashable, Sendable, CaseIterable {
	case percent
	case value
}

public struct ChartLegend: Codable, Hashable, Sendable {
	public var visible: Bool
	public var position: LegendPosition

	public init(visible: Bool = true, position: LegendPosition = .topRight) {
		self.visible = visible
		self.position = position
	}
}

/// The value axis: automatic, or a range and step of one's own.
public struct ChartAxis: Codable, Hashable, Sendable {
	public var automatic: Bool
	public var minimum: Double
	public var maximum: Double
	public var step: Double
	/// The format of the labels; none is General.
	public var format: NumberFormat?

	public init(automatic: Bool = true, minimum: Double = 0, maximum: Double = 100, step: Double = 20, format: NumberFormat? = nil) {
		self.automatic = automatic
		self.minimum = minimum
		self.maximum = maximum
		self.step = step
		self.format = format
	}

	/// A range of one's own counts only when it makes sense.
	public var usesOwnRange: Bool {
		!automatic && minimum < maximum && step > 0 && (maximum - minimum) / step <= 1000
	}
}

/// Settings of one series, or one slice of a pie, kept with its items.
public struct ChartEntry: Codable, Hashable, Sendable {
	/// The items naming the series or slice, as in its cell names.
	public var items: [ItemID]
	public var label: String?
	public var mixedType: MixedSeriesType?
	public var secondAxis: Bool?
	public var hidden: Bool?
	public var color: StyleColor?
	public var exploded: Bool?

	public init(items: [ItemID], label: String? = nil, mixedType: MixedSeriesType? = nil, secondAxis: Bool? = nil, hidden: Bool? = nil, color: StyleColor? = nil, exploded: Bool? = nil) {
		self.items = items
		self.label = label
		self.mixedType = mixedType
		self.secondAxis = secondAxis
		self.hidden = hidden
		self.color = color
		self.exploded = exploded
	}

	/// Whether the entry sets nothing.
	public var isEmpty: Bool {
		(label ?? "").isEmpty && mixedType == nil && secondAxis != true && hidden != true && color == nil && exploded != true
	}
}

public struct ChartSettings: Codable, Hashable, Sendable {
	public var type: ChartType
	/// Stacked types: each value as its share of the position.
	public var percent: Bool
	public var series: ChartSeriesAxis
	public var title: String
	public var xTitle: String
	public var yTitle: String
	public var legend: ChartLegend
	public var yAxis: ChartAxis
	public var pieLabels: PieLabels
	/// Never empty entries.
	public private(set) var entries: [ChartEntry]

	public init(type: ChartType = .bar, percent: Bool = false, series: ChartSeriesAxis = .rows, title: String = "", xTitle: String = "", yTitle: String = "", legend: ChartLegend = ChartLegend(), yAxis: ChartAxis = ChartAxis(), pieLabels: PieLabels = .percent, entries: [ChartEntry] = []) {
		self.type = type
		self.percent = percent
		self.series = series
		self.title = title
		self.xTitle = xTitle
		self.yTitle = yTitle
		self.legend = legend
		self.yAxis = yAxis
		self.pieLabels = pieLabels
		self.entries = entries.filter { !$0.isEmpty }
	}

	public func entry(for items: [ItemID]) -> ChartEntry {
		entries.first { $0.items == items } ?? ChartEntry(items: items)
	}

	/// Changes the entry of `items`; an entry left empty is dropped.
	public mutating func change(_ items: [ItemID], _ change: (inout ChartEntry) -> Void) {
		var entry = entry(for: items)
		change(&entry)
		entries.removeAll { $0.items == items }
		if !entry.isEmpty {
			entries.append(entry)
		}
	}
}

/// A chart of the values in part of a view, drawn live.
public struct Chart: Codable, Hashable, Sendable {
	public var worksheet: WorksheetID
	public var view: ViewID
	/// Which part of the view, as for a hotview.
	public var region: HotviewRegion
	public var settings: ChartSettings

	public init(worksheet: WorksheetID, view: ViewID, region: HotviewRegion, settings: ChartSettings = ChartSettings()) {
		self.worksheet = worksheet
		self.view = view
		self.region = region
		self.settings = settings
	}

	/// The part of the view as a hotview would show it.
	public var link: Hotview {
		Hotview(worksheet: worksheet, view: view, region: region)
	}

	/// The largest number of series drawn.
	public static let maximumSeries = 23
	/// Size of a new chart in points.
	public static let defaultSize = (width: 360.0, height: 252.0)
}

/// Colours of series and slices by position.
public enum ChartPalette {
	/// System colours of the light appearance.
	public static let base: [StyleColor] = [
		StyleColor(red: 0, green: 122, blue: 255),
		StyleColor(red: 255, green: 149, blue: 0),
		StyleColor(red: 52, green: 199, blue: 89),
		StyleColor(red: 255, green: 59, blue: 48),
		StyleColor(red: 175, green: 82, blue: 222),
		StyleColor(red: 162, green: 132, blue: 94),
		StyleColor(red: 255, green: 45, blue: 85),
		StyleColor(red: 48, green: 176, blue: 199),
		StyleColor(red: 88, green: 86, blue: 214),
		StyleColor(red: 255, green: 204, blue: 0),
		StyleColor(red: 0, green: 199, blue: 190),
		StyleColor(red: 142, green: 142, blue: 147),
	]

	/// The base colours, then the same lightened.
	public static func color(at index: Int) -> StyleColor {
		let color = Self.base[index % Self.base.count]
		guard (index / Self.base.count) % 2 == 1 else {
			return color
		}
		func lighter(_ value: UInt8) -> UInt8 {
			UInt8((Double(value) + (255 - Double(value)) * 0.45).rounded())
		}
		return StyleColor(red: lighter(color.red), green: lighter(color.green), blue: lighter(color.blue))
	}
}
