// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import XCTest

/// Page Setup… with the program's fields and Print… to a PDF file.
final class PrintingUITests: XCTestCase {
	@MainActor
	func testPageSetupFitsTheViewAndPrintGivesItsPages() throws {
		continueAfterFailure = false
		// The sandboxed program prints into its own temporary folder, which
		// the test cannot read; the program shows the pages of the file it
		// wrote in an element of its own.
		let name = "MyrioramaUITests-\(UUID().uuidString).pdf"
		let model = ModelWindow(arguments: ["-AppleLocale", "en_US", "-printToFile", name], model: "sample")
		addTeardownBlock { @MainActor in
			model.app.terminate()
		}
		XCTAssertTrue(model.item("Total").appears(within: 10), "No sample model")

		// Page Setup…: the program's fields lie in the system's sheet under
		// a disclosure triangle with the program's name.
		model.app.typeKey("p", modifierFlags: [.shift, .command])
		let fit = model.app.checkBoxes["pageSetup.fitToPage"]
		let disclosure = model.window.sheets.firstMatch.disclosureTriangles.firstMatch
		XCTAssertTrue(disclosure.appears(within: 5), "No page setup sheet")
		// The system remembers whether the triangle was open.
		if !fit.exists {
			disclosure.click()
		}
		XCTAssertTrue(fit.appears(within: 5), "No Fit to page")
		// Margins in the program's units: points in the tests.
		XCTAssertEqual(model.app.textFields["pageSetup.margin.top"].value as? String, "72")
		fit.click()
		keepScreenshot(of: model, named: "Page setup")
		model.window.sheets.firstMatch.buttons["OK"].click()
		// The name of the step is checked by the session tests; the menu
		// item's title in accessibility stays "Undo".
		model.app.menuBars.menuBarItems["Edit"].click()
		XCTAssertTrue(model.waitUntil { model.app.menuItems["undo:"].isEnabled }, "Page setup was no Undo step")
		model.app.typeKey(.escape, modifierFlags: [])

		// Print… writes the view: one page of data, one of formulas.
		model.app.typeKey("p", modifierFlags: .command)
		let pages = model.element("printedPages")
		XCTAssertTrue(pages.appears(within: 20), "No PDF")
		XCTAssertEqual(pages.value as? String, "2")
	}

	@MainActor
	private func keepScreenshot(of model: ModelWindow, named name: String) {
		let attachment = XCTAttachment(screenshot: model.app.screenshot())
		attachment.name = name
		attachment.lifetime = .keepAlways
		add(attachment)
	}
}
