// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import MyrioramaCore
import SwiftUI
import UniformTypeIdentifiers

/// The delimiter pickers of both sheets, with the field for `Other`.
private struct DelimiterPicker: View {
	@Binding var choice: DelimiterChoice
	@Binding var other: String
	let identifier: String

	var body: some View {
		HStack {
			Picker(selection: $choice) {
				ForEach(DelimiterChoice.allCases, id: \.self) { choice in
					Text(Self.title(choice)).tag(choice)
				}
			} label: {
				Text(Strings.textDelimiter)
			}
			.accessibilityIdentifier(identifier + ".delimiter")
			TextField(text: $other) {
				Text(Strings.delimiterOtherCharacter)
			}
			.labelsHidden()
			.frame(width: 36)
			.disabled(choice != .other)
			.accessibilityLabel(Text(Strings.delimiterOtherCharacter))
			.accessibilityIdentifier(identifier + ".other")
		}
	}

	static func title(_ choice: DelimiterChoice) -> LocalizedStringResource {
		switch choice {
		case .tab: Strings.delimiterTab
		case .comma: Strings.delimiterComma
		case .semicolon: Strings.delimiterSemicolon
		case .space: Strings.delimiterSpace
		case .other: Strings.delimiterOther
		}
	}
}

/// `File > Import Text…` after the open panel: where the worksheet goes,
/// where names come from, how the file is read, and a preview.
struct ImportTextSheet: View {
	let session: WorksheetSession
	let request: TextImportRequest
	@Environment(\.dismiss) private var dismiss
	@Environment(\.newDocument) private var newDocument
	@AppStorage(SettingsKey.importDelimiter) private var storedDelimiter = DelimiterChoice.tab
	@AppStorage(SettingsKey.importOtherDelimiter) private var storedOther = ""
	@State private var destination = TextImportDestination.newModel
	@State private var options = TextImportOptions()
	@State private var choice = DelimiterChoice.tab
	@State private var other = ""
	@State private var encoding = TextEncoding.automatic
	@State private var records: [[TextFileField]] = []
	@State private var problem: LocalizedStringResource?
	@State private var prepared = false

	var body: some View {
		VStack(alignment: .leading, spacing: 12) {
			Text(Strings.importTextTitle)
				.font(.headline)
				.accessibilityAddTraits(.isHeader)
			Form {
				Picker(selection: $destination) {
					Text(Strings.importNewModel).tag(TextImportDestination.newModel)
					Text(Strings.importCurrentModel).tag(TextImportDestination.currentModel)
				} label: {
					Text(Strings.importAs)
				}
				.pickerStyle(.radioGroup)
				.accessibilityIdentifier("importText.importAs")
				Toggle(isOn: $options.firstRowNames) {
					Text(Strings.importFirstRow)
				}
				.accessibilityIdentifier("importText.firstRow")
				Toggle(isOn: $options.firstColumnNames) {
					Text(Strings.importFirstColumn)
				}
				.accessibilityIdentifier("importText.firstColumn")
				DelimiterPicker(choice: $choice, other: $other, identifier: "importText")
				Picker(selection: $encoding) {
					ForEach(TextEncoding.allCases, id: \.self) { encoding in
						Text(Strings.encoding(encoding)).tag(encoding)
					}
				} label: {
					Text(Strings.importEncoding)
				}
				.accessibilityIdentifier("importText.encoding")
			}
			Text(Strings.importPreview)
				.font(.subheadline)
				.accessibilityAddTraits(.isHeader)
			preview
			if let problem {
				Text(problem)
					.font(.callout)
					.foregroundStyle(.secondary)
					.accessibilityIdentifier("importText.message")
			}
			SheetButtons(title: Strings.importButton, identifier: "importText.import") {
				importRecords()
			}
			.disabled(records.isEmpty || problem != nil)
		}
		.padding(20)
		.frame(width: 560)
		.onAppear {
			guard !prepared else {
				return
			}
			prepared = true
			choice = TextDelimiter.suggested(forPathExtension: request.pathExtension).map(DelimiterChoice.init) ?? storedDelimiter
			other = storedOther
			read()
		}
		.onChange(of: choice) {
			read()
		}
		.onChange(of: other) {
			read()
		}
		.onChange(of: encoding) {
			read()
		}
	}

	/// The first records as a table; names in bold.
	private var preview: some View {
		ScrollView([.horizontal, .vertical]) {
			Grid(alignment: .leading, horizontalSpacing: 12, verticalSpacing: 4) {
				ForEach(Array(records.prefix(TextImport.previewRows).enumerated()), id: \.offset) { row, record in
					GridRow {
						ForEach(Array(record.prefix(Self.previewColumns).enumerated()), id: \.offset) { column, field in
							Text(verbatim: field.text)
								.lineLimit(1)
								.bold((options.firstRowNames && row == 0) || (options.firstColumnNames && column == 0))
						}
					}
				}
			}
			.padding(8)
			.frame(maxWidth: .infinity, alignment: .leading)
		}
		.frame(height: 200)
		.background(.background)
		.border(.separator)
		.accessibilityIdentifier("importText.preview")
	}

	/// Columns shown in the preview; a wide file shows its beginning.
	private static let previewColumns = 50

	/// Reads the file with the chosen encoding and delimiter, and suggests
	/// where names come from.
	private func read() {
		guard let delimiter = choice.delimiter(other: other) else {
			records = []
			problem = nil
			return
		}
		do {
			let text = try TextFile.decode(request.data, encoding: encoding).text
			records = TextFile.records(of: text, delimiter: delimiter)
			problem = records.isEmpty ? Strings.importEmpty : nil
			options = TextImport.suggestedOptions(for: records, recognizer: EntryRecognizer(locale: session.locale))
		} catch {
			records = []
			problem = Strings.importCannotDecode
		}
	}

	private func importRecords() {
		storedDelimiter = choice
		if choice == .other {
			storedOther = other
		}
		switch destination {
		case .newModel:
			let document = session.importedDocument(records, options: options)
			newDocument { document }
		case .currentModel:
			session.importTextAsWorksheet(records, options: options)
		}
		dismiss()
	}
}

/// `File > Export Text…`: what to write and from which views, then the
/// save panel.
struct ExportTextSheet: View {
	let session: WorksheetSession
	@Environment(\.dismiss) private var dismiss
	@AppStorage(SettingsKey.exportItemNames) private var itemNames = true
	@AppStorage(SettingsKey.exportFormattedValues) private var formattedValues = false
	@AppStorage(SettingsKey.exportViewSeparator) private var viewSeparator = false
	@AppStorage(SettingsKey.exportDelimiter) private var choice = DelimiterChoice.tab
	@AppStorage(SettingsKey.exportOtherDelimiter) private var other = ""
	@State private var scope = TextExportScope.currentView
	@State private var file: ExportedTextFile?

	var body: some View {
		VStack(alignment: .leading, spacing: 12) {
			Text(Strings.exportTextTitle)
				.font(.headline)
				.accessibilityAddTraits(.isHeader)
			Form {
				Section {
					Toggle(isOn: $itemNames) {
						Text(Strings.exportItemNames)
					}
					.accessibilityIdentifier("exportText.itemNames")
					Toggle(isOn: $formattedValues) {
						Text(Strings.exportFormattedValues)
					}
					.accessibilityIdentifier("exportText.formattedValues")
					Toggle(isOn: $viewSeparator) {
						Text(Strings.exportViewSeparator)
					}
					.accessibilityIdentifier("exportText.viewSeparator")
				} header: {
					Text(Strings.exportExport)
				}
				Picker(selection: $scope) {
					// A presentation is no view to export.
					if session.showsView {
						Text(Strings.exportCurrentView).tag(TextExportScope.currentView)
					}
					Text(Strings.exportOpenViews).tag(TextExportScope.openViews)
					Text(Strings.exportEntireModel).tag(TextExportScope.entireModel)
				} label: {
					Text(Strings.exportScope)
				}
				.pickerStyle(.radioGroup)
				.accessibilityIdentifier("exportText.scope")
				DelimiterPicker(choice: $choice, other: $other, identifier: "exportText")
			}
			SheetButtons(title: Strings.exportButton, identifier: "exportText.export") {
				guard let delimiter = choice.delimiter(other: other) else {
					return
				}
				let options = TextExportOptions(itemNames: itemNames, formattedValues: formattedValues, viewSeparator: viewSeparator, delimiter: delimiter)
				file = session.exportedText(scope, options: options)
			}
			.disabled(choice.delimiter(other: other) == nil)
		}
		.padding(20)
		.onAppear {
			if !session.showsView {
				scope = .entireModel
			}
		}
		.frame(width: 360)
		// The save panel belongs to this sheet, which closes once the file
		// is written; a cancelled panel leaves the sheet open.
		.fileExporter(isPresented: Binding { file != nil } set: { if !$0 { file = nil } }, document: file, contentType: file?.contentType ?? .plainText, defaultFilename: file?.defaultFileName) { result in
			if case .failure(let error) = result {
				if (error as? CocoaError)?.code == .userCancelled {
					return
				}
				session.warn(Strings.exportFailed, offersUndo: false)
			}
			dismiss()
		}
	}
}
