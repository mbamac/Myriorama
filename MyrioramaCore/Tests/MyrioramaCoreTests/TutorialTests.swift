// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation
import Testing
@testable import MyrioramaCore

/// The sample model bundled with the program, made by `make-demos`.
struct TutorialTests {
	private func tutorial() throws -> Model {
		let url = URL(fileURLWithPath: #filePath)
			.deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
			.appending(path: "Myriorama/Resources/Tutorial.myriorama")
		return try FileFormat.decode(try Data(contentsOf: url))
	}

	@Test func theSampleHoldsTheTravelModelWithTwoViews() throws {
		let model = try tutorial()
		#expect(model.worksheets.map(\.name) == ["Travel"])
		let sheet = model.worksheets[0]
		#expect(sheet.views.map(\.name) == ["Full Report", "View2"])
		#expect(sheet.formulas.map(\.text) == ["Europe.Total = GROUPSUM(Europe)", "Next Year = This Year * 1.2", ""])
		let country = sheet.named("Country").id
		#expect(sheet.views[1].hidden == [HiddenItem(category: country, item: sheet.item("Canada")), HiddenItem(category: country, item: sheet.item("Japan"))])
		#expect(ViewLayout(worksheet: sheet, view: sheet.views[0]).rows.count == 15)
		#expect(ViewLayout(worksheet: sheet, view: sheet.views[1]).rows.count == 9)
	}

	@Test func theSampleCalculatesTheScenarioValues() throws {
		let model = try tutorial()
		let sheet = model.worksheets[0]
		let calculation = Calculation()
		calculation.recalculateAll(model)
		func value(_ travel: String, _ hours: String, _ country: ItemID) -> Double {
			let key = sheet.key(sheet.item(travel), sheet.item(hours), country)
			guard case .number(let number) = sheet.cells[key] ?? calculation.value(at: key, in: sheet) else {
				return .nan
			}
			return number
		}
		let total = sheet.itemID("Europe.Total", in: "Country")
		let expected: [(String, [Double])] = [
			("Canada", [888, 168, 768]), ("Japan", [516, 348, 180]), ("France", [384, 552, 252]), ("Germany", [510, 516, 390]),
		]
		for (country, values) in expected {
			for (travel, number) in zip(["Planes", "Trains", "Automobiles"], values) {
				#expect(abs(value(travel, "Next Year", sheet.item(country)) - number) < 1e-9)
			}
		}
		for (travel, this, next) in [("Planes", 745.0, 894.0), ("Trains", 890, 1068), ("Automobiles", 535, 642)] {
			#expect(abs(value(travel, "This Year", total) - this) < 1e-9)
			#expect(abs(value(travel, "Next Year", total) - next) < 1e-9)
		}
	}

	@Test func aCalculationStopsAtItsDeadline() throws {
		let model = try tutorial()
		let calculation = Calculation()
		calculation.deadline = .distantPast
		calculation.recalculateAll(model)
		#expect(calculation.stoppedAtDeadline)
		#expect(calculation.results(of: model.worksheets[0].id).count < 10)
		calculation.deadline = nil
		calculation.recalculateAll(model)
		#expect(!calculation.stoppedAtDeadline)
		#expect(calculation.results(of: model.worksheets[0].id).count > 10)
	}
}
