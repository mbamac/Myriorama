// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation
import MyrioramaCore
import SwiftUI
import UniformTypeIdentifiers

/// A text file chosen for `Import Text…`: its bytes and the extension that
/// suggests the delimiter.
struct TextImportRequest: Identifiable {
	let id = UUID()
	var data: Data
	var pathExtension: String
}

/// Where an import puts the worksheet.
enum TextImportDestination: Hashable {
	case newModel
	case currentModel
}

/// Which views `Export Text…` writes.
enum TextExportScope: Hashable, CaseIterable {
	case currentView
	case openViews
	case entireModel
}

/// The delimiters offered by the import and export sheets, as remembered
/// in the settings.
enum DelimiterChoice: String, CaseIterable {
	case tab
	case comma
	case semicolon
	case space
	case other

	/// The delimiter, or `nil` for `Other` without exactly one character.
	func delimiter(other: String) -> TextDelimiter? {
		switch self {
		case .tab: .tab
		case .comma: .comma
		case .semicolon: .semicolon
		case .space: .space
		case .other: TextDelimiter.isValidOther(other) ? .other(other.first!) : nil
		}
	}

	init(_ delimiter: TextDelimiter) {
		switch delimiter {
		case .tab: self = .tab
		case .comma: self = .comma
		case .semicolon: self = .semicolon
		case .space: self = .space
		case .other: self = .other
		}
	}
}

/// Text written by `Export Text…`, handed to the save panel.
nonisolated struct ExportedTextFile: FileDocument {
	static let readableContentTypes: [UTType] = [.plainText]
	static let writableContentTypes: [UTType] = [.tabSeparatedText, .commaSeparatedText, .plainText]

	var text: String
	var contentType: UTType
	var defaultFileName: String

	init(text: String, delimiter: TextDelimiter, name: String) {
		self.text = text
		switch delimiter {
		case .tab: contentType = .tabSeparatedText
		case .comma: contentType = .commaSeparatedText
		default: contentType = .plainText
		}
		defaultFileName = name + "." + TextExport.pathExtension(for: delimiter)
	}

	/// Only written, never read back as a document.
	init(configuration: ReadConfiguration) throws {
		throw CocoaError(.fileReadUnsupportedScheme)
	}

	func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
		FileWrapper(regularFileWithContents: Data(text.utf8))
	}
}

extension WorksheetSession {
	// MARK: Import

	/// Reads the file chosen in the open panel of `Import Text…` and opens
	/// the sheet for it.
	func openTextFile(_ result: Result<URL, any Error>) {
		guard case .success(let url) = result else {
			return
		}
		let accessing = url.startAccessingSecurityScopedResource()
		defer {
			if accessing {
				url.stopAccessingSecurityScopedResource()
			}
		}
		guard let data = try? Data(contentsOf: url) else {
			warn(Strings.importCannotOpen, offersUndo: false)
			return
		}
		textImport = TextImportRequest(data: data, pathExtension: url.pathExtension)
	}

	private func importedWorksheet(_ records: [[TextFileField]], options: TextImportOptions, name: String) -> ImportedWorksheet {
		TextImport.worksheet(from: records, options: options, name: name, recognizer: EntryRecognizer(locale: locale), font: AppSettings.defaultFont(in: settings))
	}

	/// `Import as: Worksheet in current model`: a new worksheet after the
	/// others, shown in this window, as one Undo step.
	func importTextAsWorksheet(_ records: [[TextFileField]], options: TextImportOptions) {
		let imported = importedWorksheet(records, options: options, name: document.model.addedWorksheetName)
		performModel(.insertWorksheet(imported.worksheet, index: document.model.worksheets.count), Strings.actionImportText)
		showView(imported.worksheet.views[0].id, of: imported.worksheet.id)
		if imported.renamedItems {
			warn(Strings.importRenamed, offersUndo: false)
		}
	}

	/// `Import as: New model`: an unsaved document holding the worksheet,
	/// for the new document action to open.
	func importedDocument(_ records: [[TextFileField]], options: TextImportOptions) -> MyrioramaDocument {
		let imported = importedWorksheet(records, options: options, name: Names.defaultWorksheetName(number: 1))
		let document = MyrioramaDocument(model: Model(worksheets: [imported.worksheet], settings: AppSettings.newModelSettings(in: settings)))
		if imported.renamedItems {
			document.openingMessage = Strings.importRenamed
		}
		return document
	}

	// MARK: Export

	/// The views a scope exports: this window's view; the views of its
	/// worksheet shown in windows of the document, this one first, the
	/// others in Browser order; or one view of every worksheet, this one
	/// for its worksheet and the first for the others.
	func exportedViews(_ scope: TextExportScope) -> [ExportedView] {
		let current = ExportedView(worksheet: worksheet, view: view)
		switch scope {
		case .currentView:
			return [current]
		case .openViews:
			let open = Set(document.openViews.values)
			return [current] + worksheet.views.filter { $0.id != viewID && open.contains($0.id) }.map { ExportedView(worksheet: worksheet, view: $0) }
		case .entireModel:
			return document.model.worksheets.map { sheet in
				sheet.id == worksheetID ? current : ExportedView(worksheet: sheet, view: sheet.views[0])
			}
		}
	}

	/// The text `Export Text…` writes, named after the document.
	func exportedText(_ scope: TextExportScope, options: TextExportOptions) -> ExportedTextFile {
		let calculation = calculation
		let text = TextExport.text(of: exportedViews(scope), options: options, locale: locale) { calculation.value(at: $1, in: $0) }
		return ExportedTextFile(text: text, delimiter: options.delimiter, name: document.fileName ?? String(localized: Strings.exportUntitled))
	}
}
