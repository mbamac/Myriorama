// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import XCTest

/// Grouping items, a group summary, collapsing and expanding the group.
final class GroupUITests: XCTestCase {
	@MainActor
	func testGroupWithSummaryCollapseAndExpand() throws {
		continueAfterFailure = false
		// Travel with Country inside it, Hours, and Next Year computed from
		// This Year.
		let model = ModelWindow(model: "countries")
		addTeardownBlock { @MainActor in
			model.app.terminate()
		}
		model.waitForDocument()

		// France and Germany become a group named in place.
		model.item("France").click()
		XCUIElement.perform(withKeyModifiers: .shift) {
			model.item("Germany").click()
		}
		XCTAssertEqual(model.selectionName, "France")
		model.app.typeKey("g", modifierFlags: [.option, .command])
		let editor = model.element("editor")
		XCTAssertTrue(editor.appears(within: 5), "No name field for the group")
		XCTAssertEqual(editor.value as? String, "Group C5")
		model.app.typeText("Europe\r")
		let europe = model.element("group:Europe")
		XCTAssertTrue(europe.appears(within: 5), "No group name")
		XCTAssertEqual(model.selectionName, "Europe")

		// A Total summary with its formula.
		model.app.menuBars.menuBarItems["Worksheet"].click()
		model.app.menuBars.menuItems["Add Group Summary…"].click()
		let add = model.element("groupSummary.add")
		XCTAssertTrue(add.appears(within: 5), "No summary sheet")
		add.click()
		XCTAssertTrue(model.item("Total").appears(within: 5), "No summary item")
		let line = model.element("formula:2")
		XCTAssertTrue(line.appears(within: 5))
		XCTAssertEqual(line.value as? String, "Europe.Total = GROUPSUM(Europe)")
		XCTAssertEqual(model.element("formulaStatus:2").label, "Checked")
		keepScreenshot(of: model, named: "Group with summary")

		// Collapsing leaves the group name and its summary.
		europe.click()
		model.app.menuBars.menuBarItems["Worksheet"].click()
		model.app.menuBars.menuItems["Collapse Group"].click()
		XCTAssertTrue(model.item("France").disappears(within: 5), "France still shown")
		XCTAssertTrue(model.item("Total").exists)
		XCTAssertTrue(model.element("group:Europe").exists)
		XCTAssertEqual(model.element("group:Europe").value as? String, "Collapsed group")
		model.expectValue("Total:This Year:Planes", "745")
		keepScreenshot(of: model, named: "Collapsed group")
		model.app.menuBars.menuBarItems["Worksheet"].click()
		model.app.menuBars.menuItems["Expand Group"].click()
		XCTAssertTrue(model.item("France").appears(within: 5), "France not shown again")

		// A double click on the marker of a collapsed group, on the top edge
		// of its summary's name, expands it.
		model.element("group:Europe").click()
		model.app.menuBars.menuBarItems["Worksheet"].click()
		model.app.menuBars.menuItems["Collapse Group"].click()
		XCTAssertTrue(model.item("France").disappears(within: 5), "France still shown")
		model.item("Total").coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0)).withOffset(CGVector(dx: 0, dy: 1.5)).doubleClick()
		XCTAssertTrue(model.item("France").appears(within: 5), "A double click on the marker did not expand the group")
		XCTAssertFalse(model.element("editor").exists, "A double click on the marker started naming")

		// The total overlaps Next Year on the total's Next Year cells.
		let overlapInfo = model.element("formulaOverlap:2")
		XCTAssertTrue(overlapInfo.appears(within: 5), "No overlap info")
		// Static text shows its words in the value.
		XCTAssertTrue((overlapInfo.value as? String)?.contains("Overlaps formula 1") == true, String(describing: overlapInfo.value))

		// A value typed over a result covers it, with a warning and Undo.
		model.enter("1000", in: "France:Next Year:Planes")
		let message = model.element("statusMessage")
		XCTAssertTrue(message.appears(within: 5), "No warning")
		XCTAssertEqual(message.value as? String, "This value overrides a calculated value.")
		model.app.buttons["Undo"].click()
		model.expectValue("France:Next Year:Planes", "384")

		// Formula Overlap: dragging moves the total first.
		model.element("formula:2").click()
		let overlapButton = model.element("formulaOverlap")
		XCTAssertTrue(overlapButton.appears(within: 5), "No Formula Overlap button")
		overlapButton.click()
		let selectedEntry = model.element("overlapEntry:2")
		XCTAssertTrue(selectedEntry.appears(within: 5), "No Formula Overlap popover")
		keepScreenshot(of: model, named: "Formula Overlap")
		selectedEntry.click(forDuration: 0.3, thenDragTo: model.element("overlapEntry:1"))
		XCTAssertTrue(model.waitUntil { model.element("formula:1").value as? String == "Europe.Total = GROUPSUM(Europe)" }, "The total did not move first")
		model.app.typeKey(.escape, modifierFlags: [])
		XCTAssertEqual(model.element("formula:2").value as? String, "Next Year = This Year * 1.2")
		keepScreenshot(of: model, named: "Priority changed")
	}

	/// Keeps a picture of the window for looking at how names are drawn,
	/// which the assertions cannot check.
	@MainActor
	private func keepScreenshot(of model: ModelWindow, named name: String) {
		let attachment = XCTAttachment(screenshot: model.window.screenshot())
		attachment.name = name
		attachment.lifetime = .keepAlways
		add(attachment)
	}
}
