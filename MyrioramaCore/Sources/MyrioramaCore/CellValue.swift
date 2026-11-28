// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation

/// Content of a non-empty cell. An empty cell has no stored value at all.
public enum CellValue: Equatable, Sendable {
	case number(Double)
	case text(String)
	case error
	case na
	/// An empty overlay: entered on purpose over a calculated cell to hide
	/// its result.
	case blank
}

/// Identifies a cell: one item of every category, in the worksheet's
/// category order. Keys stay valid when categories move between view areas.
public struct CellKey: Hashable, Sendable, Codable {
	public var items: [ItemID]

	public init(_ items: [ItemID]) {
		self.items = items
	}

	public init(from decoder: any Decoder) throws {
		items = try decoder.singleValueContainer().decode([ItemID].self)
	}

	public func encode(to encoder: any Encoder) throws {
		var container = encoder.singleValueContainer()
		try container.encode(items)
	}
}

/// Sparse cell storage: only cells holding a value have an entry.
public struct CellStore: Equatable, Sendable {
	public private(set) var values: [CellKey: CellValue]

	public init(_ values: [CellKey: CellValue] = [:]) {
		self.values = values
	}

	public subscript(key: CellKey) -> CellValue? {
		get { values[key] }
		set { values[key] = newValue }
	}

	public var count: Int {
		values.count
	}

	/// Removes and returns every cell whose key has `item` at `slot`.
	mutating func removeAll(item: ItemID, slot: Int) -> [CellKey: CellValue] {
		var removed: [CellKey: CellValue] = [:]
		for (key, value) in values where key.items[slot] == item {
			removed[key] = value
		}
		for key in removed.keys {
			values[key] = nil
		}
		return removed
	}

	/// Gives every key the item of a new category at `slot`.
	mutating func insertComponent(_ item: ItemID, at slot: Int) {
		values = Dictionary(uniqueKeysWithValues: values.map { key, value in
			var items = key.items
			items.insert(item, at: slot)
			return (CellKey(items), value)
		})
	}

	/// Drops the component of a removed category that had one item, so
	/// keys stay distinct.
	mutating func removeComponent(at slot: Int) {
		values = Dictionary(uniqueKeysWithValues: values.map { key, value in
			var items = key.items
			items.remove(at: slot)
			return (CellKey(items), value)
		})
	}

	func count(item: ItemID, slot: Int) -> Int {
		values.keys.reduce(0) { $0 + ($1.items[slot] == item ? 1 : 0) }
	}
}

extension CellStore: Codable {
	/// One stored cell; exactly one of the value fields is present.
	private struct StoredCell: Codable {
		var items: [ItemID]
		var number: Double?
		var text: String?
		var special: Special?
	}

	private enum Special: String, Codable {
		case error
		case na
		case blank
	}

	public init(from decoder: any Decoder) throws {
		let stored = try decoder.singleValueContainer().decode([StoredCell].self)
		var values: [CellKey: CellValue] = [:]
		values.reserveCapacity(stored.count)
		for cell in stored {
			let value: CellValue
			switch (cell.number, cell.text, cell.special) {
			case (let number?, nil, nil) where number.isFinite:
				value = .number(number)
			case (nil, let text?, nil):
				value = .text(text)
			case (nil, nil, .error?):
				value = .error
			case (nil, nil, .na?):
				value = .na
			case (nil, nil, .blank?):
				value = .blank
			default:
				throw DecodingError.dataCorrupted(.init(codingPath: decoder.codingPath, debugDescription: "Cell has no single value."))
			}
			values[CellKey(cell.items)] = value
		}
		self.values = values
	}

	public func encode(to encoder: any Encoder) throws {
		let stored = values.map { key, value in
			switch value {
			case .number(let number):
				StoredCell(items: key.items, number: number)
			case .text(let text):
				StoredCell(items: key.items, text: text)
			case .error:
				StoredCell(items: key.items, special: .error)
			case .na:
				StoredCell(items: key.items, special: .na)
			case .blank:
				StoredCell(items: key.items, special: .blank)
			}
		}
		var container = encoder.singleValueContainer()
		try container.encode(stored)
	}
}
