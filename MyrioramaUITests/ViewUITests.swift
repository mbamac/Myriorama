// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import XCTest

/// Views of the sample model: deleting and making a view, hiding items
/// behind a marker and showing them again, renaming in the Browser.
final class ViewUITests: XCTestCase {
	@MainActor
	func testViewsHiddenItemsAndTheBrowser() throws {
		continueAfterFailure = false
		let model = ModelWindow()
		addTeardownBlock { @MainActor in
			model.app.terminate()
		}
		// `Open Sample Model` opens the sample as a further document with two
		// views.
		model.waitForDocument()
		model.app.menuBars.menuBarItems["Help"].click()
		model.app.menuBars.menuItems["Open Sample Model"].click()
		XCTAssertTrue(model.waitUntil(timeout: 10) { model.element("view:Travel:View2").exists }, "No sample model")

		// Its second view hides Canada and Japan behind a marker.
		model.element("view:Travel:View2").click()
		XCTAssertTrue(model.item("Canada").disappears(within: 5), "Canada shown in View2")
		XCTAssertTrue(model.element("marker:Country:Canada,Japan").appears(within: 5), "No marker")
		keepScreenshot(of: model, named: "Sample View2")

		// Deleted and made again from the first view.
		model.element("view:Travel:View2").rightClick()
		model.contextMenuItem("Delete").click()
		XCTAssertTrue(model.element("view:Travel:View2").disappears(within: 5), "View2 not deleted")
		XCTAssertTrue(model.item("Canada").appears(within: 5))
		model.app.menuBars.menuBarItems["Create"].click()
		model.app.menuBars.menuItems["View"].click()
		XCTAssertTrue(model.element("view:Travel:View1").appears(within: 5), "No new view")
		model.item("Canada").click()
		XCUIElement.perform(withKeyModifiers: .shift) {
			model.item("Japan").click()
		}
		model.app.typeKey("h", modifierFlags: [.shift, .command])
		XCTAssertTrue(model.item("Canada").disappears(within: 5), "Canada not hidden")
		XCTAssertFalse(model.item("Japan").exists)
		XCTAssertTrue(model.element("marker:Country:Canada,Japan").appears(within: 5), "No marker after hiding")

		// Renaming the worksheet renames the entries of both views.
		model.element("worksheet:Travel").rightClick()
		model.contextMenuItem("Rename").click()
		let field = model.element("browser.rename")
		XCTAssertTrue(field.appears(within: 5), "No name field")
		field.typeKey("a", modifierFlags: .command)
		field.typeText("Trips\r")
		XCTAssertTrue(model.element("view:Trips:View1").appears(within: 5), "Worksheet not renamed")
		XCTAssertTrue(model.element("view:Trips:Full Report").exists)
		model.element("view:Trips:Full Report").rightClick()
		model.contextMenuItem("Rename").click()
		XCTAssertTrue(field.appears(within: 5))
		field.typeKey("a", modifierFlags: .command)
		field.typeText("Report\r")
		XCTAssertTrue(model.element("view:Trips:Report").appears(within: 5), "View not renamed")

		// A double click on the marker shows Canada and Japan again.
		let marker = model.element("marker:Country:Canada,Japan")
		XCTAssertTrue(marker.appears(within: 5))
		marker.doubleClick()
		XCTAssertTrue(model.item("Canada").appears(within: 5), "The marker did not show Canada")
		XCTAssertTrue(model.item("Japan").exists)
	}

	@MainActor
	private func keepScreenshot(of model: ModelWindow, named name: String) {
		let attachment = XCTAttachment(screenshot: model.window.screenshot())
		attachment.name = name
		attachment.lifetime = .keepAlways
		add(attachment)
	}
}
