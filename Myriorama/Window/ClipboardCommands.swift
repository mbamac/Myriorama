// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation
import MyrioramaCore
import SwiftUI
import UniformTypeIdentifiers
#if os(macOS)
import AppKit
#endif

extension UTType {
	nonisolated static let myrioramaClip = UTType(exportedAs: Clipboard.typeIdentifier, conformingTo: .json)
}

extension View {
	/// The system's Cut, Copy and Paste (menu and keys) on the view with the
	/// keyboard, acting on the window's selection. The content goes through
	/// the session's clipboard, not item providers.
	func clipboardCommands(_ session: WorksheetSession) -> some View {
		#if os(macOS)
		self
			.onCopyCommand {
				session.copy()
				return []
			}
			.onCutCommand {
				session.cut()
				return []
			}
			.onPasteCommand(of: [.myrioramaClip, .utf8TabSeparatedText, .plainText]) { _ in
				session.paste()
			}
		#else
		self
		#endif
	}
}

/// The clipboard the commands use: the program's own content and the text
/// for other programs. Tests give their own.
protocol SessionPasteboard: AnyObject {
	func write(_ content: ClipContent?, text: String)
	/// The program's own content, if the clipboard holds it.
	func content() -> ClipContent?
	func text() -> String?
	/// Whether there is anything the program can paste.
	var hasPastableContent: Bool { get }
	/// A view copied in the Browser, to paste as a worksheet.
	func writeWorksheet(_ data: Data)
	func worksheet() -> Data?
	/// Objects of a presentation, with a picture of them for other programs.
	func writeObjects(_ data: Data, picture: Data?)
	func objects() -> Data?
	/// A picture from any program, in the first type the program reads.
	func picture() -> (data: Data, type: String)?
	/// Whether there is anything a presentation can paste.
	var hasPresentationContent: Bool { get }
}

#if os(macOS)
/// The general pasteboard of the system.
final class SystemPasteboard: SessionPasteboard {
	static let shared = SystemPasteboard()

	private let type = NSPasteboard.PasteboardType(Clipboard.typeIdentifier)

	func write(_ content: ClipContent?, text: String) {
		let pasteboard = NSPasteboard.general
		pasteboard.clearContents()
		if let content, let data = try? Clipboard.encode(content) {
			pasteboard.setData(data, forType: type)
		}
		pasteboard.setString(text, forType: .string)
		pasteboard.setString(text, forType: NSPasteboard.PasteboardType(UTType.utf8TabSeparatedText.identifier))
	}

	func content() -> ClipContent? {
		NSPasteboard.general.data(forType: type).flatMap(Clipboard.decode)
	}

	func text() -> String? {
		NSPasteboard.general.string(forType: .string)
	}

	var hasPastableContent: Bool {
		NSPasteboard.general.availableType(from: [type, .string]) != nil
	}

	private let worksheetType = NSPasteboard.PasteboardType(WorksheetPasteboard.typeIdentifier)

	func writeWorksheet(_ data: Data) {
		let pasteboard = NSPasteboard.general
		pasteboard.clearContents()
		pasteboard.setData(data, forType: worksheetType)
	}

	func worksheet() -> Data? {
		NSPasteboard.general.data(forType: worksheetType)
	}

	private let objectsType = NSPasteboard.PasteboardType(PresentationClipboard.typeIdentifier)

	func writeObjects(_ data: Data, picture: Data?) {
		let pasteboard = NSPasteboard.general
		pasteboard.clearContents()
		pasteboard.setData(data, forType: objectsType)
		if let picture {
			pasteboard.setData(picture, forType: .png)
		}
	}

	func objects() -> Data? {
		NSPasteboard.general.data(forType: objectsType)
	}

	func picture() -> (data: Data, type: String)? {
		let pasteboard = NSPasteboard.general
		for type in PresentationClipboard.pictureTypes {
			if let data = pasteboard.data(forType: NSPasteboard.PasteboardType(type.identifier)) {
				return (data, type.identifier)
			}
		}
		return nil
	}

	var hasPresentationContent: Bool {
		NSPasteboard.general.availableType(from: [objectsType, .string] + PresentationClipboard.pictureTypes.map { NSPasteboard.PasteboardType($0.identifier) }) != nil
	}
}
#endif

/// A clipboard held in memory, for tests and for platforms without the
/// system one wired up yet.
final class MemoryPasteboard: SessionPasteboard {
	private var stored: ClipContent?
	private var storedText: String?
	private var storedWorksheet: Data?
	private var storedObjects: Data?
	private var storedPicture: (data: Data, type: String)?

	func write(_ content: ClipContent?, text: String) {
		clear()
		stored = content
		storedText = text
	}

	func writeWorksheet(_ data: Data) {
		clear()
		storedWorksheet = data
	}

	private func clear() {
		stored = nil
		storedText = nil
		storedWorksheet = nil
		storedObjects = nil
		storedPicture = nil
	}

	func writeObjects(_ data: Data, picture: Data?) {
		clear()
		storedObjects = data
		storedPicture = picture.map { ($0, UTType.png.identifier) }
	}

	func objects() -> Data? {
		storedObjects
	}

	func picture() -> (data: Data, type: String)? {
		storedPicture
	}

	/// A picture put there by another program.
	func setPicture(_ data: Data, type: UTType) {
		clear()
		storedPicture = (data, type.identifier)
	}

	var hasPresentationContent: Bool {
		storedObjects != nil || storedPicture != nil || storedText != nil
	}

	func worksheet() -> Data? {
		storedWorksheet
	}

	func content() -> ClipContent? {
		stored
	}

	func text() -> String? {
		storedText
	}

	/// Text put there by another program.
	func setText(_ text: String) {
		clear()
		storedText = text
	}

	var hasPastableContent: Bool {
		stored != nil || storedText != nil
	}
}

extension WorksheetSession {
	// MARK: What the clipboard commands act on

	/// What Cut and Copy take: formula lines when selected, otherwise cells,
	/// items with their cells or item names.
	private enum ClipSource {
		case formulas([Formula])
		case cells(rows: [Int], columns: [Int], pages: [ItemID])
		case items(ItemSelection)
		case names(ItemSelection)
	}

	private var clipSource: ClipSource? {
		guard editor == nil, formulaEditor == nil else {
			return nil
		}
		if !selectedFormulas.isEmpty {
			return .formulas(worksheet.formulas.filter { selectedFormulas.contains($0.id) && !$0.text.isEmpty })
		}
		switch resolvedSelection {
		case .cells(let active, _):
			let covered = coveredGrid
			guard !covered.rows.isEmpty else {
				return nil
			}
			return .cells(rows: covered.rows, columns: covered.columns, pages: layout.pageItems(of: active))
		case .items(let items):
			switch items.scope {
			case .namesAndCells:
				return .items(items)
			case .namesOnly:
				return .names(items)
			case .cellsOnly:
				let covered = coveredGrid
				return covered.rows.isEmpty ? nil : .cells(rows: covered.rows, columns: covered.columns, pages: layout.pages)
			}
		case .category:
			return nil
		}
	}

	/// Rows and columns of the grid holding covered cells on the page of the
	/// active cell (or the page shown).
	var coveredGrid: (rows: [Int], columns: [Int]) {
		let layout = layout
		let coverage = SelectionCoverage(selection: resolvedSelection, layout: layout, worksheet: worksheet)
		if case .cells(let active, let corner) = resolvedSelection, let a = layout.gridPosition(of: active), let b = layout.gridPosition(of: corner) {
			return (Array(min(a.row, b.row)...max(a.row, b.row)), Array(min(a.column, b.column)...max(a.column, b.column)))
		}
		var rows: [Int] = []
		var columns: Set<Int> = []
		for row in layout.rows.indices {
			var any = false
			for column in layout.columns.indices where coverage.coversCell(row: row, column: column) {
				any = true
				columns.insert(column)
			}
			if any {
				rows.append(row)
			}
		}
		return (rows, columns.sorted())
	}

	/// Cells to fill or paste on the page shown, in the order given.
	func coveredKeys(byColumn: Bool) -> [CellKey] {
		let layout = layout
		let coverage = SelectionCoverage(selection: resolvedSelection, layout: layout, worksheet: worksheet)
		var pages = layout.pages
		if case .cells(let active, _) = resolvedSelection {
			pages = layout.pageItems(of: active)
		}
		let (rows, columns) = coveredGrid
		var keys: [CellKey] = []
		let pairs: [(Int, Int)] = byColumn
			? columns.flatMap { column in rows.map { ($0, column) } }
			: rows.flatMap { row in columns.map { (row, $0) } }
		for (row, column) in pairs {
			let key = layout.cellKey(row: row, column: column, pages: pages)
			if coverage.covers(key) {
				keys.append(key)
			}
		}
		return keys
	}

	var canCut: Bool {
		switch clipSource {
		case .formulas, .cells, .items:
			true
		case .names, nil:
			false
		}
	}

	var canPaste: Bool {
		editor == nil && formulaEditor == nil && selectedCategory == nil && pasteboard.hasPastableContent
	}

	// MARK: Copy and Cut

	/// `Edit > Copy`: the program's own content and tab-separated text.
	func copy() {
		guard let source = clipSource else {
			return
		}
		clearMessage()
		write(source, cut: false)
	}

	/// `Edit > Cut`: copies, then takes the selection out in one step: cells
	/// lose their data (calculated values come back), items go with their
	/// cells, formula lines go.
	func cut() {
		guard let source = clipSource, canCut else {
			return
		}
		clearMessage()
		switch source {
		case .formulas:
			write(source, cut: true)
			performEdit(.setFormulas(worksheet.formulasRemoving(selectedFormulas)), Strings.actionCut)
			selectedFormulas = []
		case .cells:
			write(source, cut: true)
			// Only what went to the clipboard: the page of the active cell.
			if let edit = worksheet.clear(coveredKeys(byColumn: false), mode: .dataOnly, calculated: { _ in false }) {
				performEdit(edit, Strings.actionCut)
			}
		case .items(let items):
			do {
				let deleted = try worksheet.deleteItems(Set(items.items), in: items.category)
				write(source, cut: true)
				performEdit(deleted.edit, Strings.actionCut)
			} catch {
				refuse(error)
			}
		case .names:
			break
		}
	}

	private func write(_ source: ClipSource, cut: Bool) {
		let worksheet = worksheet
		switch source {
		case .formulas(let lines):
			let texts = lines.map(\.text)
			pasteboard.write(.formulas(texts), text: Clipboard.text(lines: texts))
		case .cells(let rows, let columns, let pages):
			let calculation = calculation
			let block = worksheet.cellBlock(rows: rows, columns: columns, pages: pages, layout: layout, view: view) { calculation.value(at: $0, in: worksheet) }
			pasteboard.write(.cells(block), text: Clipboard.text(of: block, locale: locale))
		case .items(let items):
			let clip = worksheet.itemClip(items.items, in: items.category, cut: cut, view: view)
			pasteboard.write(.items(clip), text: Clipboard.text(lines: clip.items.map(\.name)))
		case .names(let items):
			let category = worksheet.category(items.category)!
			let names = items.items.compactMap { category.item($0)?.name }
			pasteboard.write(.names(names), text: Clipboard.text(lines: names))
		}
	}

	// MARK: Paste

	/// `Edit > Paste`: what the clipboard holds, where the selection is.
	/// Cells paste from the active cell, items after the active item, names
	/// over the selected names, formula lines after the selected lines.
	func paste() {
		guard canPaste else {
			return
		}
		clearMessage()
		let content = pasteboard.content()
		if case .formulas(let texts) = content {
			pasteFormulas(texts)
			return
		}
		if !selectedFormulas.isEmpty, content == nil, let text = pasteboard.text() {
			pasteFormulas(Clipboard.fields(of: text).compactMap(\.first).filter { !$0.isEmpty })
			return
		}
		switch resolvedSelection {
		case .cells:
			pasteCells(content: content, options: PasteOptions())
		case .items(let items) where items.scope == .cellsOnly:
			pasteCells(content: content, options: PasteOptions())
		case .items(let items) where items.scope == .namesOnly:
			pasteNames(content: content, into: items)
		case .items(let items):
			pasteItems(content: content, after: items)
		case .category:
			break
		}
	}

	var canPasteSpecial: Bool {
		guard editor == nil, formulaEditor == nil, selectedFormulas.isEmpty else {
			return false
		}
		switch resolvedSelection {
		case .cells:
			return pasteboard.hasPastableContent
		case .items(let items):
			return items.scope == .cellsOnly && pasteboard.hasPastableContent
		case .category:
			return false
		}
	}

	/// `Edit > Paste Special…` with the options chosen in its sheet.
	func pasteSpecial(_ options: PasteOptions) {
		guard canPasteSpecial else {
			return
		}
		clearMessage()
		pasteCells(content: pasteboard.content(), options: options)
	}

	/// The block the clipboard holds: copied cells, names or formulas as one
	/// column, or text from another program read as typed.
	private func clipBlock(_ content: ClipContent?) -> CellBlock? {
		switch content {
		case .cells(let block):
			return block
		case .names(let lines):
			return CellBlock(values: lines.map { [ClipValue(.text($0))] })
		case .formulas:
			// Formula lines always paste as lines.
			return nil
		case .items(let clip):
			return CellBlock(values: clip.items.map { [ClipValue(.text($0.name))] })
		case nil:
			return pasteboard.text().flatMap { Clipboard.block(fromText: $0, recognizer: EntryRecognizer(locale: locale)) }
		}
	}

	private func pasteCells(content: ClipContent?, options: PasteOptions) {
		guard let block = clipBlock(content), let start = coveredKeys(byColumn: false).first else {
			return
		}
		let worksheet = worksheet
		let calculation = calculation
		let pasted = worksheet.pasting(block, at: start, layout: layout, view: view, options: options) { calculation.value(at: $0, in: worksheet) }
		guard let edit = pasted.edit else {
			return
		}
		// Into empty cells only, a calculated cell shows a value and keeps it.
		let covered = options.values && options.operation != .emptyCellsOnly && pasted.keys.contains { calculation.formula(computing: $0, in: worksheet) != nil }
		var edits = [edit]
		if content == nil, options.values, let formats = typedFormats(of: pasted, transposed: options.transpose) {
			edits.append(formats)
		}
		performEdit(edits.count == 1 ? edit : .sequence(edits), options == PasteOptions() ? Strings.actionPaste : Strings.actionPasteSpecial)
		if let first = pasted.keys.first, let last = pasted.keys.last {
			select(.cells(active: first, corner: last))
		}
		if covered {
			warn(Strings.pasteOverridesResults, offersUndo: true)
		} else if pasted.truncated {
			warn(Strings.pasteTruncated, offersUndo: true)
		}
	}

	/// Text from another program is read as typed: with `Auto-format
	/// cells` a cell in the General format takes the format of its
	/// entry (`$6,000`, `25-Sep-93`), as when typing.
	private func typedFormats(of pasted: PastedCells, transposed: Bool) -> WorksheetEdit? {
		guard settings.object(forKey: SettingsKey.autoFormatCells) as? Bool ?? true, let text = pasteboard.text() else {
			return nil
		}
		var rows = Clipboard.fields(of: text)
		if transposed, let first = rows.first {
			rows = first.indices.map { column in rows.map { $0[column] } }
		}
		let recognizer = EntryRecognizer(locale: locale)
		let resolver = StyleResolver(set: worksheet.styleSet(for: view), worksheet: worksheet)
		guard pasted.columnCount > 0 else {
			return nil
		}
		var byFormat: [NumberFormat: [CellKey]] = [:]
		var order: [NumberFormat] = []
		for (index, key) in pasted.keys.enumerated() {
			let (row, column) = (index / pasted.columnCount, index % pasted.columnCount)
			guard rows.indices.contains(row), rows[row].indices.contains(column),
				let format = recognizer.recognize(rows[row][column]).format,
				resolver.style(for: key).format == .general
			else {
				continue
			}
			if byFormat[format] == nil {
				order.append(format)
			}
			byFormat[format, default: []].append(key)
		}
		var sheet = worksheet
		var edits: [WorksheetEdit] = []
		for format in order {
			if let edit = sheet.styling(cells: byFormat[format]!, in: view, with: Style(format: format)) {
				sheet.apply(edit)
				edits.append(edit)
			}
		}
		return edits.isEmpty ? nil : .sequence(edits)
	}

	private func pasteItems(content: ClipContent?, after selection: ItemSelection) {
		let clip: ItemClip
		switch content {
		case .items(let items):
			clip = items
		case .names(let names):
			clip = Self.namesClip(names)
		case .formulas, .cells:
			refuse(PasteError.itemsNeeded)
			return
		case nil:
			guard let text = pasteboard.text() else {
				return
			}
			clip = Self.namesClip(Clipboard.fields(of: text).compactMap(\.first).filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty })
		}
		guard !clip.items.isEmpty else {
			return
		}
		let anchorGroup = selection.activeGroup
		let pasted = worksheet.pastingItems(clip, after: selection.active, group: anchorGroup, in: selection.category, view: view)
		performEdit(pasted.edit, Strings.actionPaste)
		let occurrence = layout.firstOccurrence(of: pasted.items[0], in: selection.category) ?? 0
		var selected = ItemSelection(category: selection.category, item: pasted.items[0], occurrence: occurrence)
		selected.items = pasted.items
		select(.items(selected), reveal: true)
		if pasted.partial {
			warn(Strings.pastePartial, offersUndo: true)
		}
	}

	/// New items named by lines of text: no cells.
	private static func namesClip(_ names: [String]) -> ItemClip {
		ItemClip.named(names.map { $0.trimmingCharacters(in: .whitespaces) })
	}

	private func pasteNames(content: ClipContent?, into selection: ItemSelection) {
		let names: [String]
		switch content {
		case .names(let lines), .formulas(let lines):
			names = lines
		case .items(let clip):
			names = clip.items.map(\.name)
		case .cells(let block):
			names = block.values.flatMap { $0 }.map { $0.map { Clipboard.plainText(of: $0.value, locale: locale) } ?? "" }
		case nil:
			names = (pasteboard.text().map(Clipboard.fields) ?? []).flatMap { $0 }
		}
		let renamed = worksheet.renamingItems(selection.items, in: selection.category, to: names)
		if let edit = renamed.edit {
			performEdit(edit, Strings.actionPaste)
		}
		if let refused = renamed.refused {
			refuse(refused)
		}
	}

	private func pasteFormulas(_ texts: [String]) {
		let lines = texts.filter { !$0.isEmpty }
		guard !lines.isEmpty else {
			return
		}
		var formulas = worksheet.formulas
		let index = formulas.lastIndex { selectedFormulas.contains($0.id) }.map { $0 + 1 }
			?? (formulas.last?.text.isEmpty == true ? formulas.count - 1 : formulas.count)
		let pasted = lines.map { Formula(text: $0, isUnchecked: !document.model.settings.autoCheckFormulas) }
		formulas.insert(contentsOf: pasted, at: index)
		performEdit(.setFormulas(formulas), Strings.actionPaste)
		selectedFormulas = Set(pasted.map(\.id))
	}
}

/// Why a paste cannot go where the selection is.
enum PasteError: Error {
	/// Copied cells cannot become items.
	case itemsNeeded
}
