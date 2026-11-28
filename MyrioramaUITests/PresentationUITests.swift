// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import XCTest

/// A presentation with shapes, a text block and a hotview of the Europe
/// totals that follows the data.
final class PresentationUITests: XCTestCase {
	@MainActor
	func testShapesTextAndHotviewFollowingTheData() throws {
		continueAfterFailure = false
		let model = ModelWindow(arguments: ["-AppleLocale", "en_US"], model: "sample")
		addTeardownBlock { @MainActor in
			model.app.terminate()
		}
		let total = model.item("Total")
		XCTAssertTrue(total.appears(within: 10), "No sample model")

		// A hotview of the Europe totals, in a new presentation.
		total.click()
		XCTAssertEqual(model.selectionName, "Total")
		model.element("toolbar.hotview").click()
		let hotview = model.element("object:1")
		XCTAssertTrue(hotview.appears(within: 5), "No hotview")
		XCTAssertEqual(hotview.label, "Hotview of Travel · Full Report")
		let values = hotview.value as? String ?? ""
		for row in ["Planes:Total: 745, 894", "Trains:Total: 890, 1068", "Automobiles:Total: 535, 642"] {
			XCTAssertTrue(values.contains(row), "\(row) not in \(values)")
		}
		XCTAssertTrue(model.element("presentation:Presentation1").exists, "No presentation in the Browser")

		// A rectangle and an oval drawn with the tools, a text block typed.
		let surface = model.element("presentationSurface")
		XCTAssertTrue(surface.appears(within: 5))
		func point(_ x: CGFloat, _ y: CGFloat) -> XCUICoordinate {
			surface.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: x, dy: y))
		}
		model.element("toolbar.tool.rectangle").click()
		point(80, 300).click(forDuration: 0.1, thenDragTo: point(180, 360))
		let rectangle = model.element("object:2")
		XCTAssertTrue(rectangle.appears(within: 5), "No rectangle")
		XCTAssertEqual(rectangle.label, "Rectangle")
		XCTAssertEqual(model.selectionName, "Rectangle")
		model.element("toolbar.tool.oval").click()
		point(220, 300).click(forDuration: 0.1, thenDragTo: point(300, 360))
		XCTAssertTrue(model.element("object:3").appears(within: 5), "No oval")
		XCTAssertEqual(model.element("object:3").label, "Oval")
		model.element("toolbar.tool.text").click()
		point(80, 420).click()
		let editor = model.element("textBlockEditor")
		XCTAssertTrue(editor.appears(within: 5), "No text field")
		model.app.typeText("Agenda")
		point(400, 520).click()
		let text = model.element("object:4")
		XCTAssertTrue(text.appears(within: 5), "No text block")
		XCTAssertEqual(text.label, "Text Block")
		XCTAssertTrue((text.value as? String ?? "").hasPrefix("Agenda"), "\(text.value ?? "")")

		// Dragging moves the rectangle; an arrow key nudges it.
		let before = rectangle.value as? String ?? ""
		point(130, 330).click(forDuration: 0.1, thenDragTo: point(170, 330))
		XCTAssertTrue(model.waitUntil { (rectangle.value as? String ?? "") != before }, "The rectangle did not move: \(before)")
		keepScreenshot(of: model, named: "Presentation")

		// The hotview follows a change of the data.
		model.element("view:Travel:Full Report").click()
		model.enter("500", in: "France:This Year:Planes")
		model.element("presentation:Presentation1").click()
		XCTAssertTrue(model.waitUntil { (model.element("object:1").value as? String ?? "").contains("Planes:Total: 925, 1110") }, "The hotview did not follow: \(model.element("object:1").value ?? "")")
	}

	@MainActor
	private func keepScreenshot(of model: ModelWindow, named name: String) {
		let attachment = XCTAttachment(screenshot: model.window.screenshot())
		attachment.name = name
		attachment.lifetime = .keepAlways
		add(attachment)
	}
}
