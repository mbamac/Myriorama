// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation
import Testing
@testable import MyrioramaCore

/// A worksheet filled with numbers, used for measuring the grid.
func makeLargeModel(rows: Int, columns: Int) -> Model {
	var model = Model.makeNew()
	var worksheet = model.worksheets[0]
	worksheet.categories[0].items = (1...rows).map { Item(name: "Row \($0)") }
	worksheet.categories[0].nextNumber = 1
	worksheet.categories[1].items = (1...columns).map { Item(name: "Column \($0)") }
	worksheet.categories[1].nextNumber = 1
	var cells: [CellKey: CellValue] = [:]
	cells.reserveCapacity(rows * columns)
	for (r, rowItem) in worksheet.categories[0].items.enumerated() {
		for (c, columnItem) in worksheet.categories[1].items.enumerated() {
			cells[CellKey([rowItem.id, columnItem.id])] = .number(Double(r * columns + c) + 0.25)
		}
	}
	worksheet.cells = CellStore(cells)
	worksheet.views[0].selection = .cell(CellKey([worksheet.categories[0].items[0].id, worksheet.categories[1].items[0].id]))
	model.worksheets[0] = worksheet
	return model
}

/// Writes the measurement document when `MYRIORAMA_FIXTURE_DIR` names a
/// directory; skipped otherwise.
@Test(.enabled(if: ProcessInfo.processInfo.environment["MYRIORAMA_FIXTURE_DIR"] != nil))
func writeLargeDocumentFixture() throws {
	let directory = URL(filePath: ProcessInfo.processInfo.environment["MYRIORAMA_FIXTURE_DIR"]!)
	let data = try FileFormat.encode(makeLargeModel(rows: 1_000, columns: 100))
	try data.write(to: directory.appending(path: "large-100000.myriorama"))
}
