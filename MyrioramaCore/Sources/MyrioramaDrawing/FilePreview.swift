// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import CoreGraphics
import Foundation
import MyrioramaCore
import SwiftUI

/// Pictures of a model file for Finder and Quick Look: a thumbnail with
/// the top left part of the view active when the file was saved, and a PDF
/// with one page per view. The file holds no results of formulas, so the
/// model is calculated first, within a time limit.
public enum FilePreview {
	/// A model read from a file with the values of its formulas.
	public struct Content {
		public let model: Model
		/// Results of formulas by worksheet; empty when the calculation
		/// did not end in time.
		public let results: [WorksheetID: [CellKey: CellValue]]
		/// Whether the calculation ended in time, so the results are shown.
		public let showsResults: Bool
	}

	/// What a preview page or the thumbnail shows of a view.
	public struct Page {
		public let worksheet: Worksheet
		public let view: SheetView
		public let source: HotviewSource
	}

	/// Time the calculation may take before formulas are left out.
	public static let calculationLimit: TimeInterval = 2
	/// The largest part of a view a thumbnail shows, in points.
	public static let thumbnailFragment = CGSize(width: 600, height: 600)
	/// The blank page of an empty model.
	public static let blankThumbnail = CGSize(width: 300, height: 400)
	/// Longer side to shorter side of a thumbnail at most.
	public static let maximumAspect: CGFloat = 3
	/// The largest side of a PDF page.
	public static let maximumPageSide: CGFloat = 14_400
	static let pageMargin: CGFloat = 24
	static let titleSpacing: CGFloat = 12
	static let noteSpacing: CGFloat = 8

	/// Reads a model and calculates it; `nil` for a damaged file or one of
	/// a newer format.
	public static func content(of data: Data, directory: String? = nil, environment: FormulaEnvironment = FormulaEnvironment(), limit: TimeInterval = calculationLimit) -> Content? {
		guard let model = try? FileFormat.decode(data) else {
			return nil
		}
		return content(of: model, directory: directory, environment: environment, limit: limit)
	}

	/// Calculates a model as an opened document does: whole, also when it
	/// is recalculated by hand.
	public static func content(of model: Model, directory: String? = nil, environment: FormulaEnvironment = FormulaEnvironment(), limit: TimeInterval = calculationLimit) -> Content {
		let calculation = Calculation()
		calculation.environment = environment
		calculation.environment.directory = { directory }
		calculation.deadline = Date(timeIntervalSinceNow: limit)
		calculation.recalculateAll(model)
		if calculation.stoppedAtDeadline {
			return Content(model: model, results: [:], showsResults: false)
		}
		var results: [WorksheetID: [CellKey: CellValue]] = [:]
		for sheet in model.worksheets {
			results[sheet.id] = calculation.results(of: sheet.id)
		}
		return Content(model: model, results: results, showsResults: true)
	}

	/// Whether no cell of the model shows a value, entered or calculated.
	public static func isEmpty(_ content: Content) -> Bool {
		func showsNothing(_ value: CellValue) -> Bool {
			value == .blank || value == .text("")
		}
		for sheet in content.model.worksheets {
			if sheet.cells.values.values.contains(where: { !showsNothing($0) }) {
				return false
			}
			if content.results[sheet.id]?.values.contains(where: { !showsNothing($0) }) == true {
				return false
			}
		}
		return true
	}

	/// The views in the order of the preview: the active one first, then
	/// the others in the order of the Browser.
	public static func pages(of model: Model) -> [Page] {
		var pages: [Page] = []
		let first = model.shownView
		if let first, let sheet = model.worksheet(first.worksheet), let view = sheet.view(first.view) {
			pages.append(Page(worksheet: sheet, view: view, source: sheet.source(of: view)))
		}
		for sheet in model.worksheets {
			for view in sheet.views where ViewReference(worksheet: sheet.id, view: view.id) != first {
				pages.append(Page(worksheet: sheet, view: view, source: sheet.source(of: view)))
			}
		}
		return pages
	}

	// MARK: - Thumbnail

	/// The thumbnail: its size in points and what it draws.
	public static func thumbnail(_ content: Content) -> (size: CGSize, view: AnyView) {
		guard !isEmpty(content), let page = pages(of: content.model).first else {
			return (blankThumbnail, AnyView(Color.white.frame(width: blankThumbnail.width, height: blankThumbnail.height)))
		}
		let natural = TablePicture.naturalSize(worksheet: page.worksheet, source: page.source)
		let fragment = CGSize(width: min(natural.width, thumbnailFragment.width), height: min(natural.height, thumbnailFragment.height))
		let size = thumbnailSize(fragment: fragment)
		let picture = TablePicture(worksheet: page.worksheet, source: page.source, results: content.results[page.worksheet.id] ?? [:], size: fragment)
		let view = ZStack(alignment: .topLeading) {
			Color.white
			picture
		}
		.frame(width: size.width, height: size.height)
		.environment(\.colorScheme, .light)
		return (size, AnyView(view))
	}

	/// The size of a thumbnail showing `fragment`: white fills the shorter
	/// side when the fragment is narrower than 1:3 or 3:1.
	public static func thumbnailSize(fragment: CGSize) -> CGSize {
		var size = CGSize(width: max(fragment.width, 1), height: max(fragment.height, 1))
		if size.width > maximumAspect * size.height {
			size.height = size.width / maximumAspect
		} else if size.height > maximumAspect * size.width {
			size.width = size.height / maximumAspect
		}
		return size
	}

	/// The thumbnail as an image, `scale` pixels per point.
	public static func thumbnailImage(_ content: Content, scale: CGFloat) -> CGImage? {
		let thumbnail = thumbnail(content)
		let renderer = ImageRenderer(content: thumbnail.view)
		renderer.scale = scale
		renderer.isOpaque = true
		return renderer.cgImage
	}

	// MARK: - PDF

	/// A page of the PDF: the view's name, its table and the sentences
	/// under it.
	public static func pageView(_ page: Page, content: Content) -> some View {
		let natural = TablePicture.naturalSize(worksheet: page.worksheet, source: page.source)
		// Room left for the table by the margins, the name and the sentences.
		let room = CGSize(width: maximumPageSide - 2 * pageMargin, height: maximumPageSide - 2 * pageMargin - 80)
		let isCut = natural.width > room.width || natural.height > room.height
		let shown = CGSize(width: min(natural.width, room.width), height: min(natural.height, room.height))
		var notes: [String] = []
		if !content.showsResults, page.worksheet.formulas.contains(where: { !$0.text.isEmpty }) {
			notes.append(PreviewStrings.formulaValuesNotShown)
		}
		if isCut {
			notes.append(PreviewStrings.partOfView)
		}
		return VStack(alignment: .leading, spacing: 0) {
			Text(verbatim: PreviewStrings.title(worksheet: page.worksheet.name, view: page.view.name))
				.font(.system(size: 13, weight: .bold))
				.foregroundStyle(Color.black)
				.lineLimit(1)
				.fixedSize()
				.padding(.bottom, titleSpacing)
			TablePicture(worksheet: page.worksheet, source: page.source, results: content.results[page.worksheet.id] ?? [:], size: shown)
			if !notes.isEmpty {
				VStack(alignment: .leading, spacing: 2) {
					ForEach(notes, id: \.self) { note in
						Text(verbatim: note)
							.font(.system(size: 11))
							.foregroundStyle(Color.black)
							.fixedSize()
					}
				}
				.padding(.top, noteSpacing)
			}
		}
		.padding(pageMargin)
		.fixedSize()
		.background(Color.white)
		.environment(\.colorScheme, .light)
	}

	/// The PDF of all views, one page each, sized to its table.
	public static func pdf(_ content: Content) -> Data? {
		let data = NSMutableData()
		guard let consumer = CGDataConsumer(data: data as CFMutableData), let context = CGContext(consumer: consumer, mediaBox: nil, nil) else {
			return nil
		}
		for page in pages(of: content.model) {
			let renderer = ImageRenderer(content: pageView(page, content: content))
			renderer.render { size, draw in
				var box = CGRect(origin: .zero, size: CGSize(width: min(size.width, maximumPageSide), height: min(size.height, maximumPageSide)))
				context.beginPage(mediaBox: &box)
				draw(context)
				context.endPage()
			}
		}
		context.closePDF()
		return data as Data
	}

	/// Size of the first page, the size Quick Look opens the preview at.
	public static func firstPageSize(_ content: Content) -> CGSize {
		guard let page = pages(of: content.model).first else {
			return blankThumbnail
		}
		let renderer = ImageRenderer(content: pageView(page, content: content))
		var result = CGSize.zero
		renderer.render { size, _ in
			result = size
		}
		return result
	}
}

/// Texts of the preview pages, in the module's string catalog.
enum PreviewStrings {
	static func title(worksheet: String, view: String) -> String {
		String(format: String(localized: "preview.title", bundle: .module), worksheet, view)
	}

	static var formulaValuesNotShown: String {
		String(localized: "preview.formulaValuesNotShown", bundle: .module)
	}

	static var partOfView: String {
		String(localized: "preview.partOfView", bundle: .module)
	}
}
