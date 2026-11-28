// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation

/// A node of a category's member tree.
public enum Member: Hashable, Sendable {
	case item(ItemID)
	case group(GroupID)
}

extension ItemCategory {
	public func group(_ id: GroupID) -> ItemGroup? {
		groups.first { $0.id == id }
	}

	func groupIndex(_ id: GroupID) -> Int? {
		groups.firstIndex { $0.id == id }
	}

	/// The group enclosing a member; `nil` at the top of the category.
	public func parent(of member: Member) -> GroupID? {
		switch member {
		case .item(let id):
			item(id)?.group
		case .group(let id):
			group(id)?.parent
		}
	}

	/// Groups enclosing a member, outermost first.
	public func ancestors(of member: Member) -> [GroupID] {
		var chain: [GroupID] = []
		var next = parent(of: member)
		// The depth limit also stops a damaged tree from looping.
		while let id = next, chain.count <= Limits.groupDepth {
			chain.append(id)
			next = group(id)?.parent
		}
		return chain.reversed()
	}

	public func name(of member: Member) -> String {
		switch member {
		case .item(let id):
			item(id)?.name ?? ""
		case .group(let id):
			group(id)?.name ?? ""
		}
	}

	/// Leaves of a group in structural order, its summary included.
	public func leaves(of group: GroupID) -> [ItemID] {
		items.filter { ancestors(of: .item($0.id)).contains(group) }.map(\.id)
	}

	/// Positions of the first and last leaf of a group.
	func leafBounds(of group: GroupID) -> ClosedRange<Int>? {
		let positions = items.indices.filter { ancestors(of: .item(items[$0].id)).contains(group) }
		guard let first = positions.first, let last = positions.last else {
			return nil
		}
		return first...last
	}

	/// Leaves of a member: the item itself or the leaves of the group.
	public func leaves(of member: Member) -> [ItemID] {
		switch member {
		case .item(let id):
			[id]
		case .group(let id):
			leaves(of: id)
		}
	}

	/// Members of a group (or of the top of the category for `nil`) in
	/// order, each placed by its first leaf.
	public func children(of parent: GroupID?) -> [Member] {
		var result: [Member] = []
		var seen: Set<GroupID> = []
		for item in items {
			let chain = ancestors(of: .item(item.id))
			let level = parent.flatMap { chain.firstIndex(of: $0) }.map { $0 + 1 } ?? (parent == nil ? 0 : nil)
			guard let level else {
				continue
			}
			if level == chain.count {
				result.append(.item(item.id))
			} else if seen.insert(chain[level]).inserted {
				result.append(.group(chain[level]))
			}
		}
		return result
	}

	/// Whether the item is the summary of its group.
	public func isSummary(_ item: ItemID) -> Bool {
		guard let parent = self.item(item)?.group else {
			return false
		}
		return group(parent)?.summary == item
	}

	/// Groups enclosing the item, outermost first, in one pass over the
	/// groups for every item.
	public func groupChains() -> [ItemID: [GroupID]] {
		var parents: [GroupID: GroupID] = [:]
		for group in groups {
			parents[group.id] = group.parent
		}
		var result: [ItemID: [GroupID]] = [:]
		for item in items {
			var chain: [GroupID] = []
			var next = item.group
			while let id = next, chain.count <= Limits.groupDepth {
				chain.append(id)
				next = parents[id]
			}
			result[item.id] = chain.reversed()
		}
		return result
	}

	/// Levels of nested groups: the longest chain of groups over an item.
	var groupDepth: Int {
		groupChains().values.map(\.count).max() ?? 0
	}

	/// Whether the item tree is well formed: known parents without loops,
	/// leaves of each group together, every group with a leaf, a summary as
	/// the group's last leaf, and nesting within the limit.
	func hasConsistentGroups() -> Bool {
		let ids = groups.map(\.id)
		guard Set(ids).count == ids.count else {
			return false
		}
		let known = Set(ids)
		guard groups.allSatisfy({ $0.parent.map(known.contains) ?? true }),
			items.allSatisfy({ $0.group.map(known.contains) ?? true })
		else {
			return false
		}
		for group in groups where ancestors(of: .group(group.id)).count >= Limits.groupDepth {
			return false
		}
		for group in groups {
			guard let bounds = leafBounds(of: group.id), leaves(of: group.id).count == bounds.count else {
				return false
			}
			if let summary = group.summary {
				guard let item = item(summary), item.group == group.id, items[bounds.upperBound].id == summary else {
					return false
				}
			}
		}
		return true
	}
}

extension Limits {
	/// Levels of nested groups.
	public static let groupDepth = 8
}
