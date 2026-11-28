// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import AppKit
import XCTest

/// Creating items, entering data, saving, closing and opening a model.
final class MyrioramaUITests: XCTestCase {
	@MainActor
	func testCreatingItemsEnteringDataSavingAndReopening() throws {
		continueAfterFailure = false
		let directory = FileManager.default.temporaryDirectory.appending(path: "MyrioramaUITests-\(UUID().uuidString)")
		try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
		addTeardownBlock {
			try? FileManager.default.removeItem(at: directory)
		}
		let model = ModelWindow()
		addTeardownBlock { @MainActor in
			model.app.terminate()
		}
		model.waitForDocument()
		XCTAssertEqual(model.windowSize, CGSize(width: 1200, height: 800), "New window size")
		XCTAssertTrue(model.element("tile:Category A").exists)
		XCTAssertTrue(model.element("tile:Category B").exists)
		XCTAssertTrue(model.cell("Item B1:Item A1").isSelected)
		XCTAssertTrue(model.element("formula:1").exists, "Formula pane shows no line 1")
		XCTAssertFalse(model.element("formula:2").exists)

		model.rename("Item A1", to: "Planes")
		model.rename("Item B1", to: "This Year")
		model.item("This Year").click()
		model.app.typeKey(.return, modifierFlags: [])
		XCTAssertTrue(model.item("Item B2").appears(within: 5))
		model.app.typeText("Next Year\r")
		XCTAssertTrue(model.item("Next Year").appears(within: 5))
		model.addItem(after: "Planes", named: "Trains")
		model.addItem(after: "Trains", named: "Automobiles")

		model.cell("This Year:Planes").click()
		model.app.typeText("740")
		model.app.typeKey(.downArrow, modifierFlags: [])
		model.app.typeText("140")
		model.app.typeKey(.downArrow, modifierFlags: [])
		model.app.typeText("640\r")

		// Backspace empties a selected cell and deletes a selected item.
		model.cell("Next Year:Planes").click()
		model.app.typeText("5\r")
		model.expectValue("Next Year:Planes", "5")
		model.app.typeKey(.delete, modifierFlags: [])
		model.expectValue("Next Year:Planes", "")
		model.addItem(after: "Automobiles", named: "Boats")
		model.item("Boats").click()
		model.app.typeKey(.delete, modifierFlags: [])
		XCTAssertTrue(model.item("Boats").disappears(within: 5), "Backspace did not delete the item")

		let file = directory.appending(path: "Travel.myriorama")
		model.save(as: file)
		model.app.typeKey("w", modifierFlags: .command)
		XCTAssertTrue(model.cell("This Year:Planes").disappears(within: 10))

		model.open(file)
		model.expectValue("This Year:Planes", "740")
		model.expectValue("This Year:Trains", "140")
		model.expectValue("This Year:Automobiles", "640")
		XCTAssertTrue(model.item("Next Year").exists)
	}

	/// Characters typed into the open editor go where the insertion point
	/// is, and characters outside ASCII arrive whole.
	@MainActor
	func testTypingInsideTheEditor() throws {
		continueAfterFailure = false
		let model = ModelWindow()
		addTeardownBlock { @MainActor in
			model.app.terminate()
		}
		model.waitForDocument()

		model.enter("ab", in: "Item B1:Item A1")
		model.expectValue("Item B1:Item A1", "ab")
		model.cell("Item B1:Item A1").click()
		model.app.typeKey(.F2, modifierFlags: [])
		XCTAssertTrue(model.element("editor").appears(within: 5))
		model.app.typeKey(.leftArrow, modifierFlags: [])
		model.app.typeText("żółć ę")
		model.app.typeKey(.return, modifierFlags: [])
		model.expectValue("Item B1:Item A1", "ażółć ęb")

		model.item("Item A1").click()
		model.app.typeKey(.F2, modifierFlags: [])
		XCTAssertTrue(model.element("editor").appears(within: 5))
		model.app.typeKey(.leftArrow, modifierFlags: [])
		model.app.typeKey(.leftArrow, modifierFlags: [])
		model.app.typeText("Ą")
		model.app.typeKey(.return, modifierFlags: [])
		XCTAssertTrue(model.item("Item ĄA1").appears(within: 5), "The name was not edited at the insertion point")
	}
}

/// Categories, pivoting, pages and keyboard navigation.
final class StructureUITests: XCTestCase {
	@MainActor
	func testCategoriesPivotPagesAndKeys() throws {
		continueAfterFailure = false
		let model = ModelWindow()
		addTeardownBlock { @MainActor in
			model.app.terminate()
		}
		model.waitForDocument()
		model.rename("Item A1", to: "Planes")
		model.rename("Item B1", to: "This Year")
		model.addItem(after: "This Year", named: "Next Year")

		// Dragging two rows down in the worksheet grid below the last row adds
		// two items in one step.
		let planes = model.cell("This Year:Planes")
		let start = planes.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).withOffset(CGVector(dx: 0, dy: 18))
		start.click(forDuration: 0.3, thenDragTo: start.withOffset(CGVector(dx: 0, dy: 18)))
		XCTAssertTrue(model.item("Item A2").appears(within: 5), "Dragging in the worksheet grid added no item")
		XCTAssertTrue(model.item("Item A3").exists)
		XCTAssertFalse(model.item("Item A4").exists)
		model.rename("Item A2", to: "Trains")
		model.rename("Item A3", to: "Automobiles")

		// Categories: renaming tiles, adding Country outside Travel.
		model.tile("Category A").click()
		model.app.typeText("Travel\r")
		XCTAssertTrue(model.tile("Travel").appears(within: 5))
		model.tile("Category B").click()
		model.app.typeText("Hours\r")
		XCTAssertTrue(model.tile("Hours").appears(within: 5))
		model.tile("Travel").click()
		model.app.typeKey(.return, modifierFlags: [])
		XCTAssertTrue(model.element("editor").appears(within: 5))
		model.app.typeText("Country\r")
		XCTAssertTrue(model.tile("Country").appears(within: 5))
		XCTAssertTrue(model.waitUntil { model.tile("Country").frame.minX < model.tile("Travel").frame.minX }, "Country is not outside Travel")
		model.rename("Item C1", to: "Canada")
		model.addItem(after: "Canada", named: "France")
		model.addItem(after: "France", named: "Germany")
		// Data the pivot and the pages are checked with.
		model.enter("320", in: "France:This Year:Planes")
		model.enter("460", in: "France:This Year:Trains")
		model.cell("France:This Year:Trains").click()
		XCTAssertEqual(model.selectionName, "France:This Year:Trains")
		// The grid's name belongs to its scroll area, not to every cell.
		XCTAssertNotEqual(model.cell("France:This Year:Trains").label, "Data")

		// Keyboard navigation.
		model.app.typeKey(.home, modifierFlags: [])
		XCTAssertTrue(model.cell("Canada:This Year:Planes").isSelected, "Home")
		model.app.typeKey(.end, modifierFlags: [])
		XCTAssertTrue(model.cell("Germany:Next Year:Automobiles").isSelected, "End")
		model.app.typeKey(.leftArrow, modifierFlags: [])
		model.app.typeKey(.leftArrow, modifierFlags: [])
		XCTAssertEqual(model.selectionName, "Automobiles", "Arrow into the row names")
		model.app.typeKey(.leftArrow, modifierFlags: [])
		XCTAssertEqual(model.selectionName, "Germany", "Arrow to the outer level")

		// Pivot: Travel dragged into the columns before Hours.
		let hours = model.tile("Hours")
		model.tile("Travel").coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).click(forDuration: 0.3, thenDragTo: hours.coordinate(withNormalizedOffset: CGVector(dx: 0.1, dy: 0.5)))
		XCTAssertTrue(model.waitUntil { abs(model.tile("Travel").frame.midY - model.tile("Hours").frame.midY) < 2 }, "Travel did not move to the columns")
		XCTAssertTrue(model.waitUntil { model.tile("Travel").frame.minX < model.tile("Hours").frame.minX }, "Travel is not outside Hours")
		model.expectValue("France:This Year:Trains", "460")

		// Travel to the page area: one page at a time.
		let pageArea = model.element("selectAll").coordinate(withNormalizedOffset: CGVector(dx: 0.2, dy: 0)).withOffset(CGVector(dx: 0, dy: -13))
		model.tile("Travel").coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).click(forDuration: 0.3, thenDragTo: pageArea)
		XCTAssertTrue(model.element("page:Travel").appears(within: 5), "No page menu for Travel")
		model.expectValue("France:This Year:Planes", "320")
		// Cell accessibility elements are rebuilt shortly after a change.
		XCTAssertTrue(model.cell("France:This Year:Trains").disappears(within: 5), "Trains still shown after the pivot")
		model.element("nextPage:Travel").click()
		model.expectValue("France:This Year:Trains", "460")
	}
}

/// Toolbar, the context menu of item names and dragging along names.
final class NameCommandsUITests: XCTestCase {
	@MainActor
	func testToolbarNameMenuAndDraggingAlongNames() throws {
		continueAfterFailure = false
		let model = ModelWindow()
		addTeardownBlock { @MainActor in
			model.app.terminate()
		}
		model.waitForDocument()

		// Toolbar: Add Item after the selected name, Add Category.
		model.item("Item A1").click()
		model.element("toolbar.addItem").click()
		XCTAssertTrue(model.element("editor").appears(within: 5), "Add Item in the toolbar did not start naming")
		model.app.typeText("Trains\r")
		XCTAssertTrue(model.item("Trains").appears(within: 5))
		model.element("toolbar.addCategory").click()
		XCTAssertTrue(model.element("editor").appears(within: 5), "Add Category in the toolbar did not start naming")
		model.app.typeKey(.escape, modifierFlags: [])
		XCTAssertTrue(model.tile("Category C").appears(within: 5))
		model.app.typeKey("z", modifierFlags: .command)
		XCTAssertTrue(model.tile("Category C").disappears(within: 5))

		// Context menu on a name outside the selection acts on that name.
		model.item("Item A1").click()
		model.item("Trains").rightClick()
		let before = model.contextMenuItem("Add Item Before")
		XCTAssertTrue(before.exists, "No context menu on the name")
		before.click()
		XCTAssertTrue(model.element("editor").appears(within: 5))
		model.app.typeText("Planes\r")
		XCTAssertTrue(model.item("Planes").appears(within: 5))
		XCTAssertTrue(model.waitUntil { model.item("Item A1").frame.maxY <= model.item("Planes").frame.minY + 1 && model.item("Planes").frame.maxY <= model.item("Trains").frame.minY + 1 }, "Planes is not between Item A1 and Trains")
		model.item("Planes").rightClick()
		let rename = model.contextMenuItem("Rename")
		XCTAssertTrue(rename.exists)
		rename.click()
		XCTAssertTrue(model.element("editor").appears(within: 5))
		model.app.typeText("Boats\r")
		XCTAssertTrue(model.item("Boats").appears(within: 5))

		// Dragging from Item A1 to Trains selects the three names.
		let first = model.item("Item A1").coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
		first.click(forDuration: 0.3, thenDragTo: model.item("Trains").coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)))
		XCTAssertTrue(model.waitUntil { model.cell("Item B1:Trains").isSelected }, "Dragging along names did not reach Trains")
		XCTAssertTrue(model.cell("Item B1:Item A1").isSelected)
		XCTAssertTrue(model.cell("Item B1:Boats").isSelected)
		XCTAssertEqual(model.selectionName, "Item A1")

		// The context menu on a selected name deletes the whole selection but
		// keeps one item: the category refuses and says why.
		model.item("Boats").rightClick()
		let delete = model.contextMenuItem("Delete Items")
		XCTAssertTrue(delete.exists)
		delete.click()
		XCTAssertTrue(model.element("statusMessage").appears(within: 5), "Deleting every item gave no message")
		XCTAssertTrue(model.item("Boats").exists)
	}
}

/// Drives the program through its accessibility identifiers.
@MainActor
struct ModelWindow {
	let app = XCUIApplication()

	/// `model` names the model new documents start with (`travel`,
	/// `countries`, `soda`, `sample`; `new` is the usual new model). The
	/// program opens a new document at launch instead of the open panel.
	init(arguments: [String] = [], appearance: String = "system", model: String = "new") {
		// Settings are injected so the user's choices do not change what the
		// test sees.
		app.launchArguments += [
			"-ApplePersistenceIgnoreState", "YES", "-AppleLanguages", "(en)", "-appearance", appearance, "-showWorksheetGrid", "YES",
			"-automaticGroupSummary", "none", "-overlapInfoForNewModels", "on", "-autoFormatCells", "YES", "-replicateStyles", "YES",
			"-defaultFontFamily", "", "-defaultFontSize", "12", "-monospaceFontFamily", "", "-monospaceFontSize", "12", "-units", "points", "-sortNumbers", "first",
			"-testModel", model, "-NSShowAppCentricOpenPanelInsteadOfUntitledFile", "NO",
		] + arguments
		app.launch()
	}

	var window: XCUIElement {
		app.windows.firstMatch
	}

	var windowSize: CGSize {
		window.frame.size
	}

	/// The first element with `identifier`: an inner item name occurs once
	/// under every outer item.
	func element(_ identifier: String) -> XCUIElement {
		window.descendants(matching: .any).matching(identifier: identifier).firstMatch
	}

	func tile(_ name: String) -> XCUIElement {
		element("tile:" + name)
	}

	/// Value of the status bar's selection name.
	var selectionName: String {
		element("selectionName").value as? String ?? ""
	}

	/// Waits for a condition on element positions: frames reported by
	/// accessibility follow a layout change with a delay.
	func waitUntil(timeout: TimeInterval = 5, _ condition: () -> Bool) -> Bool {
		pollUntil(timeout: timeout, condition)
	}

	func enter(_ value: String, in cellName: String) {
		let target = cell(cellName)
		XCTAssertTrue(target.appears(within: 5), "No cell \(cellName)")
		target.click()
		app.typeText(value + "\r")
	}

	/// The item of the open context menu: the menu bar has items of the same
	/// title, but only those of an open menu are hittable.
	func contextMenuItem(_ title: String) -> XCUIElement {
		let items = app.menuItems.matching(NSPredicate(format: "title == %@", title))
		_ = waitUntil { items.allElementsBoundByIndex.contains { $0.isHittable } }
		return items.allElementsBoundByIndex.first { $0.isHittable } ?? items.firstMatch
	}

	func item(_ name: String) -> XCUIElement {
		element("item:" + name)
	}

	func cell(_ name: String) -> XCUIElement {
		element("cell:" + name)
	}

	/// Waits for the document the program opens at launch.
	func waitForDocument() {
		let anyCell = window.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH 'cell:'")).firstMatch
		XCTAssertTrue(anyCell.appears(within: 10), "No document at launch")
	}

	func rename(_ old: String, to new: String) {
		item(old).click()
		app.typeText(new + "\r")
		XCTAssertTrue(item(new).appears(within: 5), "\(old) was not renamed to \(new)")
	}

	func addItem(after name: String, named new: String) {
		item(name).click()
		app.typeKey(.return, modifierFlags: [])
		XCTAssertTrue(element("editor").appears(within: 5))
		app.typeText(new + "\r")
		XCTAssertTrue(item(new).appears(within: 5), "\(new) was not added after \(name)")
	}

	/// Cell elements are rebuilt shortly after a change and may still show
	/// the old value, so the value is waited for.
	func expectValue(_ cellName: String, _ expected: String, file: StaticString = #filePath, line: UInt = #line) {
		let element = cell(cellName)
		XCTAssertTrue(element.appears(within: 5), "No cell \(cellName)", file: file, line: line)
		_ = pollUntil(timeout: 5) { element.value as? String == expected }
		XCTAssertEqual(element.value as? String, expected, "\(cellName): \(element.debugDescription)", file: file, line: line)
	}

	func save(as file: URL) {
		app.typeKey("s", modifierFlags: .command)
		let sheet = window.sheets.firstMatch
		XCTAssertTrue(sheet.appears(within: 10))
		app.typeKey("g", modifierFlags: [.command, .shift])
		typePath(file.deletingLastPathComponent().path)
		let name = sheet.textFields.firstMatch
		name.click()
		name.typeKey("a", modifierFlags: .command)
		name.typeText(file.deletingPathExtension().lastPathComponent + "\r")
		let deadline = Date().addingTimeInterval(10)
		while !FileManager.default.fileExists(atPath: file.path) && Date() < deadline {
			RunLoop.current.run(until: Date().addingTimeInterval(0.2))
		}
		XCTAssertTrue(FileManager.default.fileExists(atPath: file.path), "Document was not saved")
	}

	func open(_ file: URL) {
		app.typeKey("o", modifierFlags: .command)
		// The system open panel is a window, not a dialog.
		XCTAssertTrue(app.windows["open-panel"].appears(within: 10))
		app.typeKey("g", modifierFlags: [.command, .shift])
		typePath(file.path)
		app.typeKey(.return, modifierFlags: [])
		XCTAssertTrue(cell("This Year:Planes").appears(within: 10))
	}

	/// Enters a path into the `Go to Folder` field of a system panel and
	/// confirms it. The path is pasted: typed key by key it took seconds.
	/// What was on the clipboard comes back.
	func typePath(_ path: String) {
		let pasteboard = NSPasteboard.general
		let saved = pasteboard.string(forType: .string)
		pasteboard.clearContents()
		pasteboard.setString(path, forType: .string)
		app.typeKey("v", modifierFlags: .command)
		app.typeKey(.return, modifierFlags: [])
		pasteboard.clearContents()
		if let saved {
			pasteboard.setString(saved, forType: .string)
		}
	}
}

/// Checks `condition` at once and then every tenth of a second: the waits of
/// XCTest check first after about a second even when the condition already
/// holds.
@MainActor
func pollUntil(timeout: TimeInterval, _ condition: () -> Bool) -> Bool {
	let deadline = Date().addingTimeInterval(timeout)
	while !condition() {
		if Date() >= deadline {
			return false
		}
		RunLoop.current.run(until: Date().addingTimeInterval(0.1))
	}
	return true
}

@MainActor
extension XCUIElement {
	func appears(within timeout: TimeInterval) -> Bool {
		pollUntil(timeout: timeout) { exists }
	}

	func disappears(within timeout: TimeInterval) -> Bool {
		pollUntil(timeout: timeout) { !exists }
	}
}
