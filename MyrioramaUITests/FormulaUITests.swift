// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import XCTest

/// Writing a formula by pointing, its status and message, deleting a line,
/// moving along the lines and starting a formula on an item.
final class FormulaUITests: XCTestCase {
	@MainActor
	func testFormulaByPointingErrorsAndDelete() throws {
		continueAfterFailure = false
		let model = ModelWindow(model: "travel")
		addTeardownBlock { @MainActor in
			model.app.terminate()
		}
		model.waitForDocument()

		// Pointing: names clicked while typing go into the formula.
		model.element("formula:1").doubleClick()
		XCTAssertTrue(model.element("formulaEditor").appears(within: 5), "No formula editor")
		model.item("Next Year").click()
		model.app.typeText("=")
		model.item("This Year").click()
		model.app.typeText("*1.2\r")
		let line = model.element("formula:1")
		XCTAssertTrue(line.appears(within: 5))
		XCTAssertEqual(line.value as? String, "Next Year = This Year * 1.2")
		XCTAssertEqual(model.element("formulaStatus:1").label, "Checked")
		model.expectValue("Next Year:Planes", "888")
		XCTAssertTrue(model.element("formula:2").exists, "No empty line after the formula")

		// An error shows its sentence under the line and the warning in the
		// status bar; correcting the formula takes both away.
		model.element("formula:2").click()
		XCTAssertTrue(model.element("formulaEditor").appears(within: 5))
		model.app.typeText("Automobiles:Next Year = (Trains:Next Year\r")
		let message = model.element("formulaMessage:2")
		XCTAssertTrue(message.appears(within: 5), "No error message")
		// Static text on macOS carries its words as the value.
		XCTAssertEqual(message.value as? String, "A closing parenthesis is missing.")
		XCTAssertEqual(model.element("formulaStatus:2").label, "Error")
		XCTAssertTrue(model.element("formulaWarnings").exists)
		model.element("formula:2").doubleClick()
		XCTAssertTrue(model.element("formulaEditor").appears(within: 5))
		model.app.typeText(")\r")
		XCTAssertTrue(message.disappears(within: 5), "Message stayed")
		XCTAssertFalse(model.element("formulaWarnings").exists)

		// Delete removes the selected line.
		model.element("formula:2").click()
		model.app.typeKey(.delete, modifierFlags: [])
		XCTAssertTrue(model.element("formula:3").disappears(within: 5), "Line was not deleted")

		// Arrows move along the lines, F2 types into the selected one.
		model.element("formula:1").click()
		model.app.typeKey(.downArrow, modifierFlags: [])
		XCTAssertTrue(model.waitUntil { model.element("formula:2").isSelected }, "Down arrow did not select line 2")
		model.app.typeKey(.upArrow, modifierFlags: [])
		XCTAssertTrue(model.waitUntil { model.element("formula:1").isSelected }, "Up arrow did not select line 1")
		model.app.typeKey(.F2, modifierFlags: [])
		XCTAssertTrue(model.element("formulaEditor").appears(within: 5), "F2 did not edit the line")
		XCTAssertEqual(model.element("formulaEditor").value as? String, "Next Year = This Year * 1.2")
		model.app.typeKey(.escape, modifierFlags: [])
		XCTAssertTrue(model.element("formulaEditor").disappears(within: 5))

		// `=` on a selected item starts a formula naming it.
		model.item("Planes").click()
		// The key goes to the grid only once the name is selected there.
		XCTAssertTrue(model.waitUntil { model.selectionName == "Planes" }, "Planes not selected")
		model.app.typeText("=")
		XCTAssertTrue(model.element("formulaEditor").appears(within: 5))
		XCTAssertEqual(model.element("formulaEditor").value as? String, "Planes = ")
		model.app.typeKey(.escape, modifierFlags: [])
	}

	/// `Functions…` describes the chosen function and puts a call into the
	/// formula with its first argument selected. The Functions Reference
	/// shows the same descriptions by category.
	@MainActor
	func testFunctionsSheetAndFunctionsReference() throws {
		continueAfterFailure = false
		let model = ModelWindow(model: "travel")
		addTeardownBlock { @MainActor in
			model.app.terminate()
		}
		model.waitForDocument()

		model.element("formula:1").doubleClick()
		let editor = model.element("formulaEditor")
		XCTAssertTrue(editor.appears(within: 5), "No formula editor")
		model.app.typeText("Next Year = ")
		model.element("formulaBar.functions").click()
		let sheet = model.window.sheets.firstMatch
		XCTAssertTrue(sheet.appears(within: 5), "No Functions sheet")
		let search = model.element("functions.search")
		search.click()
		search.typeText("SU")
		let sum = sheet.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH 'SUM(list)' OR value BEGINSWITH 'SUM(list)'")).firstMatch
		XCTAssertTrue(sum.appears(within: 5), "SUM is not listed")
		let sqrt = sheet.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH 'SQRT' OR value BEGINSWITH 'SQRT'")).firstMatch
		XCTAssertFalse(sqrt.exists, "Search did not filter the list")
		sum.click()
		let detail = sheet.descendants(matching: .any).matching(identifier: "functions.detail").firstMatch
		XCTAssertTrue(detail.appears(within: 5), "No description of the chosen function")
		let sumText = detail.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS 'Adds up the values in the list.' OR value CONTAINS 'Adds up the values in the list.'")).firstMatch
		XCTAssertTrue(sumText.appears(within: 5), "No description of SUM")
		model.element("functions.insert").click()
		XCTAssertTrue(sheet.disappears(within: 5), "Sheet stayed open")
		XCTAssertEqual(editor.value as? String, "Next Year = SUM(list)")
		// The placeholder is selected, so typing replaces it.
		model.app.typeText("This Year")
		XCTAssertEqual(editor.value as? String, "Next Year = SUM(This Year)")
		model.app.typeText("\r")

		model.app.menuBars.menuBarItems["Help"].click()
		model.app.menuBars.menuItems["Functions Reference"].click()
		let reference = model.app.windows["Functions Reference"]
		XCTAssertTrue(reference.appears(within: 5), "No Functions Reference window")
		let financial = reference.descendants(matching: .any).matching(NSPredicate(format: "label == 'Financial' OR value == 'Financial'")).firstMatch
		XCTAssertTrue(financial.appears(within: 5), "No Financial category")
		financial.click()
		let payment = reference.descendants(matching: .any).matching(NSPredicate(format: "label == 'PMT' OR value == 'PMT'")).firstMatch
		XCTAssertTrue(payment.appears(within: 5), "PMT is not listed")
		let sine = reference.descendants(matching: .any).matching(NSPredicate(format: "label == 'SIN' OR value == 'SIN'")).firstMatch
		XCTAssertFalse(sine.exists, "The category did not filter the list")
		payment.click()
		let described = reference.descendants(matching: .any).matching(identifier: "functions.detail").firstMatch
		XCTAssertTrue(described.appears(within: 5), "No description in the reference")
		let paymentText = described.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS 'payment per period' OR value CONTAINS 'payment per period'")).firstMatch
		XCTAssertTrue(paymentText.appears(within: 5), "No description of PMT")
		XCTAssertLessThanOrEqual(described.frame.width, 380, "The description column is too wide")
	}
}
