// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation

/// Why a name was not accepted.
public enum NameError: Error, Equatable, Sendable {
	case empty
	case lineBreak
	/// The name is already used by another item or category.
	case inUse(String)
}

public enum Names {
	/// Default names are part of the document vocabulary, not of the
	/// interface language, so they are not localized.
	public static func defaultItemName(letter: String, number: Int) -> String {
		"Item \(letter)\(number)"
	}

	/// Whether `name` has the form of a default item name of the category
	/// with `letter`.
	static func isDefaultItemName(_ name: String, letter: String) -> Bool {
		let prefix = "Item \(letter)"
		guard name.hasPrefix(prefix) else {
			return false
		}
		let digits = name.dropFirst(prefix.count)
		return !digits.isEmpty && digits.allSatisfy { ("0"..."9").contains($0) }
	}

	public static func defaultGroupName(letter: String, number: Int) -> String {
		"Group \(letter)\(number)"
	}

	public static func defaultCategoryName(letter: String) -> String {
		"Category \(letter)"
	}

	public static func defaultWorksheetName(number: Int) -> String {
		"Worksheet\(number)"
	}

	public static func defaultViewName(number: Int) -> String {
		"View\(number)"
	}

	/// Name of a copy of a worksheet: `Sales Copy`, `Sales Copy 2`…
	public static func copyName(of name: String, number: Int) -> String {
		number == 1 ? "\(name) Copy" : "\(name) Copy \(number)"
	}

	/// Letters for categories: A…Z, then AA, AB…
	public static func letter(at index: Int) -> String {
		var index = index
		var letters = ""
		repeat {
			letters.insert(Character(UnicodeScalar(UInt8(65 + index % 26))), at: letters.startIndex)
			index = index / 26 - 1
		} while index >= 0
		return letters
	}

	/// Trims leading and trailing spaces and rejects empty names and line breaks.
	public static func normalized(_ raw: String) throws(NameError) -> String {
		if raw.contains(where: \.isNewline) {
			throw .lineBreak
		}
		let trimmed = raw.trimmingCharacters(in: .whitespaces)
		if trimmed.isEmpty {
			throw .empty
		}
		return trimmed
	}

	/// Names are compared without regard to case but with regard to
	/// diacritics, so "Sales" and "sales" collide while "Ole" and "Olé" do not.
	public static func same(_ lhs: String, _ rhs: String) -> Bool {
		lhs.compare(rhs, options: .caseInsensitive) == .orderedSame
	}
}

extension Worksheet {
	/// Whether `name` may be given to a category, ignoring the category
	/// `excluded` (the one being renamed): it differs from every other
	/// category name and from every item and group name.
	public func isCategoryNameFree(_ name: String, excluding excluded: CategoryID? = nil) -> Bool {
		for category in categories {
			if category.id != excluded, Names.same(category.name, name) {
				return false
			}
			if category.items.contains(where: { Names.same($0.name, name) }) || category.groups.contains(where: { Names.same($0.name, name) }) {
				return false
			}
		}
		return true
	}

	/// Whether `name` is used by no category, item or group of the
	/// worksheet, ignoring the item `excluded`.
	public func isItemNameFree(_ name: String, excluding excluded: ItemID? = nil) -> Bool {
		for other in categories {
			if Names.same(other.name, name) {
				return false
			}
			for item in other.items where item.id != excluded && Names.same(item.name, name) {
				return false
			}
			if other.groups.contains(where: { Names.same($0.name, name) }) {
				return false
			}
		}
		return true
	}

	/// Whether `name` may be given to a member of a category under `parent`
	/// (`nil`: the top of the category), ignoring the member `excluded` (the
	/// one being renamed). The name differs from every category name, from
	/// every item and group name of the other categories, and from the
	/// names of the other members of the same parent; members of different
	/// groups may share a name.
	public func isMemberNameFree(_ name: String, in categoryID: CategoryID, parent: GroupID?, excluding excluded: Member? = nil) -> Bool {
		for other in categories {
			if Names.same(other.name, name) {
				return false
			}
			let sameCategory = other.id == categoryID
			for item in other.items where (!sameCategory || item.group == parent) && excluded != .item(item.id) && Names.same(item.name, name) {
				return false
			}
			for group in other.groups where (!sameCategory || group.parent == parent) && excluded != .group(group.id) && Names.same(group.name, name) {
				return false
			}
		}
		return true
	}
}
