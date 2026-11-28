// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import Combine
import Foundation
import Observation
import MyrioramaCore
import os
import SwiftUI
import UniformTypeIdentifiers

extension UTType {
	nonisolated static let myrioramaDocument = UTType(exportedAs: "org.bartosiak.Myriorama.document", conformingTo: .json)
}

/// A model document. The interface changes it only through `perform`, which
/// registers the inverse edit with the undo manager; this is also what marks
/// the document as edited for autosave.
///
/// SwiftUI reads files and writes snapshots off the main thread, so the class
/// is not isolated: a main-actor class could not set its model in the
/// nonisolated reading initializer. After creation the model is read and
/// changed on the main thread only (the methods that change it are
/// main-actor isolated); snapshots are immutable values.
///
/// Views follow the document through Observation, not `objectWillChange`:
/// key presses change the document while SwiftUI updates views, and
/// publishing an `ObservableObject` change there is not allowed. Saving
/// does not depend on it; registering undo marks the document as edited.
@Observable
nonisolated final class MyrioramaDocument: ReferenceFileDocument, @unchecked Sendable {
	static let readableContentTypes: [UTType] = [.myrioramaDocument]

	private(set) var model: Model

	/// Increases when rows, columns or names may have changed, so layouts
	/// derived from the structure are rebuilt only then.
	private(set) var structureRevision = 0

	/// Increases with every edit, for views that compare document contents
	/// without comparing the cells.
	private(set) var revision = 0

	/// The undo manager of the document's windows, set by the window.
	@ObservationIgnored weak var undoManager: UndoManager?

	/// Identity of the open document, which further windows of its parts
	/// (`Open in New Window`) name to find it.
	@ObservationIgnored let identity = UUID()

	/// The view each window of the document shows, by window; the Browser
	/// marks views open in another window.
	private(set) var openViews: [UUID: ViewID] = [:]
	/// The presentation each window shows, by window.
	private(set) var openPresentations: [UUID: PresentationID] = [:]
	/// The view of the window active last, saved with the document for
	/// previews of the file; interface state, not an undoable change.
	@ObservationIgnored private(set) var activeView: ViewReference?

	/// Whether the document's own window is open; its further windows close
	/// with it, as their edits register with its undo manager.
	var hasDocumentWindow = false

	/// Interface state of a view kept outside the model until it is saved.
	struct ViewState {
		var worksheet: WorksheetID
		var selection: Selection?
		var pageItems: [CategoryID: ItemID]?
	}

	/// Selections and shown pages of views, written into the model only when
	/// it is saved. Changing the observed model on every arrow key would
	/// update every view of the window; the window shows them from its own
	/// state.
	@ObservationIgnored private var viewStates: [ViewID: ViewState] = [:]

	/// Calculated values of the model, computed on first use. Views see
	/// changes through `revision`, which every edit increases.
	@ObservationIgnored private var calculationStore: Calculation?
	/// The folder of the saved document, for `INFO("directory")`; set by its
	/// window.
	@ObservationIgnored var directory: String?
	/// The name of the saved document without its extension, which
	/// `Export Text…` suggests; set by its window.
	@ObservationIgnored var fileName: String?
	/// A message the first window of a new document shows in its status
	/// bar, such as names changed by `Import Text…`.
	@ObservationIgnored var openingMessage: LocalizedStringResource?

	/// Results are out of date: something changed while the model is
	/// recalculated by hand.
	private(set) var resultsAreStale = false

	init() {
		#if DEBUG
		if let model = TestModels.requested() {
			self.model = model
			return
		}
		#endif
		model = .makeNew(settings: AppSettings.newModelSettings(), font: AppSettings.defaultFont())
	}

	/// A new, unsaved document with `model`, such as a copy of the sample.
	init(model: Model) {
		self.model = model
	}

	init(configuration: ReadConfiguration) throws {
		let interval = Signposts.signposter.beginInterval("OpenDocument")
		defer {
			Signposts.signposter.endInterval("OpenDocument", interval)
		}
		guard let data = configuration.file.regularFileContents else {
			throw DocumentError.unreadable
		}
		do {
			model = try FileFormat.decode(data)
		} catch .newerVersion {
			throw DocumentError.newerVersion
		} catch .unreadable {
			throw DocumentError.unreadable
		}
	}

	func snapshot(contentType: UTType) throws -> Model {
		var snapshot = model
		// Without a window having shown a view yet, the view read from the file stays.
		snapshot.activeView = activeView ?? model.activeView
		for (view, stored) in viewStates {
			guard let sheet = snapshot.worksheets.firstIndex(where: { $0.id == stored.worksheet }),
				let index = snapshot.worksheets[sheet].views.firstIndex(where: { $0.id == view })
			else {
				continue
			}
			if let selection = stored.selection {
				snapshot.worksheets[sheet].views[index].selection = selection
			}
			if let pageItems = stored.pageItems {
				// Only pages of categories that still exist.
				let categories = Set(snapshot.worksheets[sheet].categories.map(\.id))
				snapshot.worksheets[sheet].views[index].pageItems = pageItems.filter { categories.contains($0.key) }
			}
		}
		return snapshot
	}

	func fileWrapper(snapshot: Model, configuration: WriteConfiguration) throws -> FileWrapper {
		FileWrapper(regularFileWithContents: try FileFormat.encode(snapshot))
	}
}

extension MyrioramaDocument {
	/// Applies an edit and registers its inverse, so undo and redo alternate
	/// between the two through this same method.
	@MainActor
	func perform(_ edit: ModelEdit, actionName: LocalizedStringResource) {
		revision += 1
		if edit.changesStructure {
			structureRevision += 1
		}
		let previousSettings = model.settings
		let inverse = model.apply(edit)
		if let calculation = calculationStore {
			let interval = Signposts.signposter.beginInterval("Recalculate")
			let changed = edit.changedCellsOnly
			if edit.changesSettingsOnly {
				// Switching back to automatic brings results up to date, and
				// unchecked formulas count again or no more; display settings
				// change nothing.
				let settings = model.settings
				if settings.recalculation == .automatic, resultsAreStale || settings.iterations != previousSettings.iterations {
					calculation.recalculateAll(model)
					resultsAreStale = false
				}
			} else if model.settings.recalculation == .manual {
				if changed == nil {
					calculation.recheck(model)
				}
				if changed?.isEmpty != true {
					resultsAreStale = true
				}
			} else if let changed {
				if !changed.isEmpty {
					calculation.recalculate(changed: changed, in: model)
				}
			} else {
				calculation.recalculateAll(model)
			}
			Signposts.signposter.endInterval("Recalculate", interval)
		}
		guard let undoManager else {
			return
		}
		undoManager.registerUndo(withTarget: self) { document in
			MainActor.assumeIsolated {
				document.perform(inverse, actionName: actionName)
			}
		}
		undoManager.setActionName(String(localized: actionName))
	}

	/// Calculated values of the model; the first use calculates it whole,
	/// which is also how an opened document gets its values, even when it
	/// is recalculated by hand.
	@MainActor
	var calculation: Calculation {
		if let calculationStore {
			return calculationStore
		}
		let calculation = Calculation()
		calculation.environment.directory = { [weak self] in
			self?.directory
		}
		let interval = Signposts.signposter.beginInterval("Recalculate")
		calculation.recalculateAll(model)
		Signposts.signposter.endInterval("Recalculate", interval)
		calculationStore = calculation
		return calculation
	}

	/// `Recalculate` (⌘=) and `Calc`: computes everything again, also in
	/// automatic mode (cycles take further passes, `RAND` changes).
	@MainActor
	func recalculate() {
		let interval = Signposts.signposter.beginInterval("Recalculate")
		calculation.recalculateAll(model)
		Signposts.signposter.endInterval("Recalculate", interval)
		resultsAreStale = false
		revision += 1
	}

	/// Stores the selection of a view. Selection is interface state: it is
	/// saved with the document but is not an undoable change.
	@MainActor
	func setSelection(_ selection: Selection, worksheet: WorksheetID, view: ViewID) {
		viewStates[view, default: ViewState(worksheet: worksheet)].selection = selection
	}

	/// The selection a view was last left with, saved or not.
	@MainActor
	func selection(of view: ViewID, in worksheet: WorksheetID) -> Selection? {
		viewStates[view]?.selection ?? model.worksheet(worksheet)?.view(view)?.selection
	}

	/// Stores the shown pages of a view; like the selection, they are saved
	/// with the document without being an undoable change.
	@MainActor
	func setPageItems(_ pageItems: [CategoryID: ItemID], worksheet: WorksheetID, view: ViewID) {
		viewStates[view, default: ViewState(worksheet: worksheet)].pageItems = pageItems
	}

	/// Records which view a window shows; `nil` when it closes.
	@MainActor
	func window(_ window: UUID, shows view: ViewID?, of worksheet: WorksheetID? = nil) {
		if openViews[window] != view {
			openViews[window] = view
		}
		if let view, let worksheet {
			activeView = ViewReference(worksheet: worksheet, view: view)
		}
		if openPresentations[window] != nil {
			openPresentations[window] = nil
		}
	}

	/// Records which presentation a window shows instead of a view.
	@MainActor
	func window(_ window: UUID, showsPresentation presentation: PresentationID) {
		openViews[window] = nil
		openPresentations[window] = presentation
	}

	@MainActor
	func pageItems(of view: ViewID, in worksheet: WorksheetID) -> [CategoryID: ItemID] {
		viewStates[view]?.pageItems ?? model.worksheet(worksheet)?.view(view)?.pageItems ?? [:]
	}
}

/// Why a document could not be opened, in words for the alert the system
/// shows.
nonisolated enum DocumentError: LocalizedError {
	case newerVersion
	case unreadable

	var errorDescription: String? {
		switch self {
		case .newerVersion:
			String(localized: Strings.newerVersion)
		case .unreadable:
			String(localized: Strings.unreadable)
		}
	}

	var recoverySuggestion: String? {
		switch self {
		case .newerVersion:
			String(localized: Strings.newerVersionRecovery)
		case .unreadable:
			String(localized: Strings.unreadableRecovery)
		}
	}
}

/// Open documents by identity, for windows showing a part of one in a
/// window of its own. Documents are held weakly: closing the document
/// window releases it, and its further windows then close.
@MainActor
final class OpenDocuments {
	static let shared = OpenDocuments()

	private struct Entry {
		weak var document: MyrioramaDocument?
	}

	private var entries: [UUID: Entry] = [:]

	func register(_ document: MyrioramaDocument) {
		entries = entries.filter { $0.value.document != nil }
		entries[document.identity] = Entry(document: document)
	}

	func document(_ identity: UUID) -> MyrioramaDocument? {
		entries[identity]?.document
	}
}

/// What a further window of a document shows.
struct PartWindowValue: Codable, Hashable {
	var document: UUID
	var worksheet: WorksheetID
	var view: ViewID
	/// A presentation shown instead of the view.
	var presentation: PresentationID?
}
