// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

#if os(macOS)
import AppKit
import MyrioramaCore
import MyrioramaDrawing
import SwiftUI

/// `Page Setup…` and `Print…`: the system's panels with the program's own
/// fields; the pages are drawn by the program and handed to AppKit, which
/// has the pagination, preview and PDF the system print panel needs.
@MainActor
enum PrintPanels {
	/// Argument of interface tests: the name of a PDF `Print…` writes into
	/// the program's temporary folder.
	static let printToFileKey = "printToFile"

	/// Paper and orientation of `setup` for the system's panels; the
	/// program draws its own margins.
	static func printInfo(for setup: PageSetup, fallback: PageSize) -> NSPrintInfo {
		let info = (NSPrintInfo.shared.copy() as? NSPrintInfo) ?? NSPrintInfo()
		let paper = setup.paper ?? fallback
		// The paper is set in portrait, then turned: the orientation turns
		// the paper size with it.
		info.orientation = .portrait
		info.paperSize = NSSize(width: paper.width, height: paper.height)
		info.orientation = setup.landscape ? .landscape : .portrait
		info.topMargin = 0
		info.bottomMargin = 0
		info.leftMargin = 0
		info.rightMargin = 0
		info.isHorizontallyCentered = false
		info.isVerticallyCentered = false
		info.scalingFactor = CGFloat(setup.scaling) / 100
		return info
	}

	/// The page setup panel of the window's part; OK with changes is one
	/// Undo step.
	static func pageSetup(for session: WorksheetSession) {
		let original = session.pageSetup
		let info = printInfo(for: original, fallback: session.paper)
		let draft = PageSetupDraft(setup: original, isPresentation: session.showsPresentation, units: Units.current(in: session.settings), paper: original.paperSize(fallback: session.paper))
		let layout = NSPageLayout()
		layout.addAccessoryController(PageSetupAccessory(draft: draft))
		let finish = { [weak session] in
			var setup = draft.setup
			let paper = PageSize(width: info.paperSize.width, height: info.paperSize.height)
			// The system's paper stays unnamed until another one is chosen.
			if paper != (original.paper ?? session?.paper) {
				setup.paper = paper
			}
			setup.landscape = info.orientation == .landscape
			// The panel's own scaling field.
			let scaling = Int((info.scalingFactor * 100).rounded())
			setup.scaling = min(max(scaling, PageSetup.scalingRange.lowerBound), PageSetup.scalingRange.upperBound)
			session?.setPageSetup(setup)
		}
		if let window = NSApp.keyWindow {
			layout.beginSheet(using: info, on: window) { response in
				if response == .changed {
					finish()
				}
			}
		} else if layout.runModal(with: info) == NSApplication.ModalResponse.OK.rawValue {
			finish()
		}
	}

	/// The print panel of the window's part: the program's pages, numbered
	/// from the first page number; for a view, with the choice of its
	/// selection.
	static func print(for session: WorksheetSession) {
		guard let pages = session.printPages() else {
			return
		}
		let accessory = PrintRangeAccessory()
		let view = PrintPagesView(pages: pages) { [weak session] selectionOnly in
			session?.printPages(selectionOnly: selectionOnly)
		}
		view.accessory = accessory
		let info = printInfo(for: pages.setup, fallback: session.paper)
		// The pages are drawn at their scale already.
		info.scalingFactor = 1
		let operation = NSPrintOperation(view: view, printInfo: info)
		operation.jobTitle = session.printInfo().modelName
		// Interface tests print to a file without the panel, which offers
		// saving a PDF only through a menu of its own; the sandbox lets the
		// program write only into its own temporary folder.
		if let name = UserDefaults.standard.string(forKey: Self.printToFileKey), !name.isEmpty {
			operation.printInfo.jobDisposition = .save
			let url = URL(fileURLWithPath: NSTemporaryDirectory()).appending(path: name)
			operation.printInfo.dictionary()[NSPrintInfo.AttributeKey.jobSavingURL] = url
			operation.showsPrintPanel = false
			operation.showsProgressPanel = false
			operation.run()
			session.printedPageCount = CGPDFDocument(url as CFURL)?.numberOfPages
			return
		}
		operation.printPanel.options.insert(.showsPreview)
		if session.canPrintSelection {
			operation.printPanel.addAccessoryController(accessory)
		}
		if let window = NSApp.keyWindow {
			operation.runModal(for: window, delegate: nil, didRun: nil, contextInfo: nil)
		} else {
			operation.run()
		}
	}
}

/// The fields of `PageSetupForm` in the system's page setup panel.
final class PageSetupAccessory: NSViewController, NSPrintPanelAccessorizing {
	private let draft: PageSetupDraft

	init(draft: PageSetupDraft) {
		self.draft = draft
		super.init(nibName: nil, bundle: nil)
		title = String(localized: Strings.pageSetupTitle)
	}

	@available(*, unavailable)
	required init?(coder: NSCoder) {
		fatalError("init(coder:) is not used")
	}

	override func loadView() {
		let hosting = NSHostingView(rootView: PageSetupForm(draft: draft))
		hosting.frame.size = hosting.fittingSize
		view = hosting
		preferredContentSize = hosting.fittingSize
	}

	func localizedSummaryItems() -> [[NSPrintPanel.AccessorySummaryKey: String]] {
		[]
	}
}

/// `Print: All / Selection` in the print panel; the preview follows it.
final class PrintRangeAccessory: NSViewController, NSPrintPanelAccessorizing {
	@objc dynamic var selectionOnly = false

	init() {
		super.init(nibName: nil, bundle: nil)
		title = String(localized: Strings.pageSetupTitle)
	}

	@available(*, unavailable)
	required init?(coder: NSCoder) {
		fatalError("init(coder:) is not used")
	}

	override func loadView() {
		let label = NSTextField(labelWithString: String(localized: Strings.printRange))
		let menu = NSPopUpButton(frame: .zero, pullsDown: false)
		menu.addItems(withTitles: [String(localized: Strings.printAll), String(localized: Strings.printSelection)])
		menu.target = self
		menu.action = #selector(choose(_:))
		menu.setAccessibilityIdentifier("print.range")
		menu.setAccessibilityLabel(String(localized: Strings.printRange))
		let stack = NSStackView(views: [label, menu])
		stack.orientation = .horizontal
		stack.edgeInsets = NSEdgeInsets(top: 12, left: 16, bottom: 12, right: 16)
		stack.frame.size = stack.fittingSize
		view = stack
		preferredContentSize = stack.fittingSize
	}

	@objc private func choose(_ sender: NSPopUpButton) {
		selectionOnly = sender.indexOfSelectedItem == 1
	}

	func localizedSummaryItems() -> [[NSPrintPanel.AccessorySummaryKey: String]] {
		[[.itemName: String(localized: Strings.printRange), .itemDescription: String(localized: selectionOnly ? Strings.printSelection : Strings.printAll)]]
	}

	func keyPathsForValuesAffectingPreview() -> Set<String> {
		["selectionOnly"]
	}
}

/// The pages drawn one under another; AppKit asks for each by its number
/// as printed.
final class PrintPagesView: NSView {
	private var pages: PrintPages
	private var document: CGPDFDocument?
	private var selectionOnly = false
	private let make: (Bool) -> PrintPages?
	weak var accessory: PrintRangeAccessory?

	init(pages: PrintPages, make: @escaping (Bool) -> PrintPages?) {
		self.pages = pages
		self.make = make
		super.init(frame: .zero)
		load()
	}

	@available(*, unavailable)
	required init?(coder: NSCoder) {
		fatalError("init(coder:) is not used")
	}

	override var isFlipped: Bool {
		true
	}

	private func load() {
		document = pages.pdf().flatMap { CGDataProvider(data: $0 as CFData) }.flatMap(CGPDFDocument.init)
		setFrameSize(NSSize(width: pages.paper.width, height: pages.paper.height * CGFloat(max(pages.count, 1))))
	}

	override func knowsPageRange(_ range: NSRangePointer) -> Bool {
		let wanted = accessory?.selectionOnly ?? false
		if wanted != selectionOnly, let changed = make(wanted) {
			selectionOnly = wanted
			pages = changed
			load()
		}
		range.pointee = NSRange(location: pages.firstPageNumber, length: pages.count)
		return true
	}

	override func rectForPage(_ page: Int) -> NSRect {
		NSRect(x: 0, y: CGFloat(page - pages.firstPageNumber) * pages.paper.height, width: pages.paper.width, height: pages.paper.height)
	}

	override func draw(_ dirtyRect: NSRect) {
		guard let document, let context = NSGraphicsContext.current?.cgContext else {
			return
		}
		for index in 0..<pages.count {
			let rect = NSRect(x: 0, y: CGFloat(index) * pages.paper.height, width: pages.paper.width, height: pages.paper.height)
			guard rect.intersects(dirtyRect), let page = document.page(at: index + 1) else {
				continue
			}
			context.saveGState()
			// PDF pages are drawn upward from their bottom left corner.
			context.translateBy(x: rect.minX, y: rect.maxY)
			context.scaleBy(x: 1, y: -1)
			context.drawPDFPage(page)
			context.restoreGState()
		}
	}
}
#endif
