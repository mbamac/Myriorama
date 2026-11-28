// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import MyrioramaCore
import MyrioramaDrawing
import SwiftUI

/// Formula Overlap: the formulas sharing cells with the selected one, in
/// priority order. Dragging the selected formula's handle down raises its
/// priority, up lowers it.
struct FormulaOverlapPopover: View {
	let session: WorksheetSession
	let formula: FormulaID
	@State private var dragOffset: CGFloat = 0

	private static let rowHeight: CGFloat = 26

	var body: some View {
		let entries = session.overlapGroup(of: formula)
		let own = entries.firstIndex { $0.formula.id == formula } ?? 0
		let overlap = session.calculation.overlaps[formula] ?? FormulaOverlap(overlaps: [], overlappedBy: [])
		VStack(alignment: .leading, spacing: 0) {
			ForEach(Array(entries.enumerated()), id: \.element.formula.id) { position, entry in
				let selected = entry.formula.id == formula
				HStack(spacing: 8) {
					if selected {
						Image(systemName: "line.3.horizontal")
							.foregroundStyle(.secondary)
							.accessibilityLabel(Text(Strings.overlapHandle))
					} else {
						Color.clear
							.frame(width: 16, height: 1)
					}
					Text(Strings.overlapEntry(entry.index + 1, entry.formula.text))
						.lineLimit(1)
						.truncationMode(.tail)
					Spacer(minLength: 12)
					if !selected {
						Text(overlap.overlaps.contains(entry.formula.id) ? Strings.overlapsThese : Strings.overlappedByThese)
							.font(.caption)
							.foregroundStyle(.secondary)
					}
				}
				.font(GridMetrics.font)
				.padding(.horizontal, 10)
				.frame(height: Self.rowHeight)
				.background(selected ? GridStyle.selectionFill(emphasized: true) : .clear)
				.offset(y: selected ? dragOffset : 0)
				.zIndex(selected ? 1 : 0)
				.gesture(DragGesture().onChanged { drag in
					dragOffset = drag.translation.height
				}.onEnded { drag in
					let steps = Int((drag.translation.height / Self.rowHeight).rounded())
					dragOffset = 0
					move(within: entries, from: own, to: own + steps)
				}, including: selected ? .all : .subviews)
				.accessibilityElement(children: .combine)
				.accessibilityIdentifier("overlapEntry:\(position + 1)")
				.accessibilityActions {
					if selected {
						Button {
							move(within: entries, from: own, to: own - 1)
						} label: {
							Text(Strings.moveUp)
						}
						Button {
							move(within: entries, from: own, to: own + 1)
						} label: {
							Text(Strings.moveDown)
						}
					}
				}
			}
		}
		.padding(.vertical, 8)
		.frame(minWidth: 320)
	}

	/// Moves the formula to the place of another member of the overlap in
	/// the whole formula list.
	private func move(within entries: [(index: Int, formula: Formula)], from: Int, to: Int) {
		let target = min(max(to, 0), entries.count - 1)
		guard target != from else {
			return
		}
		session.moveFormula(formula, to: entries[target].index)
	}
}

/// The status bar button for the selected formula when it overlaps others.
struct FormulaOverlapButton: View {
	@Bindable var session: WorksheetSession

	var body: some View {
		Button {
			session.formulaOverlapShown = true
		} label: {
			Text(Strings.formulaOverlapButton)
		}
		.controlSize(.small)
		.help(Text(Strings.formulaOverlapHelp))
		.accessibilityIdentifier("formulaOverlap")
		.popover(isPresented: $session.formulaOverlapShown, arrowEdge: .top) {
			if let id = session.overlappingFormula {
				FormulaOverlapPopover(session: session, formula: id)
			}
		}
	}
}

/// `Calc`: recalculates; stands out while results are out of date.
struct CalcButton: View {
	let session: WorksheetSession

	var body: some View {
		let stale = session.resultsAreStale
		Button {
			session.recalculate()
		} label: {
			Text(Strings.calc)
		}
		.buttonStyle(.bordered)
		.controlSize(.small)
		.tint(stale ? Color.accentColor : nil)
		.help(Text(stale ? Strings.calcStale : Strings.recalculate))
		.accessibilityValue(stale ? Text(Strings.calcStale) : Text(verbatim: ""))
		.accessibilityIdentifier("calc")
	}
}
