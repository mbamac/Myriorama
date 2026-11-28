// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import CoreGraphics
import Foundation
import MyrioramaCore
@testable import MyrioramaDrawing
import Testing

/// Pictures of model files for Finder and Quick Look.
@MainActor
struct FilePreviewTests {
	/// The sample model bundled with the program: the travel model with
	/// two views, `View2` hiding Canada and Japan.
	private func tutorial() throws -> Model {
		let url = URL(fileURLWithPath: #filePath)
			.deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
			.appending(path: "Myriorama/Resources/Tutorial.myriorama")
		return try FileFormat.decode(try Data(contentsOf: url))
	}

	private func item(_ name: String, in sheet: Worksheet) -> ItemID {
		for category in sheet.categories {
			if let item = category.items.first(where: { $0.name == name }) {
				return item.id
			}
		}
		Issue.record("No item \(name)")
		return ItemID()
	}

	/// The colour of a pixel as red, green, blue and alpha bytes.
	private func pixel(_ image: CGImage, x: Int, y: Int) -> [UInt8] {
		var bytes = [UInt8](repeating: 0, count: 4)
		let space = CGColorSpaceCreateDeviceRGB()
		bytes.withUnsafeMutableBytes { buffer in
			let context = CGContext(data: buffer.baseAddress, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4, space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
			context.draw(image, in: CGRect(x: -x, y: -(image.height - 1 - y), width: image.width, height: image.height))
		}
		return bytes
	}

	private func isWhite(_ image: CGImage) -> Bool {
		let step = max(1, min(image.width, image.height) / 20)
		for x in stride(from: 0, to: image.width, by: step) {
			for y in stride(from: 0, to: image.height, by: step) where pixel(image, x: x, y: y).prefix(3).contains(where: { $0 < 250 }) {
				return false
			}
		}
		return true
	}

	@Test(arguments: [
		(CGSize(width: 600, height: 100), CGSize(width: 600, height: 200)),
		(CGSize(width: 100, height: 600), CGSize(width: 200, height: 600)),
		(CGSize(width: 300, height: 200), CGSize(width: 300, height: 200)),
		(CGSize(width: 600, height: 200), CGSize(width: 600, height: 200)),
	])
	func thumbnailProportionsStayWithinOneToThree(fragment: CGSize, expected: CGSize) {
		#expect(FilePreview.thumbnailSize(fragment: fragment) == expected)
	}

	@Test func aNewModelIsEmptyAndGivesABlankWhitePage() throws {
		let content = FilePreview.content(of: Model.makeNew())
		#expect(FilePreview.isEmpty(content))
		#expect(FilePreview.thumbnail(content).size == FilePreview.blankThumbnail)
		let image = try #require(FilePreview.thumbnailImage(content, scale: 1))
		#expect(image.width == Int(FilePreview.blankThumbnail.width))
		#expect(isWhite(image))
	}

	@Test func theThumbnailShowsTheActiveViewOnWhite() throws {
		var model = try tutorial()
		let sheet = model.worksheets[0]
		let content = FilePreview.content(of: model)
		#expect(!FilePreview.isEmpty(content))
		let full = FilePreview.thumbnail(content).size
		let image = try #require(FilePreview.thumbnailImage(content, scale: 2))
		#expect(image.width == Int(full.width * 2))
		#expect(image.height == Int(full.height * 2))
		#expect(!isWhite(image))
		// The active view hides two countries: its picture is shorter.
		model.activeView = ViewReference(worksheet: sheet.id, view: sheet.views[1].id)
		let other = FilePreview.thumbnail(FilePreview.content(of: model)).size
		#expect(other.height < full.height)
		let natural = TablePicture.naturalSize(worksheet: sheet, source: sheet.source(of: sheet.views[1]))
		#expect(other == FilePreview.thumbnailSize(fragment: CGSize(width: min(natural.width, 600), height: min(natural.height, 600))))
	}

	@Test func theFirstPageIsTheActiveViewThenTheBrowserOrder() throws {
		var model = try tutorial()
		let sheet = model.worksheets[0]
		#expect(FilePreview.pages(of: model).map(\.view.name) == ["Full Report", "View2"])
		model.activeView = ViewReference(worksheet: sheet.id, view: sheet.views[1].id)
		#expect(FilePreview.pages(of: model).map(\.view.name) == ["View2", "Full Report"])
		// A view that is gone leaves the first one first.
		model.activeView = ViewReference(worksheet: sheet.id, view: ViewID())
		#expect(FilePreview.pages(of: model).map(\.view.name) == ["Full Report", "View2"])
	}

	@Test func pagesFollowHiddenItemsAsTheWindowShowsThem() throws {
		let model = try tutorial()
		let pages = FilePreview.pages(of: model)
		#expect(pages[0].source.layout.rows.count == 15)
		#expect(pages[1].source.layout.rows.count == 9)
	}

	@Test func theFileGivesOnePDFPagePerViewSizedToTheTable() throws {
		let data = try FileFormat.encode(try tutorial())
		let content = try #require(FilePreview.content(of: data))
		let pdf = try #require(FilePreview.pdf(content))
		let document = try #require(CGPDFDocument(CGDataProvider(data: pdf as CFData)!))
		#expect(document.numberOfPages == 2)
		let pages = FilePreview.pages(of: content.model)
		for (index, page) in pages.enumerated() {
			let box = try #require(document.page(at: index + 1)).getBoxRect(.mediaBox)
			let natural = TablePicture.naturalSize(worksheet: page.worksheet, source: page.source)
			#expect(box.width >= natural.width + 48)
			#expect(box.height >= natural.height + 48)
			#expect(box.height < natural.height + 120)
		}
		#expect(FilePreview.firstPageSize(content).width >= TablePicture.naturalSize(worksheet: pages[0].worksheet, source: pages[0].source).width + 48)
	}

	@Test func previewValuesAreTheProgramsResults() throws {
		let model = try tutorial()
		let sheet = model.worksheets[0]
		let content = FilePreview.content(of: model)
		#expect(content.showsResults)
		let calculation = Calculation()
		calculation.recalculateAll(model)
		#expect(content.results[sheet.id] == calculation.results(of: sheet.id))
		let category = try #require(sheet.categories.first { $0.name == "Country" })
		let total = try #require(category.items.first { $0.name == "Total" }).id
		for (travel, this, next) in [("Planes", 745.0, 894.0), ("Trains", 890, 1068), ("Automobiles", 535, 642)] {
			var shown: [Double] = []
			for hours in ["This Year", "Next Year"] {
				let ids = [item(travel, in: sheet), item(hours, in: sheet), total]
				let key = CellKey(sheet.categories.map { category in ids.first { id in category.item(id) != nil }! })
				if case .number(let number)? = content.results[sheet.id]?[key] {
					shown.append(number)
				}
			}
			#expect(shown == [this, next])
		}
	}

	@Test func aCalculationPastTheLimitLeavesFormulasOut() throws {
		let model = try tutorial()
		let content = FilePreview.content(of: model, limit: -1)
		#expect(!content.showsResults)
		#expect(content.results.isEmpty)
		// Entered values still show.
		#expect(!FilePreview.isEmpty(content))
		#expect(FilePreview.pdf(content) != nil)
	}

	@Test func aCalculationWithinTheLimitShowsResults() throws {
		let content = FilePreview.content(of: try tutorial(), limit: 60)
		#expect(content.showsResults)
	}

	@Test func aDamagedOrNewerFileGivesNothing() throws {
		#expect(FilePreview.content(of: Data("not a model".utf8)) == nil)
		#expect(FilePreview.content(of: Data(#"{"formatVersion": 99, "worksheets": []}"#.utf8)) == nil)
	}

	@Test func previewTextsComeFromTheCatalog() {
		#expect(PreviewStrings.title(worksheet: "Travel", view: "View2") == "Travel — View2")
		#expect(PreviewStrings.formulaValuesNotShown == "Values calculated by formulas aren’t shown.")
		#expect(PreviewStrings.partOfView == "Only part of this view fits on the page.")
	}
}
