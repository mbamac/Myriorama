// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import XCTest

/// The About window: opening from the program menu, its layout (and a
/// picture in dark appearance), closing with its button, Esc and a click in
/// a document window, and its absence from the Window menu.
final class AboutUITests: XCTestCase {
	@MainActor
	func testAboutOpensFromTheProgramMenuAndCloses() throws {
		continueAfterFailure = false
		for appearance in ["light", "dark"] {
			let model = ModelWindow(appearance: appearance)
			model.waitForDocument()
			let app = model.app
			let close = app.buttons["about.close"]

			openAbout(app)
			XCTAssertTrue(close.appears(within: 5), "About did not open")
			let about = app.windows["about"]
			XCTAssertEqual(about.frame.size, CGSize(width: 485, height: 300), "About size")
			XCTAssertTrue(app.staticTexts["about.version"].exists)
			let licensing = app.buttons["about.licensing"]
			XCTAssertTrue(licensing.exists)
			let shot = XCTAttachment(screenshot: about.screenshot())
			shot.name = "About (\(appearance))"
			shot.lifetime = .keepAlways
			add(shot)
			// The behaviour does not depend on the appearance; the dark one
			// is only looked at.
			if appearance == "dark" {
				app.terminate()
				continue
			}

			// Neither About nor License is listed in the Window menu.
			let windowMenu = app.menuBars.menuBarItems["Window"]
			windowMenu.click()
			XCTAssertFalse(windowMenu.menus.menuItems["About Myriorama"].exists, "About in the Window menu")
			XCTAssertFalse(windowMenu.menus.menuItems["License"].exists, "License in the Window menu")
			app.typeKey(.escape, modifierFlags: [])

			// Esc closes it.
			if !close.exists {
				openAbout(app)
				XCTAssertTrue(close.appears(within: 5))
			}
			app.typeKey(.escape, modifierFlags: [])
			XCTAssertTrue(close.disappears(within: 5), "Esc did not close About")

			// A click in the document window closes it.
			openAbout(app)
			XCTAssertTrue(close.appears(within: 5))
			// About is the first window now; the cell is looked up in every window.
			app.descendants(matching: .any).matching(identifier: "cell:Item B1:Item A1").firstMatch.click()
			XCTAssertTrue(close.disappears(within: 5), "A click in the document window did not close About")

			// So does its own button.
			openAbout(app)
			XCTAssertTrue(close.appears(within: 5))
			close.click()
			XCTAssertTrue(close.disappears(within: 5), "The close button did not close About")

			// Licensing opens the license and closes About; Esc and ⌘W close the license.
			let text = app.descendants(matching: .any)["license.text"]
			for closing in ["escape", "command-w"] {
				openAbout(app)
				XCTAssertTrue(close.appears(within: 5))
				XCTAssertTrue(licensing.isEnabled, "The program has no license file")
				licensing.click()
				XCTAssertTrue(text.appears(within: 5), "License did not open")
				XCTAssertTrue(close.disappears(within: 5), "About stayed open with the license")
				if closing == "escape" {
					app.typeKey(.escape, modifierFlags: [])
				} else {
					app.typeKey("w", modifierFlags: .command)
				}
				XCTAssertTrue(text.disappears(within: 5), "\(closing) did not close the license")
			}
			app.terminate()
		}
	}

	@MainActor
	private func openAbout(_ app: XCUIApplication) {
		app.menuBars.menuBarItems["Myriorama"].click()
		app.menuBars.menuBarItems["Myriorama"].menus.menuItems["About Myriorama"].click()
	}
}
