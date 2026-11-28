// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation
import MyrioramaCore
import Testing
@testable import Myriorama

/// Every command of the command table on one model: a command that changes
/// the document is one Undo step that brings the saved document back, and
/// Redo makes it again; the others change nothing saved.
@MainActor
struct CommandUndoTests {
	let document: MyrioramaDocument
	let undoManager = UndoManager()
	let session: WorksheetSession
	let pasteboard = MemoryPasteboard()

	/// Drinks by quarter on a page of regions and a one-item year; two groups
	/// of drinks (one with a summary), two formulas (one unchecked), a second
	/// view and a second worksheet.
	init() throws {
		let product = ItemCategory(name: "Product", letter: "A", nextNumber: 1, items: ["Cola", "Rootbeer", "Ginger", "Tonic", "Soda", "Mixers Total"].map { Item(name: $0) })
		let quarter = ItemCategory(name: "Quarter", letter: "B", nextNumber: 1, items: ["Q1", "Q2", "Q3"].map { Item(name: $0) })
		let region = ItemCategory(name: "Region", letter: "C", nextNumber: 1, items: ["East", "West"].map { Item(name: $0) })
		let year = ItemCategory(name: "Year", letter: "D", nextNumber: 1, items: [Item(name: "2026")])
		let view = SheetView(name: "View1", rows: [product.id], columns: [quarter.id], pages: [region.id, year.id])
		var sheet = Worksheet(name: "Drinks", categories: [product, quarter, region, year], formulas: [
			Formula(text: "Q3 = Q1 + Q2"), Formula(text: "Ginger = Cola * 2", isUnchecked: true), Formula(text: ""),
		], views: [view, SheetView(name: "View2", rows: [quarter.id], columns: [product.id], pages: [region.id, year.id])])
		func id(_ name: String) -> ItemID {
			sheet.categories.lazy.flatMap(\.items).first { $0.name == name }!.id
		}
		var cells: [CellKey: CellValue?] = [:]
		for (offset, drink) in ["Cola", "Rootbeer", "Tonic", "Soda"].enumerated() {
			for (column, quarter) in ["Q1", "Q2"].enumerated() {
				cells[CellKey([id(drink), id(quarter), id("East"), id("2026")])] = .number(Double(10 * offset + column + 1))
			}
		}
		sheet.apply(.setCells(cells))
		sheet.apply(try sheet.createGroup(items: [id("Cola"), id("Rootbeer")], groups: [], in: product.id).edit)
		sheet.apply(sheet.renameGroupForTests(in: product.id, containing: id("Cola"), to: "Colas"))
		let mixers = try sheet.createGroup(items: [id("Tonic"), id("Soda"), id("Mixers Total")], groups: [], in: product.id)
		sheet.apply(mixers.edit)
		sheet.apply(sheet.renameGroupForTests(in: product.id, containing: id("Tonic"), to: "Mixers"))
		var model = Model(worksheets: [sheet, Worksheet.makeNew(name: "Notes")])
		model.worksheets[0].apply(try model.worksheets[0].settingSummaryForTests(id("Mixers Total"), of: mixers.group, in: product.id))
		document = MyrioramaDocument(model: model)
		undoManager.groupsByEvent = false
		document.undoManager = undoManager
		session = WorksheetSession(document: document)
		session.pasteboard = pasteboard
		session.locale = Locale(identifier: "en_US")
		session.settings = UserDefaults(suiteName: "MyrioramaTests.\(UUID().uuidString)")!
		session.today = { Date(timeIntervalSince1970: 1_780_000_000) }
	}

	// MARK: Helpers

	private var worksheet: Worksheet {
		session.worksheet
	}

	private func category(_ name: String) -> CategoryID {
		worksheet.categories.first { $0.name == name }!.id
	}

	private func item(_ name: String) -> ItemID {
		worksheet.categories.lazy.flatMap(\.items).first { $0.name == name }!.id
	}

	private func group(_ name: String) -> GroupID {
		worksheet.categories.lazy.flatMap(\.groups).first { $0.name == name }!.id
	}

	private func click(_ name: String, modifiers: ClickModifiers = []) {
		let categoryID = worksheet.categories.first { $0.items.contains { $0.name == name } }!.id
		session.clickItem(item(name), of: categoryID, occurrence: session.layout.firstOccurrence(of: item(name), in: categoryID) ?? 0, modifiers: modifiers)
	}

	private func clickGroup(_ name: String) {
		let product = category("Product")
		session.clickMember(.group(group(name)), of: product, occurrence: session.layout.firstOccurrence(of: group(name), in: product) ?? 0, modifiers: [])
	}

	private func selectCell(_ row: String, _ column: String) {
		session.select(.cell(session.layout.cellKey(row: session.layout.rows.firstIndex { $0.contains(item(row)) }!, column: session.layout.columns.firstIndex { $0.contains(item(column)) }!)))
	}

	private func selectCells(_ fromRow: String, _ fromColumn: String, _ toRow: String, _ toColumn: String) {
		let layout = session.layout
		let start = layout.cellKey(row: layout.rows.firstIndex { $0.contains(item(fromRow)) }!, column: layout.columns.firstIndex { $0.contains(item(fromColumn)) }!)
		let end = layout.cellKey(row: layout.rows.firstIndex { $0.contains(item(toRow)) }!, column: layout.columns.firstIndex { $0.contains(item(toColumn)) }!)
		session.select(.cells(active: start, corner: end))
	}

	/// The document as saved and read back.
	private func saved() throws -> Model {
		try FileFormat.decode(try FileFormat.encode(document.model))
	}

	private func step(_ body: () -> Void) {
		undoManager.beginUndoGrouping()
		body()
		undoManager.endUndoGrouping()
	}

	// MARK: Commands

	/// Brings the selection and the clipboard to where the command acts.
	/// Steps taken here are not part of what the test measures.
	private func prepare(_ command: DocumentCommand) {
		switch command {
		case .enterData, .clear, .cut, .copy, .changeStyle, .changeFormat, .select, .markFormulas:
			selectCell("Cola", "Q1")
		case .paste, .pasteSpecial:
			selectCells("Cola", "Q1", "Rootbeer", "Q2")
			session.copy()
			selectCell("Ginger", "Q2")
		case .dataFill:
			selectCells("Ginger", "Q1", "Ginger", "Q3")
		case .addItem, .addItems, .renameItem, .groupItems:
			click("Ginger")
		case .deleteItem, .hideItems:
			click("Ginger")
		case .moveItems:
			click("Cola")
		case .sortItems:
			click("Cola")
			click("Ginger", modifiers: .shift)
		case .addCategory, .renameCategory:
			session.select(.category(category("Product")))
		case .deleteCategory:
			session.select(.category(category("Year")))
		case .renameGroup, .deleteGroup, .ungroupItems, .addGroupSummary:
			clickGroup("Colas")
		case .collapseGroup:
			clickGroup("Mixers")
		case .expandGroup:
			clickGroup("Mixers")
			step { session.setGroupCollapsed(true) }
			clickGroup("Mixers")
		case .insertFormulaLine, .deleteFormulas:
			session.clickFormula(worksheet.formulas[0].id, modifiers: [])
		case .showItems, .showAll:
			click("Ginger")
			step { session.hideItems() }
		case .pasteWorksheet:
			session.copyView(session.viewID, of: session.worksheetID)
		case .addPageBreak, .print:
			selectCell("Cola", "Q1")
		case .clearPageBreak:
			selectCell("Cola", "Q1")
			step { session.addPageBreak() }
		case .renamePresentation, .deletePresentation, .drawShape, .drawTextBlock, .changePresentationSettings, .editPresentationNote, .showPresentation:
			step { preparePresentation() }
		case .ungroupObjects:
			step { preparePresentation() }
			presentation.select(presentation.presentation!.objects.prefix(2).map(\.id))
			step { presentation.group() }
		case .editText, .moveObjects, .resizeObject, .deleteObjects, .bringToFront, .sendToBack, .groupObjects, .changeObjectStyle, .cutObjects, .copyObjects:
			step { preparePresentation() }
			presentation.select(presentation.presentation!.objects.prefix(2).map(\.id))
		case .pasteObjects:
			step { preparePresentation() }
			presentation.select([presentation.presentation!.objects[0].id])
			session.copyObjects()
		case .deleteViewWithHotview:
			session.showView(worksheet.views[1].id, of: session.worksheetID)
			step { session.createHotview(in: nil) }
			session.showView(worksheet.views[0].id, of: session.worksheetID)
		case .createHotview, .createChart:
			clickGroup("Colas")
		case .changeChart:
			clickGroup("Colas")
			step { session.createChart(in: nil) }
		default:
			break
		}
	}

	private var presentation: PresentationSession {
		session.presentation
	}

	/// A presentation with a text block, a rectangle and an oval, shown in
	/// the window; the second step of the test starts from it.
	private func preparePresentation() {
		session.addPresentation()
		let objects = [
			PresentationObject(kind: .text("Notes"), frame: PageRect(x: 10, y: 10, width: 144, height: 36), style: .plain()),
			PresentationObject(kind: .rectangle, frame: PageRect(x: 100, y: 100, width: 50, height: 40), style: .shape()),
			PresentationObject(kind: .oval, frame: PageRect(x: 200, y: 100, width: 30, height: 30), style: .shape()),
		]
		presentation.add(objects, Strings.actionPaste)
		presentation.select([])
	}

	private func run(_ command: DocumentCommand) {
		switch command {
		case .enterData:
			session.beginEditing(replacingWith: "42")
			session.commitEditing()
		case .clear:
			session.clear(.dataOnly)
		case .cut:
			session.cut()
		case .copy:
			session.copy()
		case .paste:
			session.paste()
		case .pasteSpecial:
			session.pasteSpecial(PasteOptions(operation: .add))
		case .dataFill:
			session.dataFill(DataFillRequest(start: "5", step: "5"))
		case .addItem:
			session.addItem(before: false)
			session.cancelEditing()
		case .addItems:
			session.createItems(count: 3, firstName: "", before: false)
		case .renameItem:
			session.beginEditing(replacingWith: "Lemon")
			session.commitEditing()
		case .deleteItem:
			session.deleteSelection()
		case .moveItems:
			session.moveSelectedItems(to: item("Ginger"), before: false)
		case .sortItems:
			session.sortItems(.names(ascending: false), ignoreCase: true)
		case .addCategory:
			session.addCategory()
			session.cancelEditing()
		case .renameCategory:
			session.beginEditing(replacingWith: "Drinks")
			session.commitEditing()
		case .deleteCategory:
			session.deleteSelection()
		case .moveCategory:
			session.moveCategory(category("Year"), to: .rows)
		case .groupItems:
			session.createItemGroup()
			session.cancelEditing()
		case .renameGroup:
			session.beginEditing(replacingWith: "Sodas")
			session.commitEditing()
		case .deleteGroup:
			session.deleteSelection()
		case .ungroupItems:
			session.ungroupItems()
		case .addGroupSummary:
			session.requestGroupSummary()
			session.addGroupSummary(.total, to: session.groupSummaryRequest!)
		case .collapseGroup:
			session.setGroupCollapsed(true)
		case .expandGroup:
			session.setGroupCollapsed(false)
		case .editFormula:
			session.beginFormula(line: 0)
			session.formulaTextChanged("Q3 = Q1 * 2", cursor: 11..<11)
			session.commitFormula()
		case .insertFormulaLine:
			session.insertFormulaLine()
			session.formulaEditor = nil
		case .deleteFormulas:
			session.deleteSelectedFormulas()
		case .moveFormula:
			session.moveFormula(worksheet.formulas[1].id, to: 0)
		case .checkFormulas:
			session.checkFormulas()
		case .changeSettings:
			var settings = document.model.settings
			settings.iterations += 1
			session.setModelSettings(settings)
		case .recalculate:
			session.recalculate()
		case .markFormulas:
			session.mark()
		case .addWorksheet:
			session.addWorksheet()
		case .renameWorksheet:
			_ = session.renameWorksheet(session.worksheetID, to: "Sales")
		case .deleteWorksheet:
			session.deleteWorksheet(document.model.worksheets[1].id)
		case .duplicateWorksheet:
			session.duplicateWorksheet(session.worksheetID)
		case .copyView:
			session.copyView(session.viewID, of: session.worksheetID)
		case .pasteWorksheet:
			session.pasteWorksheet()
		case .importText:
			session.importTextAsWorksheet(TextFile.records(of: "x\tJan\nCola\t5\n", delimiter: .tab), options: TextImportOptions(firstRowNames: true, firstColumnNames: true))
		case .exportText:
			_ = session.exportedText(.entireModel, options: TextExportOptions())
		case .addView:
			session.addView()
		case .renameView:
			_ = session.renameView(session.viewID, of: session.worksheetID, to: "Report")
		case .deleteView:
			session.deleteView(worksheet.views[1].id, of: session.worksheetID)
		case .hideItems:
			session.hideItems()
		case .showItems:
			session.showItems(at: session.layout.markers(.rows)[0], axis: .rows)
		case .showAll:
			session.showAll()
		case .changeViewSettings:
			var settings = session.viewSettings
			settings.itemMarkers.toggle()
			session.setViewSettings(settings)
		case .editNote:
			session.setNote("Prices from the spring list.", of: session.viewID, in: session.worksheetID)
		case .changePageSetup:
			session.setPageSetup(PageSetup(itemNames: .topAndLeftPages, scaling: 80, header: "{L}{W}"))
		case .addPageBreak:
			session.addPageBreak()
		case .clearPageBreak:
			session.clearPageBreak()
		case .print:
			_ = session.printPages()
		case .changeStyle:
			session.toggle(.bold)
		case .changeFormat:
			session.setNumberFormat(.number(NumberOptions()))
		case .resize:
			session.resize(.columns, entry: 0, to: 120)
		case .editFormats:
			session.setCustomFormats(["0.000"])
		case .select:
			selectCell("Rootbeer", "Q2")
		case .showPage:
			session.showPage(item("West"), of: category("Region"))
		case .addPresentation:
			session.addPresentation()
		case .renamePresentation:
			_ = session.renamePresentation(presentation.presentationID!, to: "Slides")
		case .deletePresentation:
			session.deletePresentation(presentation.presentationID!)
		case .drawShape:
			presentation.choose(.rectangle)
			presentation.beginDrag(at: PagePoint(x: 300, y: 300), shift: false)
			presentation.dragChanged(to: PagePoint(x: 380, y: 340), shift: false)
			presentation.endDrag(at: PagePoint(x: 380, y: 340), shift: false, moved: true)
		case .drawTextBlock:
			presentation.choose(.text)
			presentation.beginDrag(at: PagePoint(x: 300, y: 300), shift: false)
			presentation.endDrag(at: PagePoint(x: 300, y: 300), shift: false, moved: false)
			presentation.textEditor?.text = "Hello"
			presentation.endTextEditing()
		case .editText:
			presentation.beginEditingText(presentation.presentation!.objects[0].id)
			presentation.textEditor?.text = "Changed"
			presentation.endTextEditing()
		case .moveObjects:
			presentation.nudge(dx: 10, dy: 0)
		case .resizeObject:
			presentation.select([presentation.presentation!.objects[1].id])
			presentation.beginDrag(at: PagePoint(x: 150, y: 140), shift: false)
			presentation.dragChanged(to: PagePoint(x: 170, y: 160), shift: false)
			presentation.endDrag(at: PagePoint(x: 170, y: 160), shift: false, moved: true)
		case .deleteObjects:
			presentation.deleteSelection()
		case .bringToFront:
			presentation.bringToFront()
		case .sendToBack:
			presentation.select([presentation.presentation!.objects[2].id])
			presentation.sendToBack()
		case .groupObjects:
			presentation.group()
		case .ungroupObjects:
			presentation.ungroup()
		case .changeObjectStyle:
			presentation.setStyle { $0.shadow = .large }
		case .changePresentationSettings:
			var settings = presentation.settings
			settings.horizontalPages = 2
			presentation.setSettings(settings)
		case .editPresentationNote:
			presentation.setNote("Shown on Monday.")
		case .createHotview:
			session.createHotview(in: nil)
		case .createChart:
			session.createChart(in: nil)
		case .changeChart:
			presentation.changeChart(presentation.selectedIDs[0]) { $0.type = .horizontalBar }
		case .cutObjects:
			session.cutObjects()
		case .copyObjects:
			session.copyObjects()
		case .pasteObjects:
			session.pasteIntoPresentation()
		case .deleteViewWithHotview:
			session.deleteView(worksheet.views[1].id, of: session.worksheetID)
		case .showPresentation:
			session.showView(worksheet.views[0].id, of: session.worksheetID)
			session.showPresentation(document.model.presentations[0].id)
		}
	}

	@Test(arguments: DocumentCommand.allCases.filter(\.modifiesDocument))
	func everyDocumentModifyingCommandUndoesAndRedoes(_ command: DocumentCommand) throws {
		prepare(command)
		let before = try saved()
		step { run(command) }
		let after = try saved()
		#expect(after != before, "\(command) changed nothing")
		#expect(undoManager.undoActionName == String(localized: command.actionName!), "\(command)")
		undoManager.undo()
		#expect(try saved() == before, "\(command): Undo did not restore the document")
		undoManager.redo()
		#expect(try saved() == after, "\(command): Redo did not make the change again")
	}

	@Test(arguments: DocumentCommand.allCases.filter { !$0.modifiesDocument })
	func otherCommandsChangeNothingSaved(_ command: DocumentCommand) throws {
		prepare(command)
		let before = try saved()
		let name = undoManager.undoActionName
		let revision = document.revision
		step { run(command) }
		#expect(try saved() == before, "\(command)")
		// No edit reached the document; `Recalculate` only refreshes the
		// views showing results.
		#expect(document.revision == revision || command == .recalculate, "\(command) edited the document")
		// The test's own empty group clears the name of the step before it
		// without being a step of the command; edits show in the revision.
		#expect(undoManager.undoActionName == name || undoManager.undoActionName.isEmpty, "\(command) registered an Undo step")
	}
}

private extension Worksheet {
	func renameGroupForTests(in category: CategoryID, containing item: ItemID, to name: String) -> WorksheetEdit {
		.renameGroup(category, self.category(category)!.item(item)!.group!, name)
	}

	/// Makes the group's last member its summary without a formula.
	func settingSummaryForTests(_ summary: ItemID, of group: GroupID, in categoryID: CategoryID) throws -> WorksheetEdit {
		var category = category(categoryID)!
		let index = category.groups.firstIndex { $0.id == group }!
		category.groups[index].summary = summary
		return .setTree(categoryID, items: category.items, groups: category.groups)
	}
}
