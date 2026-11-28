// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation
import Testing
@testable import MyrioramaCore

private let english = Locale(identifier: "en_US")
private let recognizer = EntryRecognizer(locale: english, currentYear: 2026)

private func texts(_ records: [[TextFileField]]) -> [[String]] {
	records.map { $0.map(\.text) }
}

private func imported(_ text: String, delimiter: TextDelimiter = .tab, options: TextImportOptions) -> ImportedWorksheet {
	TextImport.worksheet(from: TextFile.records(of: text, delimiter: delimiter), options: options, name: "Worksheet1", recognizer: recognizer)
}

private extension Worksheet {
	func names(_ index: Int) -> [String] {
		categories[index].items.map(\.name)
	}

	/// The value at a row and a column, both by position.
	func value(row: Int, column: Int) -> CellValue? {
		cells[CellKey([categories[0].items[row].id, categories[1].items[column].id])]
	}

	func format(row: Int, column: Int) -> NumberFormat? {
		StyleResolver(set: styleSet(for: views[0]), worksheet: self).style(for: CellKey([categories[0].items[row].id, categories[1].items[column].id])).format
	}
}

struct TextFileTests {
	@Test(arguments: [
		(TextDelimiter.tab, "a\tb\tc"), (.comma, "a,b,c"), (.semicolon, "a;b;c"), (.space, "a b c"), (.other("*"), "a*b*c"),
	])
	func delimitedFieldsSplitOnEachDelimiter(delimiter: TextDelimiter, line: String) {
		#expect(texts(TextFile.records(of: line, delimiter: delimiter)) == [["a", "b", "c"]])
	}

	@Test func consecutiveSpacesAreOneSeparatorOnlyForSpace() {
		#expect(texts(TextFile.records(of: "  a  b   c  \n", delimiter: .space)) == [["a", "b", "c"]])
		#expect(texts(TextFile.records(of: "a,,b,", delimiter: .comma)) == [["a", "", "b", ""]])
		#expect(texts(TextFile.records(of: "a\t\tb", delimiter: .tab)) == [["a", "", "b"]])
	}

	@Test func quotedFieldsKeepDelimitersQuotesAndLineBreaks() {
		let records = TextFile.records(of: "\"a,b\",\"say \"\"hi\"\"\",\"two\nlines\",\"123\",x\"y\n", delimiter: .comma)
		#expect(records == [[
			TextFileField("a,b", quoted: true), TextFileField("say \"hi\"", quoted: true), TextFileField("two\nlines", quoted: true),
			TextFileField("123", quoted: true), TextFileField("x\"y"),
		]])
		#expect(texts(TextFile.records(of: "\"617 555 1234\" 5", delimiter: .space)) == [["617 555 1234", "5"]])
	}

	@Test func unquotedFieldsLoseSurroundingBlanks() {
		#expect(texts(TextFile.records(of: "  a b  ,\t c ", delimiter: .comma)) == [["a b", "c"]])
	}

	@Test func lineEndingsAndBlankLines() {
		#expect(texts(TextFile.records(of: "a\r\nb\rc\n\n\nd\n", delimiter: .tab)) == [["a"], ["b"], ["c"], ["d"]])
		#expect(TextFile.records(of: "", delimiter: .tab).isEmpty)
		#expect(TextFile.records(of: "\n  \n", delimiter: .comma).isEmpty)
	}

	@Test func shortRecordsAreFilledWithEmptyFields() {
		#expect(texts(TextFile.records(of: "a,b,c\nd\n", delimiter: .comma)) == [["a", "b", "c"], ["d", "", ""]])
	}

	@Test func suggestedDelimiterFollowsTheExtension() {
		#expect(TextDelimiter.suggested(forPathExtension: "CSV") == .comma)
		#expect(TextDelimiter.suggested(forPathExtension: "tsv") == .tab)
		#expect(TextDelimiter.suggested(forPathExtension: "txt") == nil)
	}

	@Test func otherDelimiterIsOneCharacterButNotAQuote() {
		#expect(TextDelimiter.isValidOther("*"))
		#expect(!TextDelimiter.isValidOther(""))
		#expect(!TextDelimiter.isValidOther("**"))
		#expect(!TextDelimiter.isValidOther("\""))
	}
}

struct TextEncodingTests {
	@Test func utf8WithAndWithoutByteOrderMark() throws {
		let plain = Data("Zürich".utf8)
		#expect(try TextFile.decode(plain, encoding: .automatic) == ("Zürich", .utf8))
		#expect(try TextFile.decode(Data([0xEF, 0xBB, 0xBF]) + plain, encoding: .automatic) == ("Zürich", .utf8))
		#expect(try TextFile.decode(Data([0xEF, 0xBB, 0xBF]) + plain, encoding: .utf8).text == "Zürich")
	}

	@Test func utf16WithByteOrderMarkInBothOrders() throws {
		let little = Data([0xFF, 0xFE]) + "Olé".data(using: .utf16LittleEndian)!
		let big = Data([0xFE, 0xFF]) + "Olé".data(using: .utf16BigEndian)!
		#expect(try TextFile.decode(little, encoding: .automatic) == ("Olé", .utf16))
		#expect(try TextFile.decode(big, encoding: .automatic) == ("Olé", .utf16))
		#expect(try TextFile.decode("Olé".data(using: .utf16LittleEndian)!, encoding: .utf16).text == "Olé")
	}

	@Test func invalidUtf8FallsBackToWindowsLatin1() throws {
		let data = Data([0x63, 0x61, 0x66, 0xE9, 0x20, 0x80])
		#expect(try TextFile.decode(data, encoding: .automatic) == ("café €", .windowsLatin1))
	}

	@Test func chosenEncodingOverridesDetection() throws {
		let data = Data("é".utf8)
		#expect(try TextFile.decode(data, encoding: .isoLatin1).text == "Ã©")
		#expect(try TextFile.decode(Data([0x82]), encoding: .dosLatinUS).text == "é")
		#expect(try TextFile.decode(Data([0x8E]), encoding: .macRoman).text == "é")
	}

	@Test func invalidBytesInAChosenUnicodeEncodingAreRefused() {
		#expect(throws: TextDecodingError.self) {
			try TextFile.decode(Data([0x63, 0xE9]), encoding: .utf8)
		}
		#expect(throws: TextDecodingError.self) {
			try TextFile.decode(Data([0x63, 0x00, 0x64]), encoding: .utf16)
		}
	}
}

struct TextImportTests {
	static let example = "XXX*Jan*Feb*Mar\nSales*$6,000*$6,500*$7,000\nCosts*$4,000*$4,000*$5,000\nProfits\n"

	@Test func exampleWithStarDelimiterGivesNamedRowsAndColumnsInCurrency() throws {
		let records = TextFile.records(of: Self.example, delimiter: .other("*"))
		let options = TextImport.suggestedOptions(for: records, recognizer: recognizer)
		#expect(options == TextImportOptions(firstRowNames: true, firstColumnNames: true))
		let result = TextImport.worksheet(from: records, options: options, name: "Worksheet1", recognizer: recognizer)
		let sheet = result.worksheet
		#expect(sheet.name == "Worksheet1")
		#expect(sheet.categories.map(\.name) == ["Category A", "Category B"])
		#expect(sheet.names(0) == ["Sales", "Costs", "Profits"])
		#expect(sheet.names(1) == ["Jan", "Feb", "Mar"])
		let values: [[Double]] = [[6000, 6500, 7000], [4000, 4000, 5000]]
		for (row, numbers) in values.enumerated() {
			for (column, number) in numbers.enumerated() {
				#expect(sheet.value(row: row, column: column) == .number(number))
				let format = try #require(sheet.format(row: row, column: column))
				#expect(ValueFormatter(locale: english).text(for: number, format: format) == "$" + number.formatted(.number.locale(english).grouping(.automatic)))
			}
		}
		#expect((0..<3).allSatisfy { sheet.value(row: 2, column: $0) == nil })
		#expect(!result.renamedItems)
		#expect(sheet.views.count == 1 && sheet.views[0].name == "View1")
		#expect(sheet.views[0].rows == [sheet.categories[0].id] && sheet.views[0].columns == [sheet.categories[1].id])
		#expect(sheet.views[0].selection == .cell(CellKey([sheet.categories[0].items[0].id, sheet.categories[1].items[0].id])))
	}

	@Test func withoutNameOptionsItemsGetDefaultNames() {
		let sheet = imported("1\t2\n3\t4\n", options: TextImportOptions()).worksheet
		#expect(sheet.names(0) == ["Item A1", "Item A2"])
		#expect(sheet.names(1) == ["Item B1", "Item B2"])
		#expect(sheet.categories[0].nextNumber == 3)
		#expect(sheet.value(row: 1, column: 0) == .number(3))
	}

	@Test func eachNameOptionAlone() {
		let text = "x\ty\nA\t1\nB\t2\n"
		let rowNames = imported(text, options: TextImportOptions(firstRowNames: true)).worksheet
		#expect(rowNames.names(0) == ["Item A1", "Item A2"])
		#expect(rowNames.names(1) == ["x", "y"])
		#expect(rowNames.value(row: 0, column: 0) == .text("A"))
		let columnNames = imported(text, options: TextImportOptions(firstColumnNames: true)).worksheet
		#expect(columnNames.names(0) == ["x", "A", "B"])
		#expect(columnNames.names(1) == ["Item B1"])
		#expect(columnNames.value(row: 2, column: 0) == .number(2))
	}

	@Test func namesAreSuggestedOnlyForATextHeaderOverNumbers() {
		func suggested(_ text: String) -> TextImportOptions {
			TextImport.suggestedOptions(for: TextFile.records(of: text, delimiter: .comma), recognizer: recognizer)
		}
		#expect(suggested("a,b\n1,2\n") == TextImportOptions(firstRowNames: true))
		#expect(suggested("a,1\n1,2\n") == TextImportOptions())
		#expect(suggested("a,b\n") == TextImportOptions())
		#expect(suggested("a,b\nc,d\n") == TextImportOptions(firstColumnNames: true))
		#expect(suggested("\"1\",b\n2,3\n") == TextImportOptions(firstRowNames: true))
		#expect(suggested(",b\nc,1\nd,2\n") == TextImportOptions(firstRowNames: true, firstColumnNames: true))
		#expect(suggested("1,b\n2,3\n") == TextImportOptions())
	}

	@Test func takenNamesGetANumberInFileOrder() {
		let result = imported("x,Jan,Jan,jan,Category A\nJan,1,2,3,4\nB,5,6,7,8\n", delimiter: .comma, options: TextImportOptions(firstRowNames: true, firstColumnNames: true))
		#expect(result.worksheet.names(0) == ["Jan", "B"])
		#expect(result.worksheet.names(1) == ["Jan 2", "Jan 3", "jan 4", "Category A 2"])
		#expect(result.renamedItems)
	}

	@Test func namesAreTrimmedWithLineBreaksAsSpacesAndEmptyOnesDefault() {
		let sheet = imported("x,\"Two\nWords \",,c\n", delimiter: .comma, options: TextImportOptions(firstRowNames: true, firstColumnNames: true)).worksheet
		#expect(sheet.names(1) == ["Two Words", "Item B2", "c"])
		#expect(sheet.names(0) == ["Item A1"])
	}

	@Test func fieldsAreReadAsTypedUnlessQuoted() {
		let sheet = imported("\"123\",123,=A,@NA,\"\",,25-Sep-93,+5\n", delimiter: .comma, options: TextImportOptions()).worksheet
		#expect(sheet.value(row: 0, column: 0) == .text("123"))
		#expect(sheet.value(row: 0, column: 1) == .number(123))
		#expect(sheet.value(row: 0, column: 2) == .text("=A"))
		#expect(sheet.value(row: 0, column: 3) == .na)
		#expect(imported("@ERR\n", options: TextImportOptions()).worksheet.value(row: 0, column: 0) == .error)
		#expect(sheet.value(row: 0, column: 4) == nil)
		#expect(sheet.value(row: 0, column: 5) == nil)
		#expect(sheet.value(row: 0, column: 6) == .number(Double(DateSerial.serial(year: 1993, month: 9, day: 25)!)))
		#expect(sheet.format(row: 0, column: 6) != .general)
		#expect(sheet.value(row: 0, column: 7) == .number(5))
		#expect(sheet.names(1).count == 8)
	}

	@Test func aHeaderWithoutDataGivesOneEmptyRow() {
		let sheet = imported("a\tb\n", options: TextImportOptions(firstRowNames: true)).worksheet
		#expect(sheet.names(0) == ["Item A1"])
		#expect(sheet.names(1) == ["a", "b"])
		#expect(sheet.cells.count == 0)
	}

	@Test func worksheetAddedToAModelTakesTheNextName() {
		var model = Model.makeNew()
		#expect(model.addedWorksheetName == "Worksheet2")
		model.worksheets.append(Worksheet.makeNew(name: "Worksheet3"))
		#expect(model.addedWorksheetName == "Worksheet4")
	}
}

struct TextExportTests {
	/// The travel example: Country in the rows, Hours in the columns, Travel
	/// in the page area showing Planes, Next Year calculated.
	static func travelView() throws -> (Worksheet, SheetView, Calculation) {
		var worksheet = try makeCountryModel().worksheets[0]
		worksheet.apply(.setFormulas(worksheet.formulasSettingText("Next Year = This Year * 1.2", at: 0)))
		var view = worksheet.views[0]
		view.arrangement = Arrangement(rows: [worksheet.named("Country").id], columns: [worksheet.named("Hours").id], pages: [worksheet.named("Travel").id])
		view.pageItems = [worksheet.named("Travel").id: worksheet.item("Planes")]
		worksheet.views[0] = view
		return (worksheet, view, calculated(worksheet))
	}

	static func export(_ worksheet: Worksheet, _ view: SheetView, _ calculation: Calculation, _ options: TextExportOptions = TextExportOptions()) -> String {
		TextExport.text(of: [ExportedView(worksheet: worksheet, view: view)], options: options, locale: english) { calculation.value(at: $1, in: $0) }
	}

	@Test func pagesAreBlocksUnderOneHeader() throws {
		let (worksheet, view, calculation) = try Self.travelView()
		let text = Self.export(worksheet, view, calculation)
		#expect(text == """
			Country\tThis Year\tNext Year
			Canada\t740\t888
			Japan\t430\t516
			France\t320\t384
			Germany\t425\t510
			Canada\t140\t168
			Japan\t290\t348
			France\t460\t552
			Germany\t430\t516
			Canada\t640\t768
			Japan\t150\t180
			France\t210\t252
			Germany\t325\t390

			""")
		let separated = Self.export(worksheet, view, calculation, TextExportOptions(viewSeparator: true))
		#expect(separated.components(separatedBy: "\n\n").count == 3)
		#expect(separated.hasSuffix("390\n"))
	}

	/// T20: the exported view read back with both name options.
	@Test func exportedViewImportsBackWithPlanesFirst() throws {
		let (worksheet, view, calculation) = try Self.travelView()
		let text = Self.export(worksheet, view, calculation)
		let records = TextFile.records(of: text, delimiter: .tab)
		#expect(TextImport.suggestedOptions(for: records, recognizer: recognizer) == TextImportOptions(firstRowNames: true, firstColumnNames: true))
		let result = TextImport.worksheet(from: records, options: TextImportOptions(firstRowNames: true, firstColumnNames: true), name: "Worksheet1", recognizer: recognizer)
		let sheet = result.worksheet
		#expect(sheet.names(1) == ["This Year", "Next Year"])
		#expect(sheet.names(0) == [
			"Canada", "Japan", "France", "Germany", "Canada 2", "Japan 2", "France 2", "Germany 2", "Canada 3", "Japan 3", "France 3", "Germany 3",
		])
		#expect(result.renamedItems)
		// Planes, then Trains and Automobiles, country by country.
		let rows: [[Double]] = [
			[740, 888], [430, 516], [320, 384], [425, 510],
			[140, 168], [290, 348], [460, 552], [430, 516],
			[640, 768], [150, 180], [210, 252], [325, 390],
		]
		for (row, values) in rows.enumerated() {
			#expect(sheet.value(row: row, column: 0) == .number(values[0]), "row \(row)")
			#expect(sheet.value(row: row, column: 1) == .number(values[1]), "row \(row)")
		}
	}

	@Test func withoutItemNamesOnlyValues() throws {
		let (worksheet, view, calculation) = try Self.travelView()
		let text = Self.export(worksheet, view, calculation, TextExportOptions(itemNames: false, delimiter: .comma))
		#expect(text.hasPrefix("740,888\n430,516\n"))
		#expect(text.split(separator: "\n").count == 12)
	}

	@Test func rawAndFormattedValuesErrorsAndText() {
		var sheet = makeSheet([("Line", ["A", "B", "C", "D", "E"]), ("Column", ["X"])])
		sheet.apply(.setCells([
			sheet.cell("A", "X"): .number(6000.5), sheet.cell("B", "X"): .error, sheet.cell("C", "X"): .na,
			sheet.cell("D", "X"): .text("123"), sheet.cell("E", "X"): .text("a,b"),
		]))
		sheet.apply(sheet.styling(cells: [sheet.cell("A", "X")], in: sheet.views[0], with: Style(format: .number(NumberOptions(places: 2, currency: true, thousands: true))))!)
		let calculation = calculated(sheet)
		let raw = Self.export(sheet, sheet.views[0], calculation, TextExportOptions(delimiter: .comma))
		#expect(raw == "Line,X\nA,6000.5\nB,Error\nC,NA\nD,\"123\"\nE,\"a,b\"\n")
		let shown = Self.export(sheet, sheet.views[0], calculation, TextExportOptions(formattedValues: true, delimiter: .comma))
		#expect(shown == "Line,X\nA,\"$6,000.50\"\nB,Error\nC,NA\nD,123\nE,\"a,b\"\n")
	}

	@Test func rawDatesAreSerialNumbersAndTextReadAsSomethingElseIsQuoted() {
		var sheet = makeSheet([("Line", ["A", "B", "C"]), ("Column", ["X"])])
		let serial = Double(DateSerial.serial(year: 1993, month: 9, day: 25)!)
		sheet.apply(.setCells([sheet.cell("A", "X"): .number(serial), sheet.cell("B", "X"): .text("@NA"), sheet.cell("C", "X"): .text("25-Sep-93")]))
		sheet.apply(sheet.styling(cells: [sheet.cell("A", "X")], in: sheet.views[0], with: Style(format: .code("d-Mon-yy")))!)
		let calculation = calculated(sheet)
		let raw = Self.export(sheet, sheet.views[0], calculation, TextExportOptions(itemNames: false))
		#expect(raw == "\(Int(serial))\n\"@NA\"\n\"25-Sep-93\"\n")
		let records = TextFile.records(of: raw, delimiter: .tab)
		let back = TextImport.worksheet(from: records, options: TextImportOptions(), name: "Worksheet1", recognizer: recognizer).worksheet
		#expect(back.value(row: 1, column: 0) == .text("@NA"))
		#expect(back.value(row: 2, column: 0) == .text("25-Sep-93"))
	}

	@Test func severalColumnCategoriesGiveOneHeaderLineEach() {
		let sheet = makeSheet([("Line", ["Sales"]), ("Year", ["2025", "2026"]), ("Quarter", ["Q1", "Q2"])])
		var view = sheet.views[0]
		view.arrangement = Arrangement(rows: [sheet.categories[0].id], columns: [sheet.categories[1].id, sheet.categories[2].id])
		let text = Self.export(sheet, view, calculated(sheet))
		#expect(text == "\t2025\t2025\t2026\t2026\nLine\tQ1\tQ2\tQ1\tQ2\nSales\t\t\t\t\n")
	}

	@Test func severalRowCategoriesWithGroupsGiveFullLabels() throws {
		var sheet = makeSheet([("Location", ["Lakeville", "Franklin"]), ("Line Items", ["Sales", "Costs"]), ("Month", ["Jan", "Feb", "Mar"])])
		_ = try sheet.group(["Sales", "Costs"], in: "Line Items", as: "Johnson")
		var view = sheet.views[0]
		view.arrangement = Arrangement(rows: [sheet.named("Location").id, sheet.named("Line Items").id], columns: [sheet.named("Month").id])
		sheet.views[0] = view
		sheet.enter(["Jan": 6000, "Feb": 6500, "Mar": 7000], at: "Lakeville", "Sales")
		let lines = Self.export(sheet, view, calculated(sheet)).split(separator: "\n", omittingEmptySubsequences: false)
		#expect(lines[0] == "Location\tLine Items\tJan\tFeb\tMar")
		#expect(lines[1] == "Lakeville\tJohnson.Sales\t6000\t6500\t7000")
		#expect(lines[4] == "Franklin\tJohnson.Costs\t\t\t")
	}

	@Test func hiddenItemsAreLeftOutAndCollapsedGroupsShowTheirSummary() throws {
		var sheet = makeSheet([("Line", ["A", "B", "C"]), ("Column", ["X"])])
		_ = try sheet.group(["A", "B"], in: "Line", as: "G")
		_ = try sheet.addSummary(.total, to: "G", in: "Line")
		var view = sheet.views[0]
		view.collapsed = [sheet.named("Line").groups[0].id]
		view.hidden = [HiddenItem(category: sheet.named("Line").id, item: sheet.item("C"))]
		let text = Self.export(sheet, view, calculated(sheet))
		#expect(text == "Line\tX\nG.Total\t0\n")
	}

	@Test func fieldsAreQuotedForTheDelimiterQuotesLineBreaksAndBlanks() {
		var sheet = makeSheet([("Line", ["A"]), ("Column", ["X", "Y", "Z", "W"])])
		sheet.apply(.setCells([
			sheet.cell("A", "X"): .text("a b"), sheet.cell("A", "Y"): .text("say \"hi\""),
			sheet.cell("A", "Z"): .text("two\nlines"), sheet.cell("A", "W"): .text(" pad"),
		]))
		let calculation = calculated(sheet)
		let spaced = Self.export(sheet, sheet.views[0], calculation, TextExportOptions(itemNames: false, delimiter: .space))
		#expect(spaced == "\"a b\" \"say \"\"hi\"\"\" \"two\nlines\" \" pad\"\n")
		let starred = Self.export(sheet, sheet.views[0], calculation, TextExportOptions(itemNames: false, delimiter: .other("*")))
		#expect(starred == "a b*\"say \"\"hi\"\"\"*\"two\nlines\"*\" pad\"\n")
		#expect(texts(TextFile.records(of: spaced, delimiter: .space)) == [["a b", "say \"hi\"", "two\nlines", " pad"]])
		var gaps = makeSheet([("Line", ["A"]), ("Column", ["X", "Y", "Z"])])
		gaps.apply(.setCells([gaps.cell("A", "X"): .number(1), gaps.cell("A", "Z"): .number(3)]))
		let gapped = Self.export(gaps, gaps.views[0], calculated(gaps), TextExportOptions(itemNames: false, delimiter: .space))
		#expect(gapped == "1 \"\" 3\n")
		#expect(texts(TextFile.records(of: gapped, delimiter: .space)) == [["1", "", "3"]])
	}

	@Test func severalViewsFollowEachOtherWithOwnHeaders() {
		let first = makeSheet([("Line", ["A"]), ("Column", ["X"])])
		let second = makeSheet([("Row", ["B"]), ("Col", ["Y"])])
		let views = [ExportedView(worksheet: first, view: first.views[0]), ExportedView(worksheet: second, view: second.views[0])]
		let calculation = Calculation()
		let joined = TextExport.text(of: views, options: TextExportOptions(), locale: english) { calculation.value(at: $1, in: $0) }
		#expect(joined == "Line\tX\nA\t\nRow\tY\nB\t\n")
		let separated = TextExport.text(of: views, options: TextExportOptions(viewSeparator: true), locale: english) { calculation.value(at: $1, in: $0) }
		#expect(separated == "Line\tX\nA\t\n\nRow\tY\nB\t\n")
	}

	@Test func suggestedExtensionFollowsTheDelimiter() {
		#expect(TextExport.pathExtension(for: .tab) == "tsv")
		#expect(TextExport.pathExtension(for: .comma) == "csv")
		#expect(TextExport.pathExtension(for: .semicolon) == "txt")
	}
}
