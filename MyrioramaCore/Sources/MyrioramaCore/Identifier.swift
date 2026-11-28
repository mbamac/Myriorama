// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation

/// Stable identity of a model part. Names change; identifiers never do, so
/// cells, views and formulas refer to parts by identifier.
public struct Identifier<Tag>: Hashable, Sendable, Codable, CustomStringConvertible {
	public let uuid: UUID

	public init(uuid: UUID = UUID()) {
		self.uuid = uuid
	}

	public init(from decoder: any Decoder) throws {
		uuid = try decoder.singleValueContainer().decode(UUID.self)
	}

	public func encode(to encoder: any Encoder) throws {
		var container = encoder.singleValueContainer()
		try container.encode(uuid)
	}

	public var description: String {
		uuid.uuidString
	}
}

public enum WorksheetTag {}
public enum ViewTag {}
public enum CategoryTag {}
public enum ItemTag {}
public enum GroupTag {}
public enum FormulaTag {}

public typealias WorksheetID = Identifier<WorksheetTag>
public typealias ViewID = Identifier<ViewTag>
public typealias CategoryID = Identifier<CategoryTag>
public typealias ItemID = Identifier<ItemTag>
public typealias GroupID = Identifier<GroupTag>
public typealias FormulaID = Identifier<FormulaTag>
