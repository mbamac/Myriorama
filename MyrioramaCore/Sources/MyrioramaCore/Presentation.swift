// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation

public enum PresentationTag {}
public enum ObjectTag {}

public typealias PresentationID = Identifier<PresentationTag>
public typealias ObjectID = Identifier<ObjectTag>

/// A point on the drawing surface of a presentation, in points from the
/// top left corner of the first page's printable area; y grows downwards.
public struct PagePoint: Codable, Hashable, Sendable {
	public var x: Double
	public var y: Double

	public init(x: Double, y: Double) {
		self.x = x
		self.y = y
	}

	public func distance(to other: PagePoint) -> Double {
		hypot(other.x - x, other.y - y)
	}
}

/// A rectangle on the drawing surface, never with a negative size.
public struct PageRect: Codable, Hashable, Sendable {
	public var x: Double
	public var y: Double
	public var width: Double
	public var height: Double

	public init(x: Double, y: Double, width: Double, height: Double) {
		self.x = x
		self.y = y
		self.width = width
		self.height = height
	}

	/// The rectangle with `a` and `b` as opposite corners.
	public init(_ a: PagePoint, _ b: PagePoint) {
		self.init(x: min(a.x, b.x), y: min(a.y, b.y), width: abs(b.x - a.x), height: abs(b.y - a.y))
	}

	public var minX: Double { x }
	public var minY: Double { y }
	public var maxX: Double { x + width }
	public var maxY: Double { y + height }
	public var midX: Double { x + width / 2 }
	public var midY: Double { y + height / 2 }

	public func contains(_ point: PagePoint, tolerance: Double = 0) -> Bool {
		point.x >= minX - tolerance && point.x <= maxX + tolerance && point.y >= minY - tolerance && point.y <= maxY + tolerance
	}

	public func contains(_ other: PageRect) -> Bool {
		other.minX >= minX && other.maxX <= maxX && other.minY >= minY && other.maxY <= maxY
	}

	public func union(_ other: PageRect) -> PageRect {
		PageRect(PagePoint(x: min(minX, other.minX), y: min(minY, other.minY)), PagePoint(x: max(maxX, other.maxX), y: max(maxY, other.maxY)))
	}

	public func offsetBy(dx: Double, dy: Double) -> PageRect {
		PageRect(x: x + dx, y: y + dy, width: width, height: height)
	}

	public func corner(_ corner: Corner) -> PagePoint {
		switch corner {
		case .topLeft: PagePoint(x: minX, y: minY)
		case .topRight: PagePoint(x: maxX, y: minY)
		case .bottomLeft: PagePoint(x: minX, y: maxY)
		case .bottomRight: PagePoint(x: maxX, y: maxY)
		}
	}
}

/// A corner of an object's frame.
public enum Corner: String, Codable, Hashable, Sendable, CaseIterable {
	case topLeft
	case topRight
	case bottomLeft
	case bottomRight

	public var opposite: Corner {
		switch self {
		case .topLeft: .bottomRight
		case .topRight: .bottomLeft
		case .bottomLeft: .topRight
		case .bottomRight: .topLeft
		}
	}

	/// The corner where `point` lies seen from `other`.
	public static func of(_ point: PagePoint, from other: PagePoint) -> Corner {
		switch (point.x <= other.x, point.y <= other.y) {
		case (true, true): .topLeft
		case (false, true): .topRight
		case (true, false): .bottomLeft
		case (false, false): .bottomRight
		}
	}
}

/// Arrowheads of a line.
public enum ArrowPlacement: String, Codable, Hashable, Sendable, CaseIterable {
	case none
	/// At the end point.
	case end
	case both
}

/// A shadow to the right and below an object.
public enum ObjectShadow: String, Codable, Hashable, Sendable, CaseIterable {
	case none
	case small
	case large

	/// How far the shadow lies right and down, in points.
	public var offset: Double {
		switch self {
		case .none: 0
		case .small: 2
		case .large: 5
		}
	}
}

/// The look of a presentation object. A text block uses all of it, a line
/// no fill, shapes no text.
public struct ObjectStyle: Codable, Hashable, Sendable {
	/// The outline or the line itself; style `none` draws none, no colour
	/// is black.
	public var line: LineSpec
	public var arrows: ArrowPlacement
	public var fill: Fill
	public var shadow: ObjectShadow
	public var font: FontSpec
	public var bold: Bool
	public var italic: Bool
	public var underline: Bool
	public var strikethrough: Bool
	/// No colour is black.
	public var textColor: StyleColor?
	/// Left, centre or right; `smart` counts as left.
	public var alignment: CellAlignment

	public init(line: LineSpec = LineSpec(style: .thin), arrows: ArrowPlacement = .none, fill: Fill = .none, shadow: ObjectShadow = .none, font: FontSpec = .standard, bold: Bool = false, italic: Bool = false, underline: Bool = false, strikethrough: Bool = false, textColor: StyleColor? = nil, alignment: CellAlignment = .left) {
		self.line = line
		self.arrows = arrows
		self.fill = fill
		self.shadow = shadow
		self.font = font
		self.bold = bold
		self.italic = italic
		self.underline = underline
		self.strikethrough = strikethrough
		self.textColor = textColor
		self.alignment = alignment
	}

	/// Lines and shapes: a thin black line, no fill.
	public static func shape(font: FontSpec = .standard) -> ObjectStyle {
		ObjectStyle(font: font)
	}

	/// Text blocks, pictures and hotviews: no line, no fill.
	public static func plain(font: FontSpec = .standard) -> ObjectStyle {
		ObjectStyle(line: .none, font: font)
	}

	/// Length of an arrowhead along the line, which grows with its weight.
	public var arrowLength: Double {
		6 + 3 * max(line.style.width, 1)
	}
}

/// What part of a view a hotview shows.
public enum HotviewRegion: Codable, Hashable, Sendable {
	case wholeView
	/// The rectangle of cells between two corners, with their names.
	case cells(active: CellKey, corner: CellKey)
	/// Only the given items of one category, refined by items of others;
	/// all items of the remaining categories.
	case items(category: CategoryID, items: [ItemID], refinements: [ItemSelection.Refinement])
}

/// A live, read-only picture of a view.
public struct Hotview: Codable, Hashable, Sendable {
	public var worksheet: WorksheetID
	public var view: ViewID
	public var region: HotviewRegion

	public init(worksheet: WorksheetID, view: ViewID, region: HotviewRegion) {
		self.worksheet = worksheet
		self.view = view
		self.region = region
	}
}

/// What an object is.
public indirect enum ObjectKind: Codable, Hashable, Sendable {
	/// A line from the corner `start` of the frame to the opposite one.
	case line(start: Corner)
	case oval
	case rectangle
	case text(String)
	/// A picture: the data in the format named by `type` (a uniform type
	/// identifier such as `public.png`).
	case image(data: Data, type: String)
	case hotview(Hotview)
	case chart(Chart)
	/// Members drawn and moved as one object, bottom to top, with frames on
	/// the surface; the group's frame is their bounds.
	case group([PresentationObject])
}

public struct PresentationObject: Codable, Hashable, Sendable, Identifiable {
	public let id: ObjectID
	public var kind: ObjectKind
	public var frame: PageRect
	public var style: ObjectStyle

	public init(id: ObjectID = ObjectID(), kind: ObjectKind, frame: PageRect, style: ObjectStyle) {
		self.id = id
		self.kind = kind
		self.frame = frame
		self.style = style
	}

	/// A group of `members` (at least one), framed by their bounds.
	public static func group(_ members: [PresentationObject], id: ObjectID = ObjectID()) -> PresentationObject {
		let frame = members.dropFirst().reduce(members[0].frame) { $0.union($1.frame) }
		return PresentationObject(id: id, kind: .group(members), frame: frame, style: .plain())
	}

	/// The end points of a line.
	public var endPoints: (start: PagePoint, end: PagePoint)? {
		guard case .line(let start) = kind else {
			return nil
		}
		return (frame.corner(start), frame.corner(start.opposite))
	}

	public var members: [PresentationObject] {
		if case .group(let members) = kind {
			return members
		}
		return []
	}

	/// This object and, in a group, every object inside it.
	public var allObjects: [PresentationObject] {
		[self] + members.flatMap(\.allObjects)
	}

	public var isText: Bool {
		if case .text = kind {
			return true
		}
		return false
	}

	public var hotview: Hotview? {
		if case .hotview(let hotview) = kind {
			return hotview
		}
		return nil
	}

	public var chart: Chart? {
		if case .chart(let chart) = kind {
			return chart
		}
		return nil
	}

	/// The view a hotview or chart draws from.
	public var linkedView: (worksheet: WorksheetID, view: ViewID)? {
		switch kind {
		case .hotview(let hotview): (hotview.worksheet, hotview.view)
		case .chart(let chart): (chart.worksheet, chart.view)
		default: nil
		}
	}
}

/// Grid, pages and page size of a presentation.
public struct PresentationSettings: Codable, Hashable, Sendable {
	public static let gridRange = 1.0...72.0
	public static let pageRange = 1...10

	public var gridWidth: Double
	public var gridHeight: Double
	public var showGrid: Bool
	public var alignToGrid: Bool
	public var horizontalPages: Int
	public var verticalPages: Int
	public var showPageBreaks: Bool
	/// The printable area of one page in points: the paper of the page
	/// setup without its margins.
	public var pageWidth: Double
	public var pageHeight: Double
	/// How the presentation is printed.
	public var pageSetup: PageSetup

	/// A letter page in portrait with half-inch margins.
	public static let letter = PageSize(width: 612, height: 792)

	public init(gridWidth: Double = 6, gridHeight: Double = 6, showGrid: Bool = false, alignToGrid: Bool = false, horizontalPages: Int = 1, verticalPages: Int = 1, showPageBreaks: Bool = true, paper: PageSize = PresentationSettings.letter) {
		self.gridWidth = gridWidth
		self.gridHeight = gridHeight
		self.showGrid = showGrid
		self.alignToGrid = alignToGrid
		self.horizontalPages = horizontalPages
		self.verticalPages = verticalPages
		self.showPageBreaks = showPageBreaks
		pageSetup = PageSetup(paper: paper, margins: .presentation)
		pageWidth = 0
		pageHeight = 0
		setPageSetup(pageSetup, fallback: paper)
	}

	/// Sets the page setup and the page size following from it; objects
	/// keep their coordinates.
	public mutating func setPageSetup(_ setup: PageSetup, fallback: PageSize) {
		pageSetup = setup
		let printable = setup.printableSize(fallback: fallback)
		pageWidth = max(printable.width, 72)
		pageHeight = max(printable.height, 72)
	}

	private enum CodingKeys: String, CodingKey {
		case gridWidth, gridHeight, showGrid, alignToGrid, horizontalPages, verticalPages, showPageBreaks, pageWidth, pageHeight, pageSetup
	}

	private struct StoredPageSetup: Decodable {
		var setup: PageSetup

		init(from decoder: any Decoder) throws {
			setup = try PageSetup(from: decoder, defaults: .presentation)
		}
	}

	private struct WrittenPageSetup: Encodable {
		var setup: PageSetup

		func encode(to encoder: any Encoder) throws {
			try setup.encode(to: encoder, defaults: .presentation)
		}
	}

	public init(from decoder: any Decoder) throws {
		let container = try decoder.container(keyedBy: CodingKeys.self)
		gridWidth = try container.decode(Double.self, forKey: .gridWidth)
		gridHeight = try container.decode(Double.self, forKey: .gridHeight)
		showGrid = try container.decode(Bool.self, forKey: .showGrid)
		alignToGrid = try container.decode(Bool.self, forKey: .alignToGrid)
		horizontalPages = try container.decode(Int.self, forKey: .horizontalPages)
		verticalPages = try container.decode(Int.self, forKey: .verticalPages)
		showPageBreaks = try container.decode(Bool.self, forKey: .showPageBreaks)
		pageWidth = try container.decode(Double.self, forKey: .pageWidth)
		pageHeight = try container.decode(Double.self, forKey: .pageHeight)
		// Files written before printing keep their page: the paper is the
		// page with the default margins around it.
		pageSetup = try container.decodeIfPresent(StoredPageSetup.self, forKey: .pageSetup)?.setup
			?? PageSetup(paper: PageSize(width: pageWidth + 2 * PageSize.margin, height: pageHeight + 2 * PageSize.margin), margins: .presentation)
	}

	public func encode(to encoder: any Encoder) throws {
		var container = encoder.container(keyedBy: CodingKeys.self)
		try container.encode(gridWidth, forKey: .gridWidth)
		try container.encode(gridHeight, forKey: .gridHeight)
		try container.encode(showGrid, forKey: .showGrid)
		try container.encode(alignToGrid, forKey: .alignToGrid)
		try container.encode(horizontalPages, forKey: .horizontalPages)
		try container.encode(verticalPages, forKey: .verticalPages)
		try container.encode(showPageBreaks, forKey: .showPageBreaks)
		try container.encode(pageWidth, forKey: .pageWidth)
		try container.encode(pageHeight, forKey: .pageHeight)
		try container.encode(WrittenPageSetup(setup: pageSetup), forKey: .pageSetup)
	}

	/// The pages together.
	public var pagesRect: PageRect {
		PageRect(x: 0, y: 0, width: pageWidth * Double(horizontalPages), height: pageHeight * Double(verticalPages))
	}

	/// The node of the grid nearest to `point`.
	public func snapped(_ point: PagePoint) -> PagePoint {
		PagePoint(x: (point.x / gridWidth).rounded() * gridWidth, y: (point.y / gridHeight).rounded() * gridHeight)
	}
}

/// Paper size in points.
public struct PageSize: Hashable, Sendable {
	/// Half an inch on every side.
	public static let margin = 36.0

	public var width: Double
	public var height: Double

	/// Portrait: the longer side is the height.
	public init(width: Double, height: Double) {
		self.width = min(width, height)
		self.height = max(width, height)
	}
}

/// A part of the model holding drawn objects, pictures and hotviews.
public struct Presentation: Codable, Hashable, Sendable, Identifiable {
	public let id: PresentationID
	public var name: String
	/// Bottom to top.
	public var objects: [PresentationObject]
	public var settings: PresentationSettings
	public var note: String

	public init(id: PresentationID = PresentationID(), name: String, objects: [PresentationObject] = [], settings: PresentationSettings = PresentationSettings(), note: String = "") {
		self.id = id
		self.name = name
		self.objects = objects
		self.settings = settings
		self.note = note
	}

	private enum CodingKeys: String, CodingKey {
		case id, name, objects, settings, note
	}

	public init(from decoder: any Decoder) throws {
		let container = try decoder.container(keyedBy: CodingKeys.self)
		id = try container.decode(PresentationID.self, forKey: .id)
		name = try container.decode(String.self, forKey: .name)
		objects = try container.decode([PresentationObject].self, forKey: .objects)
		settings = try container.decode(PresentationSettings.self, forKey: .settings)
		note = try container.decodeIfPresent(String.self, forKey: .note) ?? ""
	}

	public func encode(to encoder: any Encoder) throws {
		var container = encoder.container(keyedBy: CodingKeys.self)
		try container.encode(id, forKey: .id)
		try container.encode(name, forKey: .name)
		try container.encode(objects, forKey: .objects)
		try container.encode(settings, forKey: .settings)
		if !note.isEmpty {
			try container.encode(note, forKey: .note)
		}
	}

	/// The surface drawn: the pages, grown to objects lying outside them.
	public var surface: PageRect {
		objects.reduce(settings.pagesRect) { $0.union($1.frame) }
	}

	public func object(_ id: ObjectID) -> PresentationObject? {
		objects.first { $0.id == id }
	}

	/// Hotviews anywhere in the presentation, also inside groups.
	public var hotviews: [Hotview] {
		objects.flatMap(\.allObjects).compactMap(\.hotview)
	}

	/// Charts anywhere in the presentation, also inside groups.
	public var charts: [Chart] {
		objects.flatMap(\.allObjects).compactMap(\.chart)
	}
}
