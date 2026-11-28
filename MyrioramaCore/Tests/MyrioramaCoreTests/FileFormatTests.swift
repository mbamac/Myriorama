// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation
import Testing
@testable import MyrioramaCore

/// Builds the travel example through the same operations the interface
/// uses: Planes, Trains and Automobiles by This Year and Next Year.
func makeTravelModel() throws -> Model {
	var model = Model.makeNew()
	var worksheet = model.worksheets[0]
	let row = worksheet.rowCategory.id
	let column = worksheet.columnCategory.id

	func rename(_ item: ItemID, in category: CategoryID, to name: String) throws {
		worksheet.apply(try #require(try worksheet.renameItem(item, in: category, to: name)))
	}

	let planes = worksheet.rowCategory.items[0].id
	let thisYear = worksheet.columnCategory.items[0].id
	try rename(planes, in: row, to: "Planes")
	try rename(thisYear, in: column, to: "This Year")
	let nextYear = worksheet.addItem(in: column, next: thisYear, before: false)
	worksheet.apply(nextYear.edit)
	#expect(worksheet.columnCategory.items[1].name == "Item B2")
	try rename(nextYear.item, in: column, to: "Next Year")
	let trains = worksheet.addItem(in: row, next: planes, before: false)
	worksheet.apply(trains.edit)
	let automobiles = worksheet.addItem(in: row, next: trains.item, before: false)
	worksheet.apply(automobiles.edit)
	#expect(worksheet.itemNames(worksheet.rowCategory) == ["Planes", "Item A2", "Item A3"])
	try rename(trains.item, in: row, to: "Trains")
	try rename(automobiles.item, in: row, to: "Automobiles")
	worksheet.apply(worksheet.setCells([
		worksheet.key(row: planes, column: thisYear): .number(740),
		worksheet.key(row: trains.item, column: thisYear): .number(140),
		worksheet.key(row: automobiles.item, column: thisYear): .number(640),
	])!)
	model.worksheets[0] = worksheet
	return model
}

struct FileFormatTests {
	@Test func travelExampleHasExpectedNamesAndData() throws {
		let worksheet = try makeTravelModel().worksheets[0]
		#expect(worksheet.itemNames(worksheet.rowCategory) == ["Planes", "Trains", "Automobiles"])
		#expect(worksheet.itemNames(worksheet.columnCategory) == ["This Year", "Next Year"])
		let layout = ViewLayout(worksheet: worksheet, view: worksheet.views[0])
		let values = (0..<3).map { worksheet.cells[layout.cellKey(row: $0, column: 0)] }
		#expect(values == [.number(740), .number(140), .number(640)])
		#expect((0..<3).allSatisfy { worksheet.cells[layout.cellKey(row: $0, column: 1)] == nil })
	}

	@Test func roundTripPreservesStructureDataAndSelection() throws {
		var model = try makeTravelModel()
		let worksheet = model.worksheets[0]
		model.worksheets[0].views[0].selection = .items(ItemSelection(category: worksheet.columnCategory.id, item: worksheet.columnCategory.items[1].id))
		let data = try FileFormat.encode(model)
		#expect(try FileFormat.decode(data) == model)
	}

	@Test func theActiveViewIsWrittenAndRead() throws {
		var model = try makeTravelModel()
		let worksheet = model.worksheets[0]
		model.activeView = ViewReference(worksheet: worksheet.id, view: worksheet.views[0].id)
		let data = try FileFormat.encode(model)
		#expect(String(decoding: data, as: UTF8.self).contains("\"activeView\""))
		#expect(try FileFormat.decode(data) == model)
		#expect(try FileFormat.decode(data).shownView == model.activeView)
		// Without the field the first view of the first worksheet shows.
		model.activeView = nil
		#expect(try FileFormat.decode(try FileFormat.encode(model)).shownView == ViewReference(worksheet: worksheet.id, view: worksheet.views[0].id))
	}

	@Test func roundTripPreservesEveryKindOfValueAndUnicodeNames() throws {
		var model = Model.makeNew()
		var worksheet = model.worksheets[0]
		let row = worksheet.rowCategory
		let column = worksheet.columnCategory
		worksheet.apply(try #require(try worksheet.renameItem(row.items[0].id, in: row.id, to: "Zażółć „gęślą” 🚂")))
		var item = row.items[0].id
		var changes: [CellKey: CellValue?] = [:]
		for value in [CellValue.number(-0.1), .number(1e300), .text(""), .text("a\"b\\c\n/"), .error, .na] {
			changes[worksheet.key(row: item, column: column.items[0].id)] = value
			let added = worksheet.addItem(in: row.id, next: item, before: false)
			worksheet.apply(added.edit)
			item = added.item
		}
		worksheet.apply(worksheet.setCells(changes)!)
		model.worksheets[0] = worksheet
		#expect(try FileFormat.decode(FileFormat.encode(model)) == model)
	}

	@Test func fileStartsWithFormatVersion() throws {
		let data = try FileFormat.encode(Model.makeNew())
		let object = try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
		#expect(object["formatVersion"] as? Int == 1)
	}

	@Test func newerFormatVersionIsReported() throws {
		let data = Data(#"{"formatVersion": 2, "worksheets": [], "somethingNew": true}"#.utf8)
		#expect(throws: FileFormatError.newerVersion(2)) {
			try FileFormat.decode(data)
		}
	}

	@Test(arguments: [
		"", "not json", "{}", #"{"formatVersion": 0, "worksheets": []}"#, #"{"formatVersion": 1, "worksheets": []}"#,
		#"{"formatVersion": "1"}"#,
	])
	func damagedFileIsUnreadable(_ text: String) {
		#expect(throws: FileFormatError.unreadable) {
			try FileFormat.decode(Data(text.utf8))
		}
	}

	@Test func cellOfUnknownItemMakesFileUnreadable() throws {
		var model = Model.makeNew()
		let worksheet = model.worksheets[0]
		let stray = worksheet.key(row: ItemID(), column: worksheet.columnCategory.items[0].id)
		model.worksheets[0].cells[stray] = .number(1)
		#expect(throws: FileFormatError.unreadable) {
			try FileFormat.decode(FileFormat.encode(model))
		}
	}

	@Test func categoryMissingFromViewMakesFileUnreadable() throws {
		var model = Model.makeNew()
		model.worksheets[0].views[0].arrangement.columns = []
		#expect(throws: FileFormatError.unreadable) {
			try FileFormat.decode(FileFormat.encode(model))
		}
	}

	@Test func roundTripPreservesArrangementAndShownPage() throws {
		var model = try makeCountryModel()
		var worksheet = model.worksheets[0]
		let travel = worksheet.named("Travel").id
		worksheet.apply(try #require(try worksheet.moveCategory(travel, in: worksheet.views[0].id, to: .pages, at: 0)))
		worksheet.views[0].pageItems[travel] = worksheet.item("Trains")
		var refined = ItemSelection(category: travel, item: worksheet.item("Planes"))
		refined = worksheet.shiftSelecting(.item(worksheet.item("This Year")), of: worksheet.named("Hours").id, in: refined)
		worksheet.views[0].selection = .items(refined)
		model.worksheets[0] = worksheet
		#expect(try FileFormat.decode(FileFormat.encode(model)) == model)
	}

	@Test func unreadableSelectionIsDroppedAndFileOpens() throws {
		let model = Model.makeNew()
		var object = try #require(try JSONSerialization.jsonObject(with: FileFormat.encode(model)) as? [String: Any])
		var worksheets = try #require(object["worksheets"] as? [[String: Any]])
		var views = try #require(worksheets[0]["views"] as? [[String: Any]])
		views[0]["selection"] = ["cell": ["_0": []]]
		views[0]["pageItems"] = nil
		worksheets[0]["views"] = views
		object["worksheets"] = worksheets
		let decoded = try FileFormat.decode(JSONSerialization.data(withJSONObject: object))
		#expect(decoded.worksheets[0].views[0].selection == nil)
		#expect(decoded.worksheets[0].categories == model.worksheets[0].categories)
	}

	@Test func largeModelRoundTripsAndStoresOnlyFilledCells() throws {
		let model = makeLargeModel(rows: 1_000, columns: 100)
		#expect(model.worksheets[0].cells.count == 100_000)
		let decoded = try FileFormat.decode(FileFormat.encode(model))
		#expect(decoded == model)
	}
}
