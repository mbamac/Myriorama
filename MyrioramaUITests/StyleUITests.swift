// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import XCTest

/// Formats from typed entries, the status bar and the inspector, emphasis
/// shortcuts, `Edit Formats…` and the toolbar of a second window.
final class StyleUITests: XCTestCase {
	@MainActor
	func testFormatsStylesAndTheToolbar() throws {
		continueAfterFailure = false
		// Entries are read in the notation of the region.
		let model = ModelWindow(arguments: ["-AppleLocale", "en_US"])
		addTeardownBlock { @MainActor in
			model.app.terminate()
		}
		model.waitForDocument()
		let cellName = "Item B1:Item A1"

		// A typed amount keeps its currency and places.
		model.enter("$252.85", in: cellName)
		model.cell(cellName).click()
		let format = model.element("status.format")
		XCTAssertTrue(format.appears(within: 5))
		XCTAssertTrue(model.waitUntil { (format.title + (format.value as? String ?? "") + format.label).contains("Currency") }, "Status bar format: \(format.debugDescription)")

		// The status bar's format menu: Percent.
		format.click()
		let percent = model.contextMenuItem("Percent")
		XCTAssertTrue(percent.appears(within: 5))
		percent.click()
		// Percent takes the place of currency; the places stay.
		model.expectValue(cellName, "25285.00%")

		// ⌘B and ⌘I switch emphasis; the toolbar shows it.
		let bold = model.element("toolbar.bold")
		XCTAssertTrue(bold.appears(within: 5))
		model.app.typeKey("b", modifierFlags: .command)
		XCTAssertTrue(model.waitUntil { (bold.value as? Int ?? 0) == 1 || (bold.value as? String) == "1" }, "Bold not on: \(bold.debugDescription)")

		// The inspector's Style page: a larger font shows in the status bar.
		model.app.typeKey("i", modifierFlags: [.option, .command])
		let size = model.element("style.fontSize")
		XCTAssertTrue(size.appears(within: 5), "No font size on the Style page")
		size.doubleClick()
		size.typeKey("a", modifierFlags: .command)
		size.typeText("18\r")
		let font = model.element("status.font")
		XCTAssertTrue(model.waitUntil { (font.title + (font.value as? String ?? "") + font.label).contains("18") }, "Status bar font: \(font.debugDescription)")

		// Edit Formats: a code is added.
		model.cell(cellName).click()
		let worksheetMenu = model.app.menuBars.menuBarItems["Worksheet"]
		worksheetMenu.click()
		// The command stands in the Worksheet menu and in the format submenus.
		worksheetMenu.menus.firstMatch.children(matching: .menuItem)["Edit Formats…"].click()
		let field = model.element("formats.new")
		XCTAssertTrue(field.appears(within: 5))
		field.click()
		field.typeText("0.000")
		XCTAssertTrue(model.element("formats.preview").appears(within: 5))
		model.element("formats.add").click()
		model.element("formats.done").click()
		XCTAssertTrue(field.disappears(within: 5))
		format.click()
		model.contextMenuItem("Custom").hover()
		let added = model.contextMenuItem("0.000")
		XCTAssertTrue(added.appears(within: 5), "The new format is not in the Custom menu")
		added.click()
		model.expectValue(cellName, "252.850")

		// A second document opens as a tab of the window; its toolbar has
		// the style items too, and the program keeps running.
		model.app.typeKey("n", modifierFlags: .command)
		XCTAssertTrue(model.waitUntil(timeout: 10) { model.app.windows.firstMatch.title.contains("Untitled 2") }, "No second document: \(model.app.windows.firstMatch.title)")
		XCTAssertTrue(model.element("toolbar.bold").appears(within: 5))
		XCTAssertEqual(model.app.state, .runningForeground)
	}
}
