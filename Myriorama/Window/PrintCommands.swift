// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import MyrioramaCore
import MyrioramaDrawing
import SwiftUI

/// Pages ready to print: a view or a presentation.
struct PrintPages {
	let count: Int
	/// The paper as printed, turned for landscape.
	let paper: CGSize
	let setup: PageSetup
	let page: (Int) -> AnyView

	var firstPageNumber: Int {
		setup.firstPageNumber
	}

	/// The pages as a PDF.
	func pdf() -> Data? {
		ViewPrint.pdf(pageCount: count, paper: paper, page: page)
	}
}

extension WorksheetSession {
	// MARK: Page setup

	/// The page setup of the part shown in the window.
	var pageSetup: PageSetup {
		if showsPresentation {
			return presentation.presentation?.settings.pageSetup ?? .presentation
		}
		return view.pageSetup
	}

	/// Sets the page setup of the part shown: one Undo step when it
	/// changes. A presentation's page follows its paper and margins.
	func setPageSetup(_ setup: PageSetup) {
		guard setup != pageSetup else {
			return
		}
		clearMessage()
		if showsPresentation {
			guard let shown = presentation.presentation else {
				return
			}
			var settings = shown.settings
			settings.setPageSetup(setup, fallback: paper)
			performModel(.setPresentationSettings(shown.id, settings), Strings.actionChangePageSetup)
		} else {
			performEdit(.setPageSetup(viewID, setup), Strings.actionChangePageSetup)
		}
	}

	// MARK: Page breaks

	/// The view with the window's selection, as page break commands see it.
	private var viewWithSelection: SheetView {
		var view = view
		view.selection = resolvedSelection
		return view
	}

	var canAddPageBreak: Bool {
		showsView && editor == nil && worksheet.addingPageBreak(in: viewWithSelection, layout: layout) != nil
	}

	var canClearPageBreak: Bool {
		showsView && editor == nil && worksheet.clearingPageBreak(in: viewWithSelection, layout: layout) != nil
	}

	func addPageBreak() {
		guard showsView, let edit = worksheet.addingPageBreak(in: viewWithSelection, layout: layout) else {
			return
		}
		clearMessage()
		performEdit(edit, Strings.actionAddPageBreak)
	}

	func clearPageBreak() {
		guard showsView, let edit = worksheet.clearingPageBreak(in: viewWithSelection, layout: layout) else {
			return
		}
		clearMessage()
		performEdit(edit, Strings.actionClearPageBreak)
	}

	// MARK: Printing

	/// Names for the codes of headers and footers.
	func printInfo(date: Date = Date()) -> PrintInfo {
		let name = document.fileName ?? String(localized: Strings.exportUntitled)
		var path = ""
		if let directory = document.directory, let fileName = document.fileName {
			path = URL(fileURLWithPath: directory).appending(path: fileName).appendingPathExtension("myriorama").path
		}
		return PrintInfo(modelName: name, filePath: path, date: date, locale: locale)
	}

	/// Whether the window can print its selection: a view showing selected
	/// cells or items.
	var canPrintSelection: Bool {
		guard showsView else {
			return false
		}
		switch resolvedSelection {
		case .cells, .items:
			return true
		case .category:
			return false
		}
	}

	/// The pages of the part shown; with `selectionOnly`, of the view's
	/// selection.
	func printPages(selectionOnly: Bool = false) -> PrintPages? {
		let info = printInfo()
		if showsPresentation {
			return presentation.presentation.map { presentationPages($0, info: info) }
		}
		let print = ViewPrint(
			worksheet: worksheet, view: viewWithSelection, results: calculation.results(of: worksheet.id), fallbackPaper: paper,
			selectionOnly: selectionOnly && canPrintSelection, info: info
		)
		return PrintPages(count: print.pageCount, paper: print.paper, setup: print.setup) { AnyView(print.pageView($0)) }
	}

	/// The pages of a presentation in rows from the left, each the area of
	/// one page scaled from the top left corner of the printable area.
	private func presentationPages(_ shown: Presentation, info: PrintInfo) -> PrintPages {
		let settings = shown.settings
		let setup = settings.pageSetup
		let paperSize = setup.paperSize(fallback: paper)
		let count = settings.horizontalPages * settings.verticalPages
		let scale = CGFloat(setup.scaling) / 100
		let leaves = shown.objects.flatMap(\.leaves)
		let results = calculation
		let model = document.model
		let locale = locale
		let linked: (PresentationObject, CGSize) -> AnyView? = { [weak self] object, size in
			self?.printedContent(of: object, size: size, model: model, calculation: results, locale: locale)
		}
		return PrintPages(count: count, paper: CGSize(width: paperSize.width, height: paperSize.height), setup: setup) { index in
			let column = index % settings.horizontalPages
			let row = index / settings.horizontalPages
			let origin = CGPoint(x: CGFloat(column) * settings.pageWidth, y: CGFloat(row) * settings.pageHeight)
			let context = HeaderFooter.Context(
				pageNumber: setup.firstPageNumber + index, pageCount: count, date: info.date, viewName: "", partName: shown.name,
				modelName: info.modelName, filePath: info.filePath, locale: info.locale, timeZone: info.timeZone
			)
			return AnyView(
				PrintedPage(paper: CGSize(width: paperSize.width, height: paperSize.height), margins: setup.margins, header: HeaderFooter.lines(setup.header, context: context), footer: HeaderFooter.lines(setup.footer, context: context)) {
					ZStack(alignment: .topLeading) {
						ForEach(leaves) { object in
							ObjectView(object: object, linked: linked)
								.offset(x: object.frame.x - origin.x - objectMargin, y: object.frame.y - origin.y - objectMargin)
						}
					}
					.frame(width: settings.pageWidth, height: settings.pageHeight, alignment: .topLeading)
					.clipped()
					.scaleEffect(scale, anchor: .topLeading)
				}
				.environment(\.locale, info.locale)
			)
		}
	}

	/// A hotview or chart as printed: drawn, not a picture.
	private func printedContent(of object: PresentationObject, size: CGSize, model: Model, calculation: Calculation, locale: Locale) -> AnyView? {
		if let chart = object.chart {
			guard let data = chartData(of: chart) else {
				return nil
			}
			return AnyView(ChartPicture(data: data, style: object.style, locale: locale).frame(width: size.width, height: size.height))
		}
		guard let hotview = object.hotview, let sheet = model.worksheet(hotview.worksheet), let source = sheet.hotviewSource(hotview, pageItems: document.pageItems(of: hotview.view, in: sheet.id)) else {
			return nil
		}
		let natural = TablePicture.naturalSize(worksheet: sheet, source: source)
		let scale = min(size.width / max(natural.width, 1), size.height / max(natural.height, 1))
		return AnyView(
			TablePicture(worksheet: sheet, source: source, results: calculation.results(of: sheet.id))
				.frame(width: natural.width, height: natural.height, alignment: .topLeading)
				.scaleEffect(scale, anchor: .topLeading)
				.frame(width: size.width, height: size.height, alignment: .topLeading)
		)
	}
}
