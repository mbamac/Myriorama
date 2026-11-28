// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import MyrioramaCore
import MyrioramaDrawing
import SwiftUI

/// A tile being dragged to another place.
struct TileDrag: Equatable {
	var category: CategoryID
	/// Pointer position in the data pane.
	var location: CGPoint
}

/// Where a dragged tile would land, and where the drop indicator goes.
struct TileDropTarget: Equatable {
	var area: Arrangement.Area
	var index: Int
	var indicator: CGRect
}

/// Frames of the tile strips and tiles in data pane coordinates, gathered
/// for finding where a dragged tile lands.
@Observable
final class TileGeometry {
	var strips: [Arrangement.Area: CGRect] = [:]
	var tiles: [CategoryID: CGRect] = [:]

	/// The drop place under `location`: the area whose strip contains it,
	/// before the first tile whose middle lies right of it. A full area that
	/// the tile does not come from takes no drop.
	func target(at location: CGPoint, dragging category: CategoryID, arrangement: Arrangement) -> TileDropTarget? {
		guard let (area, strip) = strips.first(where: { $0.value.insetBy(dx: 0, dy: -6).contains(location) }) else {
			return nil
		}
		let categories = arrangement[area]
		if !categories.contains(category), categories.count >= Limits.categoriesPerArea {
			return nil
		}
		let frames = categories.map { tiles[$0] ?? .zero }
		let index = frames.firstIndex { $0.midX > location.x } ?? categories.count
		let x: CGFloat
		if frames.isEmpty {
			x = strip.minX + 4
		} else if index < frames.count {
			x = frames[index].minX - 2
		} else {
			x = frames[frames.count - 1].maxX + 2
		}
		return TileDropTarget(area: area, index: index, indicator: CGRect(x: x - 1, y: strip.minY + 3, width: 2, height: strip.height - 6))
	}
}

/// Category tiles of one area of the view; in the page area each tile has
/// the menu of its items and buttons for the previous and next page.
struct TileStrip: View {
	nonisolated static let coordinateSpace = "dataPane"

	let area: Arrangement.Area
	let worksheet: Worksheet
	let categories: [CategoryID]
	let layout: ViewLayout
	@Bindable var session: WorksheetSession
	let geometry: TileGeometry
	@Binding var drag: TileDrag?
	let onDrop: (CategoryID, CGPoint) -> Void
	let onFocusGrid: () -> Void
	/// Least width of the strip, so an empty area still takes drops.
	var minWidth: CGFloat = 0
	@GestureState private var tileDragging = false
	@Environment(\.selectionEmphasized) private var emphasized

	var body: some View {
		// The stretched background measures the strip for dropping; the tiles
		// sit in a plain stack beside it. Inside a stretched frame each tile
		// got the frame of the whole strip in accessibility.
		ZStack(alignment: .leading) {
			Color.clear
				.frame(maxWidth: .infinity, maxHeight: .infinity)
				.onGeometryChange(for: CGRect.self) { proxy in
					proxy.frame(in: .named(Self.coordinateSpace))
				} action: { frame in
					geometry.strips[area] = frame
				}
				.accessibilityHidden(true)
			HStack(spacing: 4) {
				ForEach(categories, id: \.self) { id in
					tile(id)
					if area == .pages {
						pageControls(id)
					}
				}
			}
			.padding(.horizontal, 4)
		}
		.frame(minWidth: minWidth, alignment: .leading)
		// A drag the system cancels never ends; the dragged tile comes back.
		.onChange(of: tileDragging) { _, dragging in
			if !dragging {
				drag = nil
			}
		}
	}

	@ViewBuilder
	private func tile(_ id: CategoryID) -> some View {
		let name = worksheet.category(id)?.name ?? ""
		let selected = session.selectedCategory == id
		let editing = session.editor?.target == .category(id)
		Group {
			if editing {
				CellEditor(session: session)
					.frame(width: max(96, CGFloat(name.count) * GridMetrics.fontSize * 0.7))
			} else {
				Text(verbatim: name)
					.font(GridMetrics.font)
					.lineLimit(1)
					.padding(.horizontal, GridMetrics.tilePadding)
			}
		}
		.padding(.vertical, 2)
		.background(selected ? GridStyle.selectionFill(emphasized: emphasized) : GridStyle.tileFill, in: RoundedRectangle(cornerRadius: 4))
		.overlay {
			// The editor draws its own frame; a second one around it would
			// double the line.
			if selected, !editing {
				RoundedRectangle(cornerRadius: 4).stroke(GridStyle.selectionBorder(emphasized: emphasized), lineWidth: 2)
			}
		}
		// While its name is edited the tile exposes the text field inside it.
		.accessibilityElement(children: editing ? .contain : .ignore)
		.accessibilityLabel(Text(Strings.categoryTile(name)))
		.accessibilityAddTraits(editing ? [] : selected ? [.isButton, .isSelected] : .isButton)
		.accessibilityIdentifier("tile:" + name)
		.accessibilityAction {
			session.clickTile(id)
			onFocusGrid()
		}
		.accessibilityAction(named: Text(Strings.rename)) {
			session.clickTile(id)
			session.beginEditing(selectingAll: true)
		}
		.accessibilityActions {
			ForEach(Arrangement.Area.allCases, id: \.self) { target in
				if session.canMoveCategory(id, to: target) {
					Button {
						session.moveCategory(id, to: target)
					} label: {
						Text(Strings.moveTo(target))
					}
				}
			}
			if session.canMoveCategory(id, later: false) {
				Button {
					session.moveCategory(id, later: false)
				} label: {
					Text(Strings.moveEarlier)
				}
			}
			if session.canMoveCategory(id, later: true) {
				Button {
					session.moveCategory(id, later: true)
				} label: {
					Text(Strings.moveLater)
				}
			}
		}
		.opacity(drag?.category == id ? 0.4 : 1)
		.onGeometryChange(for: CGRect.self) { proxy in
			proxy.frame(in: .named(Self.coordinateSpace))
		} action: { frame in
			geometry.tiles[id] = frame
		}
		.gesture(TapGesture(count: 2).onEnded {
			session.clickTile(id)
			session.beginEditing()
		})
		.simultaneousGesture(TapGesture(count: 1).onEnded {
			session.clickTile(id)
			onFocusGrid()
		})
		.simultaneousGesture(DragGesture(minimumDistance: 4, coordinateSpace: .named(Self.coordinateSpace)).updating($tileDragging) { _, dragging, _ in
			dragging = true
		}.onChanged { value in
			drag = TileDrag(category: id, location: value.location)
		}.onEnded { value in
			drag = nil
			onDrop(id, value.location)
		})
		.pointerStyle(editing ? nil : drag?.category == id ? .grabActive : .grabIdle)
		.contextMenu {
			TileMenu(category: id, session: session)
		}
	}

	@ViewBuilder
	private func pageControls(_ id: CategoryID) -> some View {
		let category = worksheet.category(id)!
		let level = layout.pageCategories.firstIndex(of: id) ?? 0
		let current = layout.pages.indices.contains(level) ? layout.pages[level] : category.items[0].id
		// Hidden pages are not offered.
		let choices = layout.pageChoices.indices.contains(level) ? layout.pageChoices[level] : category.items.map(\.id)
		let index = choices.firstIndex(of: current) ?? 0
		if session.viewSettings.pageItemNames {
			Picker(selection: Binding(get: { current }, set: { session.showPage($0, of: id) })) {
				ForEach(choices, id: \.self) { item in
					Text(verbatim: category.item(item)?.name ?? "").tag(item)
				}
			} label: {
				Text(Strings.pageMenu(category.name))
			}
			.pickerStyle(.menu)
			.labelsHidden()
			.fixedSize()
			.controlSize(.small)
			.accessibilityIdentifier("page:" + category.name)
		}
		Button {
			session.stepPage(forward: false, of: id)
		} label: {
			Image(systemName: "chevron.left")
				.accessibilityLabel(Text(Strings.previousPage(category.name)))
		}
		.buttonStyle(.borderless)
		.controlSize(.small)
		.disabled(index == 0)
		.accessibilityIdentifier("previousPage:" + category.name)
		Button {
			session.stepPage(forward: true, of: id)
		} label: {
			Image(systemName: "chevron.right")
				.accessibilityLabel(Text(Strings.nextPage(category.name)))
		}
		.buttonStyle(.borderless)
		.controlSize(.small)
		.disabled(index + 1 >= choices.count)
		.accessibilityIdentifier("nextPage:" + category.name)
	}
}

/// Commands of a category tile, for its context menu.
struct TileMenu: View {
	let category: CategoryID
	let session: WorksheetSession

	var body: some View {
		Button {
			session.clickTile(category)
			session.addCategory()
		} label: {
			Text(Strings.addCategory)
		}
		Button {
			session.clickTile(category)
			session.beginEditing(selectingAll: true)
		} label: {
			Text(Strings.rename)
		}
		Button {
			session.clickTile(category)
			session.deleteSelection()
		} label: {
			Text(Strings.deleteCategory)
		}
		Divider()
		ForEach(Arrangement.Area.allCases, id: \.self) { area in
			Button {
				session.moveCategory(category, to: area)
			} label: {
				Text(Strings.moveTo(area))
			}
			.disabled(!session.canMoveCategory(category, to: area))
		}
		Button {
			session.moveCategory(category, later: false)
		} label: {
			Text(Strings.moveEarlier)
		}
		.disabled(!session.canMoveCategory(category, later: false))
		Button {
			session.moveCategory(category, later: true)
		} label: {
			Text(Strings.moveLater)
		}
		.disabled(!session.canMoveCategory(category, later: true))
	}
}
