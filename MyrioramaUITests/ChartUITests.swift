// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import XCTest

/// A chart of the Europe totals: made from the selection, its title typed
/// on the chart, a legend label and the type changed in the inspector.
final class ChartUITests: XCTestCase {
	@MainActor
	func testChartOfTheEuropeTotalsChangesTitleLegendAndType() throws {
		continueAfterFailure = false
		let model = ModelWindow(arguments: ["-AppleLocale", "en_US"], model: "sample")
		addTeardownBlock { @MainActor in
			model.app.terminate()
		}
		let total = model.item("Total")
		XCTAssertTrue(total.appears(within: 10), "No sample model")

		// Create > Chart with the row item Total selected: a series for each
		// kind of travel, the years along the X axis.
		total.click()
		model.app.menuBars.menuBarItems["Create"].click()
		model.app.menuBars.menuBarItems["Create"].menus.firstMatch.menuItems["Chart"].click()
		let chart = model.element("object:1")
		XCTAssertTrue(chart.appears(within: 5), "No chart")
		XCTAssertEqual(chart.label, "Chart of Travel · Full Report")
		XCTAssertEqual(model.selectionName, "Chart")
		let values = chart.value as? String ?? ""
		XCTAssertTrue(values.hasPrefix("Bar, Full Report."), values)
		for series in ["Planes: 745, 894", "Trains: 890, 1068", "Automobiles: 535, 642"] {
			XCTAssertTrue(values.contains(series), "\(series) not in \(values)")
		}
		keepScreenshot(of: model, named: "Bar chart")

		// A double click on the title opens it for typing. The chart stands
		// 24 pt into the page, which lies 32 pt into the surface; its title
		// is centred at the top.
		let surface = model.element("presentationSurface")
		surface.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: 56 + 180, dy: 56 + 16)).doubleClick()
		let titleField = model.element("chartLabelEditor")
		XCTAssertTrue(titleField.appears(within: 5), "No title field")
		XCTAssertTrue(model.waitUntil { (titleField.value(forKey: "hasKeyboardFocus") as? Bool) == true }, "The title field has no keyboard")
		titleField.typeKey("a", modifierFlags: .command)
		titleField.typeText("Europe totals\r")
		XCTAssertTrue(model.waitUntil { (chart.value as? String ?? "").hasPrefix("Bar, Europe totals.") }, "Title: \(chart.value ?? "")")

		// The inspector's Chart page: a label of the legend and the type.
		model.app.typeKey("i", modifierFlags: [.option, .command])
		let page = model.window.radioButtons["Chart"]
		XCTAssertTrue(page.appears(within: 5), "No Chart page")
		page.click()
		let label = model.element("chart.entryLabel")
		XCTAssertTrue(label.appears(within: 5), "No label field")
		label.click()
		label.typeText("Air\r")
		XCTAssertTrue(model.waitUntil { (chart.value as? String ?? "").contains("Air: 745, 894") }, "Legend label: \(chart.value ?? "")")
		model.element("chart.type.horizontalBar").click()
		XCTAssertTrue(model.waitUntil { (chart.value as? String ?? "").hasPrefix("Horizontal Bar, Europe totals.") }, "Type: \(chart.value ?? "")")
		keepScreenshot(of: model, named: "Horizontal bar chart")
	}

	@MainActor
	private func keepScreenshot(of model: ModelWindow, named name: String) {
		let attachment = XCTAttachment(screenshot: model.window.screenshot())
		attachment.name = name
		attachment.lifetime = .keepAlways
		add(attachment)
	}
}
