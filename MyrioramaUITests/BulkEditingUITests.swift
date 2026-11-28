// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import AppKit
import XCTest

/// Copying between the program and the text clipboard of other programs,
/// Data Fill and Sort Items through their sheets.
final class BulkEditingUITests: XCTestCase {
	@MainActor
	func testClipboardTextDataFillAndSortItems() throws {
		continueAfterFailure = false
		// The test uses the system clipboard; what was on it comes back.
		let pasteboard = NSPasteboard.general
		let savedText = pasteboard.string(forType: .string)
		addTeardownBlock {
			pasteboard.clearContents()
			if let savedText {
				pasteboard.setString(savedText, forType: .string)
			}
		}
		let model = ModelWindow(model: "soda")
		addTeardownBlock { @MainActor in
			model.app.terminate()
		}
		model.waitForDocument()

		// Copy: tab-separated text for other programs.
		model.cell("Q1:Cola").click()
		XCUIElement.perform(withKeyModifiers: .shift) {
			model.cell("Q2:Cola").click()
		}
		model.app.typeKey("c", modifierFlags: .command)
		XCTAssertTrue(model.waitUntil { pasteboard.string(forType: .string) == "1\t2" }, "Clipboard text: \(pasteboard.string(forType: .string) ?? "none")")

		// Paste: text of another program from the active cell.
		pasteboard.clearContents()
		pasteboard.setString("10\t20\n30\t40\n", forType: .string)
		model.cell("Q1:Cola").click()
		model.app.typeKey("v", modifierFlags: .command)
		model.expectValue("Q1:Cola", "10")
		model.expectValue("Q2:Rootbeer", "40")
		keepScreenshot(model, "After paste")

		// Data Fill by column from 5.
		model.cell("Q1:Cola").click()
		XCUIElement.perform(withKeyModifiers: .shift) {
			model.cell("Q2:Rootbeer").click()
		}
		model.app.menuBars.menuBarItems["Worksheet"].click()
		model.app.menuItems["Data Fill…"].click()
		let start = model.element("dataFill.start")
		XCTAssertTrue(start.appears(within: 5), "No Data Fill sheet")
		start.click()
		start.typeText("5")
		keepScreenshot(model, "Data Fill sheet")
		model.element("dataFill.fill").click()
		XCTAssertTrue(start.disappears(within: 5), "The sheet stayed open")
		model.expectValue("Q1:Cola", "5")
		model.expectValue("Q2:Rootbeer", "8")

		// Paste Special: Q1:Cola (5) added to Q2:Rootbeer (8).
		model.cell("Q1:Cola").click()
		model.app.typeKey("c", modifierFlags: .command)
		model.cell("Q2:Rootbeer").click()
		model.app.typeKey("v", modifierFlags: [.option, .command])
		let pasteButton = model.element("pasteSpecial.paste")
		XCTAssertTrue(pasteButton.appears(within: 5), "No Paste Special sheet")
		model.element("pasteSpecial.operation").descendants(matching: .any)["Add to existing values"].firstMatch.click()
		keepScreenshot(model, "Paste Special sheet")
		pasteButton.click()
		XCTAssertTrue(pasteButton.disappears(within: 5))
		model.expectValue("Q2:Rootbeer", "13")

		// Sort Items by cell contents, descending: Rootbeer (7) before Cola (5).
		model.item("Cola").click()
		XCUIElement.perform(withKeyModifiers: .shift) {
			model.item("Rootbeer").click()
		}
		model.app.menuBars.menuBarItems["Worksheet"].click()
		model.app.menuItems["Sort Items…"].click()
		let sort = model.element("sort.sort")
		XCTAssertTrue(sort.appears(within: 5), "No Sort Items sheet")
		let direction = model.element("sort.direction1")
		direction.descendants(matching: .any)["Descending"].firstMatch.click()
		keepScreenshot(model, "Sort Items sheet")
		sort.click()
		XCTAssertTrue(sort.disappears(within: 5))
		XCTAssertTrue(model.waitUntil { model.item("Rootbeer").frame.minY < model.item("Cola").frame.minY }, "Rootbeer is not above Cola")

		// Option-drag the selected Rootbeer below Cola.
		model.item("Rootbeer").click()
		let rootbeer = model.item("Rootbeer").coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
		let belowCola = model.item("Cola").coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.85))
		XCUIElement.perform(withKeyModifiers: .option) {
			rootbeer.click(forDuration: 0.5, thenDragTo: belowCola)
		}
		XCTAssertTrue(model.waitUntil { model.item("Cola").frame.minY < model.item("Rootbeer").frame.minY }, "Rootbeer did not move below Cola")
		keepScreenshot(model, "After moving with Option")
	}

	/// A picture of the window kept with the result, to look at the sheets
	/// and the grid.
	@MainActor
	private func keepScreenshot(_ model: ModelWindow, _ name: String) {
		let shot = XCTAttachment(screenshot: model.window.screenshot())
		shot.name = name
		shot.lifetime = .keepAlways
		add(shot)
	}
}
