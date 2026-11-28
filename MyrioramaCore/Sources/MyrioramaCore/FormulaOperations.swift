// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation

extension Worksheet {
	/// The formula list with `text` on line `index`, keeping one empty line
	/// at the end.
	public func formulasSettingText(_ text: String, at index: Int) -> [Formula] {
		var list = formulas
		if index < list.count {
			list[index].text = text
		} else {
			list.append(Formula(text: text))
		}
		return Self.withEmptyLastLine(list)
	}

	/// The formula list with an empty line inserted at `index`.
	public func formulasInsertingLine(at index: Int) -> [Formula] {
		var list = formulas
		list.insert(Formula(text: ""), at: min(index, list.count))
		return Self.withEmptyLastLine(list)
	}

	/// The formula list without the lines `ids`.
	public func formulasRemoving(_ ids: Set<FormulaID>) -> [Formula] {
		Self.withEmptyLastLine(formulas.filter { !ids.contains($0.id) })
	}

	/// The last line is always empty, as the place for a new formula.
	static func withEmptyLastLine(_ list: [Formula]) -> [Formula] {
		var list = list
		if list.last.map({ !$0.text.isEmpty }) ?? true {
			list.append(Formula(text: ""))
		}
		return list
	}

	// MARK: - Reference text of a selection

	/// Text naming the selected cells, items or category in a formula, or
	/// `nil` when nothing is selected.
	public func referenceText(for selection: Selection) -> String? {
		switch selection {
		case .cells(let active, let corner):
			let first = cellReference(active)
			if active == corner {
				return first
			}
			// Corners in structural order, so the range reads forward.
			let (start, end) = orderedCorners(active, corner)
			return cellReference(start) + " .. " + cellReference(end)
		case .items(let selected):
			guard let category = category(selected.category) else {
				return nil
			}
			var parts: [(slot: Int, ends: (String, String))] = []
			let members = selectedMembers(items: selected.items, groups: selected.groups, in: category.id, promote: false)
			guard let first = members.first, let last = members.last else {
				return nil
			}
			parts.append((slot(of: category.id) ?? 0, (formulaPath(first, in: category.id), formulaPath(last, in: category.id))))
			for refinement in selected.refinements {
				guard let other = self.category(refinement.category), !refinement.items.isEmpty else {
					continue
				}
				parts.append((slot(of: other.id) ?? 0, itemEnds(refinement.items, in: other)))
			}
			// Most recently created category first, as in cell names.
			parts.sort { $0.slot > $1.slot }
			let start = parts.map(\.ends.0).joined(separator: ":")
			let end = parts.map(\.ends.1).joined(separator: ":")
			return start == end ? start : start + " .. " + end
		case .category(let id):
			return category(id).map { Names.formulaSpelling($0.name) }
		}
	}

	private func cellReference(_ key: CellKey) -> String {
		zip(categories, key.items).reversed().map { category, item in
			formulaPath(.item(item), in: category.id)
		}.joined(separator: ":")
	}

	private func orderedCorners(_ a: CellKey, _ b: CellKey) -> (CellKey, CellKey) {
		var start = a.items
		var end = b.items
		for (slot, category) in categories.enumerated() {
			let first = category.index(of: a.items[slot]) ?? 0
			let second = category.index(of: b.items[slot]) ?? 0
			if second < first {
				start[slot] = b.items[slot]
				end[slot] = a.items[slot]
			}
		}
		return (CellKey(start), CellKey(end))
	}

	/// The first and last of `ids` in structural order.
	private func itemEnds(_ ids: [ItemID], in category: ItemCategory) -> (String, String) {
		let positions = ids.compactMap { category.index(of: $0) }.sorted()
		guard let first = positions.first, let last = positions.last else {
			return ("", "")
		}
		return (formulaPath(.item(category.items[first].id), in: category.id), formulaPath(.item(category.items[last].id), in: category.id))
	}
}
