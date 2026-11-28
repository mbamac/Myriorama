// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation

/// Kinds of group summary and the function each computes with.
public enum SummaryKind: String, CaseIterable, Sendable {
	case total
	case average
	case minimum
	case maximum
	case count
	case standardDeviation
	case custom

	/// Name of the summary item. Like default names it belongs to the
	/// document, not to the interface language.
	public var itemName: String {
		switch self {
		case .total: "Total"
		case .average: "Average"
		case .minimum: "Minimum"
		case .maximum: "Maximum"
		case .count: "Count"
		case .standardDeviation: "Standard Deviation"
		case .custom: "Custom"
		}
	}

	/// The group function of the summary's formula; a custom summary gets
	/// none.
	var function: String? {
		switch self {
		case .total: "GROUPSUM"
		case .average: "GROUPAVG"
		case .minimum: "GROUPMIN"
		case .maximum: "GROUPMAX"
		case .count: "GROUPCOUNT"
		case .standardDeviation: "GROUPSTD"
		case .custom: nil
		}
	}
}

/// Result of grouping members: the edit to apply and the new group.
public struct CreatedGroup: Equatable, Sendable {
	public var edit: WorksheetEdit
	public var group: GroupID
}

/// Result of adding a group summary: the edit to apply and the new item.
public struct AddedSummary: Equatable, Sendable {
	public var edit: WorksheetEdit
	public var item: ItemID
}

extension Worksheet {
	/// Members a selection of items and groups stands for, in structural
	/// order: each selected item, or the outermost selected group enclosing
	/// it. With `promote`, a group all of whose leaves are selected counts
	/// as selected.
	public func selectedMembers(items itemIDs: [ItemID], groups groupIDs: [GroupID], in categoryID: CategoryID, promote: Bool = true) -> [Member] {
		let category = category(categoryID)!
		var selected = Set(itemIDs)
		for group in groupIDs {
			selected.formUnion(category.leaves(of: group))
		}
		let chains = category.groupChains()
		var leafCounts: [GroupID: Int] = [:]
		for chain in chains.values {
			for group in chain {
				leafCounts[group, default: 0] += 1
			}
		}
		var selectedCounts: [GroupID: Int] = [:]
		for item in selected {
			for group in chains[item] ?? [] {
				selectedCounts[group, default: 0] += 1
			}
		}
		var members: [Member] = []
		for item in category.items where selected.contains(item.id) {
			let chain = chains[item.id] ?? []
			let member: Member = chain.first { promote ? selectedCounts[$0] == leafCounts[$0] : groupIDs.contains($0) }.map { .group($0) } ?? .item(item.id)
			if members.last != member {
				members.append(member)
			}
		}
		return members
	}

	/// `Create > Item Group`: puts the selected members, next to each other
	/// in one parent, into a new group with a default name.
	public func createGroup(items itemIDs: [ItemID], groups groupIDs: [GroupID], in categoryID: CategoryID) throws(OperationError) -> CreatedGroup {
		let category = category(categoryID)!
		let members = selectedMembers(items: itemIDs, groups: groupIDs, in: categoryID)
		guard let first = members.first else {
			throw .notNeighbours
		}
		let parent = category.parent(of: first)
		guard members.allSatisfy({ category.parent(of: $0) == parent }) else {
			throw .notNeighbours
		}
		let leaves = Set(members.flatMap { category.leaves(of: $0) })
		let positions = category.items.indices.filter { leaves.contains(category.items[$0].id) }
		guard positions.last! - positions.first! + 1 == positions.count else {
			throw .notNeighbours
		}
		if members.contains(where: { if case .item(let id) = $0 { category.isSummary(id) } else { false } }) {
			throw .summaryInGroup
		}
		let chains = category.groupChains()
		if leaves.contains(where: { (chains[$0]?.count ?? 0) + 1 > Limits.groupDepth }) {
			throw .groupDepth
		}
		var number = category.nextNumber
		var name: String
		repeat {
			name = Names.defaultGroupName(letter: category.letter, number: number)
			number += 1
		} while !isMemberNameFree(name, in: categoryID, parent: parent)
		let group = ItemGroup(name: name, parent: parent)
		let items = category.items.map { item in
			var item = item
			if members.contains(.item(item.id)) {
				item.group = group.id
			}
			return item
		}
		let groups = category.groups.map { other in
			var other = other
			if members.contains(.group(other.id)) {
				other.parent = group.id
			}
			return other
		} + [group]
		let edit = WorksheetEdit.sequence([.setTree(categoryID, items: items, groups: groups), .setNextNumber(categoryID, number)])
		return CreatedGroup(edit: edit, group: group.id)
	}

	/// `Add Group Summary…`: an item named after the kind as the group's
	/// last member and, except for a custom summary, a formula computing it
	/// at the end of the formula list.
	public func addGroupSummary(_ kind: SummaryKind, to groupID: GroupID, in categoryID: CategoryID) throws(OperationError) -> AddedSummary {
		let category = category(categoryID)!
		let group = category.group(groupID)!
		if group.summary != nil {
			throw .hasSummary
		}
		let name = kind.itemName
		if !isMemberNameFree(name, in: categoryID, parent: groupID) {
			throw .name(.inUse(name))
		}
		let item = Item(name: name, group: groupID)
		let index = category.leafBounds(of: groupID)!.upperBound + 1
		var items = category.items
		items.insert(item, at: index)
		var groups = category.groups
		groups[category.groupIndex(groupID)!].summary = item.id
		var edits: [WorksheetEdit] = [
			.insertItem(categoryID, item, index: index, cells: [:]),
			.setTree(categoryID, items: items, groups: groups),
		]
		if let function = kind.function {
			var after = self
			after.apply(.sequence(edits))
			let path = after.formulaPath(.group(groupID), in: categoryID)
			let text = "\(path).\(Names.formulaSpelling(name)) = \(function)(\(path))"
			var list = formulas
			let place = list.last?.text.isEmpty == true ? list.count - 1 : list.count
			list.insert(Formula(text: text), at: place)
			edits.append(.setFormulas(Self.withEmptyLastLine(list)))
		}
		return AddedSummary(edit: .sequence(edits), item: item.id)
	}

	/// Renames a group; returns `nil` when the name does not change.
	public func renameGroup(_ groupID: GroupID, in categoryID: CategoryID, to raw: String) throws(NameError) -> WorksheetEdit? {
		let name = try Names.normalized(raw)
		let group = category(categoryID)!.group(groupID)!
		if name == group.name {
			return nil
		}
		if !isMemberNameFree(name, in: categoryID, parent: group.parent, excluding: .group(groupID)) {
			throw .inUse(name)
		}
		return .renameGroup(categoryID, groupID, name)
	}

	/// `Ungroup Items`: the members of the groups take their places in the
	/// enclosing group, a summary becomes an ordinary item, and formulas
	/// naming a group name the range of its members instead.
	public func ungroup(_ groupIDs: Set<GroupID>, in categoryID: CategoryID) throws(OperationError) -> WorksheetEdit {
		let category = category(categoryID)!
		func survivor(_ group: GroupID?) -> GroupID? {
			var next = group
			while let id = next, groupIDs.contains(id) {
				next = category.group(id)?.parent
			}
			return next
		}
		let items = category.items.map { item in
			var item = item
			item.group = survivor(item.group)
			return item
		}
		let groups = category.groups.filter { !groupIDs.contains($0.id) }.map { group in
			var group = group
			group.parent = survivor(group.parent)
			return group
		}
		var after = self
		after.apply(.setTree(categoryID, items: items, groups: groups))
		let regrouped = after.category(categoryID)!
		// Members joining a new parent must not repeat a name there.
		var seen: [GroupID?: [String]] = [:]
		for member in regrouped.items.map({ Member.item($0.id) }) + regrouped.groups.map({ Member.group($0.id) }) {
			let parent = regrouped.parent(of: member)
			let name = regrouped.name(of: member)
			if seen[parent, default: []].contains(where: { Names.same($0, name) }) {
				throw .name(.inUse(name))
			}
			seen[parent, default: []].append(name)
		}
		var edits: [WorksheetEdit] = [.setTree(categoryID, items: items, groups: groups)]
		let list = formulasAfterUngroup(groupIDs, in: categoryID, regrouped: after)
		if list != formulas {
			edits.append(.setFormulas(list))
		}
		return .sequence(edits)
	}

	/// `Collapse Group` and `Expand Group` in a view; returns `nil` when
	/// nothing changes.
	public func setCollapsed(_ groupIDs: [GroupID], in categoryID: CategoryID, view viewID: ViewID, collapsed: Bool) throws(OperationError) -> WorksheetEdit? {
		let category = category(categoryID)!
		var set = view(viewID)!.collapsed
		for group in groupIDs {
			if collapsed {
				if category.group(group)?.summary == nil {
					throw .noSummary
				}
				set.insert(group)
			} else {
				set.remove(group)
			}
		}
		return set == view(viewID)!.collapsed ? nil : .setCollapsed(viewID, set)
	}
}
