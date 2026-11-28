// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation

public enum FileFormatError: Error, Equatable, Sendable {
	/// The file was written by a newer version of the program.
	case newerVersion(Int)
	/// The file is damaged or is not a document of this program.
	case unreadable
}

/// The document file: JSON in UTF-8 with a format version.
public enum FileFormat {
	public static let currentVersion = 1

	private struct Header: Decodable {
		var formatVersion: Int
	}

	private struct Document: Codable {
		var formatVersion: Int
		var worksheets: [Worksheet]
		/// Absent in files written before models had settings.
		var settings: ModelSettings?
		var customFormats: [String]?
		/// Absent when the model has none.
		var presentations: [Presentation]?
		/// Absent in files written before it was kept.
		var activeView: ViewReference?
	}

	public static func encode(_ model: Model) throws -> Data {
		let encoder = JSONEncoder()
		encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
		return try encoder.encode(Document(formatVersion: currentVersion, worksheets: model.worksheets.map { $0.pruned() }, settings: model.settings, customFormats: model.customFormats.isEmpty ? nil : model.customFormats, presentations: model.presentations.isEmpty ? nil : model.presentations, activeView: model.activeView))
	}

	public static func decode(_ data: Data) throws(FileFormatError) -> Model {
		let decoder = JSONDecoder()
		guard let header = try? decoder.decode(Header.self, from: data) else {
			throw .unreadable
		}
		if header.formatVersion > currentVersion {
			throw .newerVersion(header.formatVersion)
		}
		guard header.formatVersion >= 1,
			let document = try? decoder.decode(Document.self, from: data)
		else {
			throw .unreadable
		}
		// Unusable or repeated codes of the format list are dropped.
		var formats: [String] = []
		for code in document.customFormats ?? [] where (try? FormatCode(code)) != nil && !formats.contains(code) && !NumberFormat.isBuiltIn(code: code) {
			formats.append(code)
		}
		let model = Model(worksheets: document.worksheets, settings: document.settings ?? ModelSettings(), customFormats: formats, presentations: document.presentations ?? [], activeView: document.activeView)
		guard isConsistent(model) else {
			throw .unreadable
		}
		return model
	}

	/// Checks the invariants the rest of the program relies on, so a damaged
	/// file is refused when opened instead of failing later.
	static func isConsistent(_ model: Model) -> Bool {
		let worksheetIDs = model.worksheets.map(\.id)
		guard !worksheetIDs.isEmpty, Set(worksheetIDs).count == worksheetIDs.count else {
			return false
		}
		let presentationIDs = model.presentations.map(\.id)
		guard Set(presentationIDs).count == presentationIDs.count, model.presentations.allSatisfy(isConsistent) else {
			return false
		}
		for worksheet in model.worksheets {
			let categoryIDs = worksheet.categories.map(\.id)
			guard !categoryIDs.isEmpty,
				Set(categoryIDs).count == categoryIDs.count,
				worksheet.categories.allSatisfy({ !$0.items.isEmpty && $0.hasConsistentGroups() }),
				!worksheet.views.isEmpty
			else {
				return false
			}
			let itemSets = worksheet.categories.map { Set($0.items.map(\.id)) }
			guard zip(worksheet.categories, itemSets).allSatisfy({ $0.items.count == $1.count }) else {
				return false
			}
			for view in worksheet.views {
				let placed = view.rows + view.columns + view.pages
				let arrangement = view.arrangement
				guard placed.count == categoryIDs.count, Set(placed) == Set(categoryIDs),
					Arrangement.Area.allCases.allSatisfy({ arrangement[$0].count <= Limits.categoriesPerArea })
				else {
					return false
				}
			}
			for key in worksheet.cells.values.keys {
				guard key.items.count == itemSets.count,
					zip(key.items, itemSets).allSatisfy({ $1.contains($0) })
				else {
					return false
				}
			}
		}
		return true
	}
}

extension FileFormat {
	/// Objects with unique identifiers, usable frames and groups of
	/// members; pages and grid within their ranges. A hotview may name a
	/// view that is gone: it is drawn as such.
	static func isConsistent(_ presentation: Presentation) -> Bool {
		let settings = presentation.settings
		guard PresentationSettings.pageRange.contains(settings.horizontalPages),
			PresentationSettings.pageRange.contains(settings.verticalPages),
			PresentationSettings.gridRange.contains(settings.gridWidth),
			PresentationSettings.gridRange.contains(settings.gridHeight),
			settings.pageWidth > 0, settings.pageHeight > 0
		else {
			return false
		}
		let all = presentation.objects.flatMap(\.allObjects)
		guard Set(all.map(\.id)).count == all.count else {
			return false
		}
		return all.allSatisfy { object in
			let frame = object.frame
			guard [frame.x, frame.y, frame.width, frame.height].allSatisfy(\.isFinite), frame.width >= 0, frame.height >= 0 else {
				return false
			}
			if case .group(let members) = object.kind {
				return !members.isEmpty
			}
			return true
		}
	}
}
