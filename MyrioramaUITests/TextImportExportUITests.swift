// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import XCTest

/// `File > Import Text…` into a new model and `File > Export Text…` of it
/// back to a text file.
final class TextImportExportUITests: XCTestCase {
	@MainActor
	func testImportIntoNewModelAndExport() throws {
		continueAfterFailure = false
		let directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
		try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
		let source = directory.appending(path: "Import.txt")
		try Data("XXX*Jan*Feb*Mar\nSales*$6,000*$6,500*$7,000\nCosts*$4,000*$4,000*$5,000\nProfits\n".utf8).write(to: source)

		// The sheets' remembered choices are injected like the settings.
		let model = ModelWindow(arguments: [
			"-AppleLocale", "en_US", "-importDelimiter", "tab", "-importOtherDelimiter", "", "-exportDelimiter", "tab",
			"-exportOtherDelimiter", "", "-exportItemNames", "YES", "-exportFormattedValues", "NO", "-exportViewSeparator", "NO",
		])
		addTeardownBlock { @MainActor in
			model.app.terminate()
		}
		model.waitForDocument()

		// The open panel, then the sheet.
		model.app.menuBars.menuBarItems["File"].click()
		model.app.menuItems["Import Text…"].click()
		// The panel of `Import Text…` is a sheet of the window, unlike the
		// panel of `File > Open`.
		let panel = model.window.sheets.firstMatch
		XCTAssertTrue(model.waitUntil(timeout: 10) { panel.exists || model.app.windows["open-panel"].exists }, "No open panel")
		model.app.typeKey("g", modifierFlags: [.command, .shift])
		model.typePath(source.path)
		model.app.typeKey(.return, modifierFlags: [])
		let firstRow = model.element("importText.firstRow")
		XCTAssertTrue(firstRow.appears(within: 10), "No Import Text sheet")

		// Tab finds one field per record: no names suggested.
		XCTAssertEqual(firstRow.value as? Int, 0)
		model.element("importText.delimiter").click()
		model.app.menuItems["Other"].click()
		let other = model.element("importText.other")
		other.click()
		other.typeText("*")
		XCTAssertTrue(model.waitUntil { firstRow.value as? Int == 1 }, "First row not suggested for names")
		XCTAssertEqual(model.element("importText.firstColumn").value as? Int, 1)
		keepScreenshot(model, "Import Text sheet")
		model.element("importText.import").click()

		// The new document's window comes to the front.
		XCTAssertTrue(model.cell("Jan:Sales").appears(within: 10), "No imported model")
		model.expectValue("Jan:Sales", "$6,000")
		keepScreenshot(model, "Imported model")

		// Export with the defaults: item names, raw values, tabs.
		model.app.menuBars.menuBarItems["File"].click()
		model.app.menuItems["Export Text…"].click()
		let export = model.element("exportText.export")
		XCTAssertTrue(export.appears(within: 10), "No Export Text sheet")
		keepScreenshot(model, "Export Text sheet")
		export.click()
		let name = model.app.textFields["saveAsNameTextField"]
		XCTAssertTrue(name.appears(within: 10), "No save panel")
		XCTAssertEqual(name.value as? String, "Untitled.tsv")
		model.app.typeKey("g", modifierFlags: [.command, .shift])
		model.typePath(directory.path)
		name.click()
		name.typeKey("a", modifierFlags: .command)
		name.typeText("Export.tsv\r")
		let target = directory.appending(path: "Export.tsv")
		XCTAssertTrue(model.waitUntil(timeout: 10) { FileManager.default.fileExists(atPath: target.path) }, "Nothing exported")
		XCTAssertTrue(export.disappears(within: 5), "The sheet stayed open")
		let text = try String(contentsOf: target, encoding: .utf8)
		XCTAssertEqual(text, "Category A\tJan\tFeb\tMar\nSales\t6000\t6500\t7000\nCosts\t4000\t4000\t5000\nProfits\t\t\t\n")
	}

	@MainActor
	private func keepScreenshot(_ model: ModelWindow, _ name: String) {
		let shot = XCTAttachment(screenshot: model.window.screenshot())
		shot.name = name
		shot.lifetime = .keepAlways
		add(shot)
	}
}
