// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation

/// A handle of a selected object: eight around a frame, two on a line.
public enum ObjectHandle: Hashable, Sendable {
	case corner(Corner)
	case top
	case bottom
	case left
	case right
	case start
	case end
}

/// The kinds of objects drawn with a tool.
public enum DrawnKind: String, CaseIterable, Sendable {
	case line
	case oval
	case rectangle
	case text

	/// Size of an object made by a click without dragging.
	public var defaultSize: (width: Double, height: Double) {
		switch self {
		case .line: (72, 0)
		case .oval, .rectangle: (72, 72)
		case .text: (144, 36)
		}
	}
}

extension PresentationObject {
	/// How far from a line a click still hits it.
	public static let lineTolerance = 4.0
	/// The smallest width and height of a frame.
	public static let minimumSize = 1.0

	/// Whether a click at `point` hits the object: its frame, or near the
	/// line for a line.
	public func hits(_ point: PagePoint) -> Bool {
		guard let (start, end) = endPoints else {
			return frame.contains(point, tolerance: 1)
		}
		return Self.distance(from: point, toSegment: start, end) <= Self.lineTolerance + style.line.style.width / 2
	}

	static func distance(from point: PagePoint, toSegment a: PagePoint, _ b: PagePoint) -> Double {
		let dx = b.x - a.x
		let dy = b.y - a.y
		let length = dx * dx + dy * dy
		guard length > 0 else {
			return point.distance(to: a)
		}
		let t = min(max(((point.x - a.x) * dx + (point.y - a.y) * dy) / length, 0), 1)
		return point.distance(to: PagePoint(x: a.x + t * dx, y: a.y + t * dy))
	}

	/// The object moved; members of a group move with it.
	public func moved(dx: Double, dy: Double) -> PresentationObject {
		var object = self
		object.frame = frame.offsetBy(dx: dx, dy: dy)
		if case .group(let members) = kind {
			object.kind = .group(members.map { $0.moved(dx: dx, dy: dy) })
		}
		return object
	}

	/// The object in a new frame; members of a group are scaled with it.
	public func reframed(_ newFrame: PageRect) -> PresentationObject {
		var object = self
		let old = frame
		object.frame = newFrame
		if case .group(let members) = kind {
			let sx = old.width > 0 ? newFrame.width / old.width : 1
			let sy = old.height > 0 ? newFrame.height / old.height : 1
			object.kind = .group(members.map { member in
				member.reframed(PageRect(
					x: newFrame.x + (member.frame.x - old.x) * sx,
					y: newFrame.y + (member.frame.y - old.y) * sy,
					width: member.frame.width * sx,
					height: member.frame.height * sy
				))
			})
		}
		return object
	}

	/// A copy with new identifiers, also of the members of a group.
	public func withNewIdentifiers() -> PresentationObject {
		var kind = kind
		if case .group(let members) = kind {
			kind = .group(members.map { $0.withNewIdentifiers() })
		}
		return PresentationObject(kind: kind, frame: frame, style: style)
	}

	/// The style changed; in a group, the styles of its members.
	public func restyled(_ change: (inout ObjectStyle) -> Void) -> PresentationObject {
		var object = self
		if case .group(let members) = kind {
			object.kind = .group(members.map { $0.restyled(change) })
		} else {
			change(&object.style)
		}
		return object
	}

	/// The object whose style a group shows: its first member, inside
	/// nested groups too.
	public var styleSource: PresentationObject {
		members.first?.styleSource ?? self
	}

	/// Every object that is not a group, inside groups too.
	public var leaves: [PresentationObject] {
		members.isEmpty ? [self] : members.flatMap(\.leaves)
	}

	/// The object with hotviews and charts replaced by pictures where
	/// `picture` gives one; `nil` when nothing was replaced.
	public func replacingLinkedObjects(_ picture: (PresentationObject) -> (data: Data, type: String)?) -> PresentationObject? {
		switch kind {
		case .hotview, .chart:
			guard let image = picture(self) else {
				return nil
			}
			var object = self
			object.kind = .image(data: image.data, type: image.type)
			return object
		case .group(let members):
			let replaced = members.map { $0.replacingLinkedObjects(picture) }
			guard replaced.contains(where: { $0 != nil }) else {
				return nil
			}
			var object = self
			object.kind = .group(zip(members, replaced).map { $1 ?? $0 })
			return object
		default:
			return nil
		}
	}
}

/// Drawing and resizing on the surface.
public enum ObjectGeometry {
	/// The frame (and for a line, its starting corner) drawn from `start` to
	/// `end`. Constrained: a line horizontal, vertical or at 45°; a shape a
	/// circle or square.
	public static func drawn(_ kind: DrawnKind, from start: PagePoint, to end: PagePoint, constrained: Bool) -> (frame: PageRect, start: Corner) {
		var end = end
		if constrained {
			end = kind == .line ? angleConstrained(end, from: start) : squareConstrained(end, from: start)
		}
		return (PageRect(start, end), Corner.of(start, from: end))
	}

	/// The frame of an object made by a click at `point`.
	public static func clicked(_ kind: DrawnKind, at point: PagePoint) -> PageRect {
		let size = kind.defaultSize
		return PageRect(x: point.x, y: point.y, width: size.width, height: size.height)
	}

	/// `point` moved onto the nearest line from `origin` at a multiple of 45°.
	public static func angleConstrained(_ point: PagePoint, from origin: PagePoint) -> PagePoint {
		let dx = point.x - origin.x
		let dy = point.y - origin.y
		let length = hypot(dx, dy)
		let angle = (atan2(dy, dx) / (.pi / 4)).rounded() * (.pi / 4)
		// Exact zeros keep horizontal and vertical lines exact.
		let cx = abs(cos(angle)) < 1e-9 ? 0 : cos(angle)
		let sy = abs(sin(angle)) < 1e-9 ? 0 : sin(angle)
		return PagePoint(x: origin.x + length * cx, y: origin.y + length * sy)
	}

	/// `point` moved so the rectangle from `origin` is a square.
	public static func squareConstrained(_ point: PagePoint, from origin: PagePoint) -> PagePoint {
		let dx = point.x - origin.x
		let dy = point.y - origin.y
		let side = max(abs(dx), abs(dy))
		return PagePoint(x: origin.x + (dx < 0 ? -side : side), y: origin.y + (dy < 0 ? -side : side))
	}

	/// A movement along the axis of the larger offset only.
	public static func axisConstrained(dx: Double, dy: Double) -> (dx: Double, dy: Double) {
		abs(dx) >= abs(dy) ? (dx, 0) : (0, dy)
	}

	/// The object with `handle` dragged to `point`. Dragging past the
	/// opposite edge turns the object over; `keepAspect` keeps the
	/// proportions of the frame at a corner, and the angle steps of a line.
	public static func resized(_ object: PresentationObject, handle: ObjectHandle, to point: PagePoint, keepAspect: Bool) -> PresentationObject {
		let frame = object.frame
		if let (start, end) = object.endPoints {
			var start = start
			var end = end
			switch handle {
			case .start:
				start = keepAspect ? angleConstrained(point, from: end) : point
			case .end:
				end = keepAspect ? angleConstrained(point, from: start) : point
			default:
				return object
			}
			var line = object
			line.frame = PageRect(start, end)
			line.kind = .line(start: Corner.of(start, from: end))
			return line
		}
		var rect: PageRect
		switch handle {
		case .corner(let corner):
			let anchor = frame.corner(corner.opposite)
			var target = point
			if keepAspect, frame.width > 0, frame.height > 0 {
				let scale = max(abs(point.x - anchor.x) / frame.width, abs(point.y - anchor.y) / frame.height)
				let towardsX: Double = point.x < anchor.x ? -1 : 1
				let towardsY: Double = point.y < anchor.y ? -1 : 1
				target = PagePoint(x: anchor.x + towardsX * frame.width * scale, y: anchor.y + towardsY * frame.height * scale)
			}
			rect = PageRect(anchor, target)
		case .top:
			rect = PageRect(PagePoint(x: frame.minX, y: point.y), PagePoint(x: frame.maxX, y: frame.maxY))
		case .bottom:
			rect = PageRect(PagePoint(x: frame.minX, y: frame.minY), PagePoint(x: frame.maxX, y: point.y))
		case .left:
			rect = PageRect(PagePoint(x: point.x, y: frame.minY), PagePoint(x: frame.maxX, y: frame.maxY))
		case .right:
			rect = PageRect(PagePoint(x: frame.minX, y: frame.minY), PagePoint(x: point.x, y: frame.maxY))
		case .start, .end:
			return object
		}
		rect.width = max(rect.width, PresentationObject.minimumSize)
		rect.height = max(rect.height, PresentationObject.minimumSize)
		return object.reframed(rect)
	}

	/// Where a handle stands on the object.
	public static func position(of handle: ObjectHandle, on object: PresentationObject) -> PagePoint {
		let frame = object.frame
		switch handle {
		case .corner(let corner): return frame.corner(corner)
		case .top: return PagePoint(x: frame.midX, y: frame.minY)
		case .bottom: return PagePoint(x: frame.midX, y: frame.maxY)
		case .left: return PagePoint(x: frame.minX, y: frame.midY)
		case .right: return PagePoint(x: frame.maxX, y: frame.midY)
		case .start: return object.endPoints?.start ?? frame.corner(.topLeft)
		case .end: return object.endPoints?.end ?? frame.corner(.bottomRight)
		}
	}

	/// The handles an object has.
	public static func handles(of object: PresentationObject) -> [ObjectHandle] {
		if object.endPoints != nil {
			return [.start, .end]
		}
		return Corner.allCases.map { .corner($0) } + [.top, .bottom, .left, .right]
	}
}

extension Presentation {
	/// The top-level object a click at `point` hits, the topmost first.
	public func object(at point: PagePoint) -> ObjectID? {
		objects.last { $0.hits(point) }?.id
	}

	/// Top-level objects lying wholly inside `rect`.
	public func objects(within rect: PageRect) -> [ObjectID] {
		objects.filter { rect.contains($0.frame) }.map(\.id)
	}

	/// The objects with those of `ids` moved; `nil` when nothing moves.
	public func moving(_ ids: Set<ObjectID>, dx: Double, dy: Double) -> [PresentationObject]? {
		guard dx != 0 || dy != 0, objects.contains(where: { ids.contains($0.id) }) else {
			return nil
		}
		return objects.map { ids.contains($0.id) ? $0.moved(dx: dx, dy: dy) : $0 }
	}

	/// The objects with one of them replaced; `nil` when it is unchanged.
	public func replacing(_ object: PresentationObject) -> [PresentationObject]? {
		guard let index = objects.firstIndex(where: { $0.id == object.id }), objects[index] != object else {
			return nil
		}
		var list = objects
		list[index] = object
		return list
	}

	/// The objects with `added` on top.
	public func adding(_ added: [PresentationObject]) -> [PresentationObject] {
		objects + added
	}

	public func deleting(_ ids: Set<ObjectID>) -> [PresentationObject]? {
		let list = objects.filter { !ids.contains($0.id) }
		return list.count == objects.count ? nil : list
	}

	/// The selected objects above the others, in their own order.
	public func bringingToFront(_ ids: Set<ObjectID>) -> [PresentationObject]? {
		let list = objects.filter { !ids.contains($0.id) } + objects.filter { ids.contains($0.id) }
		return list == objects ? nil : list
	}

	/// The selected objects below the others, in their own order.
	public func sendingToBack(_ ids: Set<ObjectID>) -> [PresentationObject]? {
		let list = objects.filter { ids.contains($0.id) } + objects.filter { !ids.contains($0.id) }
		return list == objects ? nil : list
	}

	/// The selected objects (at least two) as one group standing where the
	/// topmost of them stood.
	public func grouping(_ ids: Set<ObjectID>) -> (objects: [PresentationObject], group: ObjectID)? {
		let members = objects.filter { ids.contains($0.id) }
		guard members.count >= 2, let top = objects.lastIndex(where: { ids.contains($0.id) }) else {
			return nil
		}
		let group = PresentationObject.group(members)
		var list: [PresentationObject] = []
		for (index, object) in objects.enumerated() {
			if index == top {
				list.append(group)
			} else if !ids.contains(object.id) {
				list.append(object)
			}
		}
		return (list, group.id)
	}

	/// The selected groups split one level: their members stand where the
	/// group stood, in their order.
	public func ungrouping(_ ids: Set<ObjectID>) -> (objects: [PresentationObject], members: [ObjectID])? {
		var list: [PresentationObject] = []
		var members: [ObjectID] = []
		for object in objects {
			if ids.contains(object.id), case .group(let inner) = object.kind {
				list += inner
				members += inner.map(\.id)
			} else {
				list.append(object)
			}
		}
		return members.isEmpty ? nil : (list, members)
	}

	/// The objects with the style of those of `ids` changed; `nil` when
	/// nothing changes.
	public func restyling(_ ids: Set<ObjectID>, _ change: (inout ObjectStyle) -> Void) -> [PresentationObject]? {
		let list = objects.map { ids.contains($0.id) ? $0.restyled(change) : $0 }
		return list == objects ? nil : list
	}

	/// The objects with hotviews and charts replaced by pictures where
	/// `picture` gives one; `nil` when none is replaced.
	public func replacingLinkedObjects(_ picture: (PresentationObject) -> (data: Data, type: String)?) -> [PresentationObject]? {
		let replaced = objects.map { $0.replacingLinkedObjects(picture) }
		guard replaced.contains(where: { $0 != nil }) else {
			return nil
		}
		return zip(objects, replaced).map { $1 ?? $0 }
	}

	/// Where a new hotview or picture goes: near the top left corner of the
	/// first page, moved down and right while an object already stands
	/// there with the same size.
	public func placement(width: Double, height: Double) -> PageRect {
		var rect = PageRect(x: 24, y: 24, width: width, height: height)
		while objects.contains(where: { $0.frame == rect }) {
			rect = rect.offsetBy(dx: 12, dy: 12)
		}
		return rect
	}

	/// A size fitting on one page, with the proportions of `width` × `height`.
	public func fitted(width: Double, height: Double) -> (width: Double, height: Double) {
		let scale = min(1, settings.pageWidth / max(width, 1), settings.pageHeight / max(height, 1))
		return (max(width * scale, PresentationObject.minimumSize), max(height * scale, PresentationObject.minimumSize))
	}
}

extension Model {
	/// Whether a worksheet or presentation other than `except` has `name`.
	public func partNameTaken(_ name: String, except: UUID? = nil) -> Bool {
		worksheets.contains { $0.id.uuid != except && Names.same($0.name, name) }
			|| presentations.contains { $0.id.uuid != except && Names.same($0.name, name) }
	}

	/// The name of a new presentation: `Presentation<n>` with the smallest
	/// free number.
	public var addedPresentationName: String {
		var number = 1
		while partNameTaken(Names.defaultPresentationName(number: number)) {
			number += 1
		}
		return Names.defaultPresentationName(number: number)
	}

	public func presentation(_ id: PresentationID) -> Presentation? {
		presentations.first { $0.id == id }
	}

	public func presentationIndex(_ id: PresentationID) -> Int? {
		presentations.firstIndex { $0.id == id }
	}

	/// `Create > Presentation`: an empty one after the others.
	public func addPresentation(paper: PageSize = PresentationSettings.letter) -> (edit: ModelEdit, presentation: PresentationID) {
		let presentation = Presentation(name: addedPresentationName, settings: PresentationSettings(paper: paper))
		return (.insertPresentation(presentation, index: presentations.count), presentation.id)
	}

	/// Renames a presentation; part names are unique in the model. `nil`
	/// when the name does not change.
	public func renamePresentation(_ id: PresentationID, to raw: String) throws(NameError) -> ModelEdit? {
		let name = try Names.normalized(raw)
		guard let presentation = presentation(id), presentation.name != name else {
			return nil
		}
		if partNameTaken(name, except: id.uuid) {
			throw .inUse(name)
		}
		return .renamePresentation(id, name)
	}

	/// Presentations with hotviews and charts of `view` (any view of the
	/// worksheet when `nil`), with those objects replaced by `picture`, as
	/// edits.
	public func replacingLinkedObjects(of worksheet: WorksheetID, view: ViewID?, picture: (PresentationObject) -> (data: Data, type: String)?) -> [ModelEdit] {
		presentations.compactMap { presentation in
			presentation.replacingLinkedObjects { object in
				guard let linked = object.linkedView, linked.worksheet == worksheet, view == nil || linked.view == view else {
					return nil
				}
				return picture(object)
			}.map { .setObjects(presentation.id, $0) }
		}
	}
}

extension Names {
	public static func defaultPresentationName(number: Int) -> String {
		"Presentation\(number)"
	}
}
