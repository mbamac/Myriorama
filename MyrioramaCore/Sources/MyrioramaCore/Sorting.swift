// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation

/// One key of `Sort Items…` by cell contents: the cell of each sorted item
/// at the given items of the other categories.
public struct SortKey: Equatable, Sendable {
	/// An item of every other category of the worksheet.
	public var items: [CategoryID: ItemID]
	public var ascending: Bool

	public init(items: [CategoryID: ItemID], ascending: Bool = true) {
		self.items = items
		self.ascending = ascending
	}
}

/// What `Sort Items…` orders by.
public enum ItemSortOrder: Equatable, Sendable {
	case names(ascending: Bool)
	/// Up to three keys; later ones decide ties of earlier ones.
	case cells([SortKey])
}

public struct SortOptions: Equatable, Sendable {
	public var ignoreCase: Bool
	public var numbersFirst: Bool
	public var locale: Locale

	public init(ignoreCase: Bool = true, numbersFirst: Bool = true, locale: Locale = Locale(identifier: "en_US")) {
		self.ignoreCase = ignoreCase
		self.numbersFirst = numbersFirst
		self.locale = locale
	}
}

/// A value as sorting compares it.
enum SortValue {
	case number(Double)
	case text(String)
	/// Error and NA, after texts.
	case special
	case empty

	init(_ value: CellValue?) {
		switch value {
		case .number(let number): self = .number(number)
		case .text(let text): self = text.isEmpty ? .empty : .text(text)
		case .error, .na: self = .special
		case .blank, nil: self = .empty
		}
	}

	/// Item names: those that read as numbers sort as numbers.
	init(name: String) {
		if let number = Double(name.trimmingCharacters(in: .whitespaces)) {
			self = .number(number)
		} else {
			self = .text(name)
		}
	}

	/// Rank of the kind of value: numbers and texts in the order of the
	/// setting, then errors.
	func rank(numbersFirst: Bool) -> Int {
		switch self {
		case .number: numbersFirst ? 0 : 1
		case .text: numbersFirst ? 1 : 0
		case .special: 2
		case .empty: 3
		}
	}
}

extension Worksheet {
	/// `Sort Items…`: orders the items within their parent group, leaving
	/// group summaries last. Equal items keep their order; empty values go
	/// last in both directions. `value` gives what a cell shows. `nil` when
	/// the order does not change.
	public func sortingItems(_ itemIDs: [ItemID], in categoryID: CategoryID, by order: ItemSortOrder, options: SortOptions, value: (CellKey) -> CellValue?) -> WorksheetEdit? {
		let slot = slot(of: categoryID)!
		let category = categories[slot]
		let selected = Set(itemIDs)
		func key(of item: ItemID, _ sortKey: SortKey) -> CellKey {
			CellKey(categories.map { $0.id == categoryID ? item : sortKey.items[$0.id] ?? $0.items[0].id })
		}
		func compare(_ lhs: SortValue, _ rhs: SortValue, ascending: Bool) -> ComparisonResult {
			let (left, right) = (lhs.rank(numbersFirst: options.numbersFirst), rhs.rank(numbersFirst: options.numbersFirst))
			if left == 3 || right == 3 {
				return left == right ? .orderedSame : (left < right ? .orderedAscending : .orderedDescending)
			}
			var result: ComparisonResult
			switch (lhs, rhs) {
			case (.number(let a), .number(let b)):
				result = a == b ? .orderedSame : (a < b ? .orderedAscending : .orderedDescending)
			case (.text(let a), .text(let b)):
				result = a.compare(b, options: options.ignoreCase ? [.caseInsensitive] : [], locale: options.locale)
			default:
				result = left == right ? .orderedSame : (left < right ? .orderedAscending : .orderedDescending)
			}
			if !ascending {
				result = switch result {
				case .orderedAscending: .orderedDescending
				case .orderedDescending: .orderedAscending
				case .orderedSame: .orderedSame
				}
			}
			return result
		}
		func precedes(_ a: ItemID, _ b: ItemID) -> Bool {
			switch order {
			case .names(let ascending):
				let names = (SortValue(name: category.item(a)!.name), SortValue(name: category.item(b)!.name))
				return compare(names.0, names.1, ascending: ascending) == .orderedAscending
			case .cells(let keys):
				for sortKey in keys {
					let result = compare(SortValue(value(key(of: a, sortKey))), SortValue(value(key(of: b, sortKey))), ascending: sortKey.ascending)
					if result != .orderedSame {
						return result == .orderedAscending
					}
				}
				return false
			}
		}
		var items = category.items
		// Positions of the sorted items of each parent; the sorted order
		// fills the same positions.
		var places: [GroupID?: [Int]] = [:]
		for (index, item) in items.enumerated() where selected.contains(item.id) && !category.isSummary(item.id) {
			places[item.group, default: []].append(index)
		}
		for positions in places.values {
			var sorted: [Item] = []
			for position in positions {
				// Insertion keeps equal items in their order.
				let item = items[position]
				let at = sorted.firstIndex { precedes(item.id, $0.id) } ?? sorted.count
				sorted.insert(item, at: at)
			}
			for (position, item) in zip(positions, sorted) {
				items[position] = item
			}
		}
		return items == category.items ? nil : .setTree(categoryID, items: items, groups: category.groups)
	}

	/// Moves items next to `target` (after it, or before it) within the
	/// category, into the target's group; they keep their identity, so
	/// formulas and cells stay with them. Groups left without items go. A
	/// group summary stays the last member of its group and is refused.
	/// `nil` when nothing moves.
	public func movingItems(_ itemIDs: [ItemID], in categoryID: CategoryID, to target: ItemID, before: Bool) throws(OperationError) -> WorksheetEdit? {
		let category = category(categoryID)!
		let moving = Set(itemIDs)
		guard !moving.contains(target), let targetItem = category.item(target) else {
			return nil
		}
		if moving.contains(where: category.isSummary) {
			throw .summaryInGroup
		}
		var parent = targetItem.group
		if !before, category.isSummary(target), let group = parent {
			// After a summary is outside its group.
			parent = category.group(group)?.parent
		}
		let moved = category.items.filter { moving.contains($0.id) }.map { item in
			var item = item
			item.group = parent
			return item
		}
		var items = category.items.filter { !moving.contains($0.id) }
		let index = items.firstIndex { $0.id == target }! + (before ? 0 : 1)
		items.insert(contentsOf: moved, at: index)
		var parents: [GroupID: GroupID?] = [:]
		for group in category.groups {
			parents[group.id] = group.parent
		}
		var kept: Set<GroupID> = []
		for item in items {
			var next = item.group
			while let id = next, !kept.contains(id) {
				kept.insert(id)
				next = parents[id] ?? nil
			}
		}
		let groups = category.groups.filter { kept.contains($0.id) }
		if items == category.items, groups == category.groups {
			return nil
		}
		return .setTree(categoryID, items: items, groups: groups)
	}
}
