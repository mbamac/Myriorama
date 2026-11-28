// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation
import Testing
@testable import MyrioramaCore

struct SeriesTests {
	@Test(arguments: [
		("January", "February"), ("December", "January"), ("Jan", "Feb"), ("Dec", "Jan"),
		("JAN", "FEB"), ("jan", "feb"), ("Monday", "Tuesday"), ("Sun", "Mon"), ("SUNDAY", "MONDAY"),
		("1993", "1994"), ("1", "2"), ("9", "10"), ("007", "008"),
		("Quarter 1", "Quarter 2"), ("Quarter 4", "Quarter 1"), ("QUARTER 3", "QUARTER 4"),
		("Q1 1993", "Q2 1993"), ("Q4 1993", "Q1 1994"), ("q1 '93", "q2 '93"), ("q4 '99", "q1 '00"),
		("A", "B"), ("Z", "AA"), ("AZ", "BA"), ("z", "aa"),
		("Part 1", "Part 2"), ("X003", "X004"), ("X999", "X1000"), ("10-a", "11-a"),
	])
	func nextTerm(_ name: String, _ next: String) {
		#expect(Series.term(after: name, step: 1) == next)
	}

	@Test(arguments: [
		("February", "January"), ("January", "December"), ("Quarter 1", "Quarter 4"),
		("Q1 1994", "Q4 1993"), ("1994", "1993"), ("2", "1"), ("B", "A"), ("AA", "Z"), ("X004", "X003"),
	])
	func previousTerm(_ name: String, _ previous: String) {
		#expect(Series.term(after: name, step: -1) == previous)
	}

	@Test(arguments: ["1", "X000", "A"])
	func noTermBeforeTheFirst(_ name: String) {
		#expect(Series.term(after: name, step: -1) == nil)
	}

	@Test(arguments: ["Planes", "This Year", "East", "Total", "May Day"])
	func wordsAreNotSeries(_ name: String) {
		#expect(Series.term(after: name, step: 1) == nil)
	}

	@Test func quarterWithYearIsRecognizedBeforeTextWithNumber() {
		#expect(Series.term(after: "Q4 2001", step: 1) == "Q1 2002")
	}
}

struct SeriesNamingTests {
	private func worksheetWithRow(named name: String) throws -> Worksheet {
		var worksheet = Model.makeNew().worksheets[0]
		let row = worksheet.rowCategory
		worksheet.apply(try #require(try worksheet.renameItem(row.items[0].id, in: row.id, to: name)))
		return worksheet
	}

	@Test(arguments: [("Jan", "Feb"), ("Quarter 4", "Quarter 1"), ("X003", "X004"), ("1994", "1995")])
	func returnAfterSeriesNameAddsNextTerm(_ name: String, _ next: String) throws {
		var worksheet = try worksheetWithRow(named: name)
		let row = worksheet.rowCategory
		worksheet.apply(worksheet.addItem(in: row.id, next: row.items[0].id, before: false).edit)
		#expect(worksheet.itemNames(worksheet.rowCategory) == [name, next])
	}

	@Test func addingBeforeUsesPreviousTerm() throws {
		var worksheet = try worksheetWithRow(named: "Feb")
		let row = worksheet.rowCategory
		worksheet.apply(worksheet.addItem(in: row.id, next: row.items[0].id, before: true).edit)
		#expect(worksheet.itemNames(worksheet.rowCategory) == ["Jan", "Feb"])
	}

	@Test func noPreviousTermFallsBackToDefaultName() throws {
		var worksheet = try worksheetWithRow(named: "1")
		let row = worksheet.rowCategory
		worksheet.apply(worksheet.addItem(in: row.id, next: row.items[0].id, before: true).edit)
		#expect(worksheet.itemNames(worksheet.rowCategory) == ["Item A2", "1"])
	}

	@Test func takenTermIsSkipped() throws {
		var worksheet = try worksheetWithRow(named: "Jan")
		let column = worksheet.columnCategory
		worksheet.apply(try #require(try worksheet.renameItem(column.items[0].id, in: column.id, to: "Feb")))
		let row = worksheet.rowCategory
		worksheet.apply(worksheet.addItem(in: row.id, next: row.items[0].id, before: false).edit)
		#expect(worksheet.itemNames(worksheet.rowCategory) == ["Jan", "Mar"])
	}

	@Test func severalItemsContinueTheSeriesInOrder() throws {
		var worksheet = try worksheetWithRow(named: "Quarter 3")
		let row = worksheet.rowCategory
		let added = try worksheet.addItems(in: row.id, next: row.items[0].id, before: false, count: 3)
		worksheet.apply(added.edit)
		#expect(worksheet.itemNames(worksheet.rowCategory) == ["Quarter 3", "Quarter 4", "Quarter 1", "Quarter 2"])
		#expect(added.items == Array(worksheet.rowCategory.items[1...].map(\.id)))
	}

	@Test func severalItemsBeforeStandInSeriesOrder() throws {
		var worksheet = try worksheetWithRow(named: "Apr")
		let row = worksheet.rowCategory
		worksheet.apply(try worksheet.addItems(in: row.id, next: row.items[0].id, before: true, count: 3).edit)
		#expect(worksheet.itemNames(worksheet.rowCategory) == ["Jan", "Feb", "Mar", "Apr"])
	}

	@Test func defaultNamesFollowTheCounter() throws {
		var worksheet = Model.makeNew().worksheets[0]
		let row = worksheet.rowCategory
		worksheet.apply(try worksheet.addItems(in: row.id, next: row.items[0].id, before: false, count: 2).edit)
		#expect(worksheet.itemNames(worksheet.rowCategory) == ["Item A1", "Item A2", "Item A3"])
		#expect(worksheet.rowCategory.nextNumber == 4)
	}

	@Test func givenFirstNameStartsTheSeries() throws {
		var worksheet = Model.makeNew().worksheets[0]
		let row = worksheet.rowCategory
		worksheet.apply(try worksheet.addItems(in: row.id, next: row.items[0].id, before: false, count: 3, firstName: " 1993 ").edit)
		#expect(worksheet.itemNames(worksheet.rowCategory) == ["Item A1", "1993", "1994", "1995"])
	}

	@Test func givenFirstNameBeforeSelectionKeepsForwardOrder() throws {
		var worksheet = Model.makeNew().worksheets[0]
		let row = worksheet.rowCategory
		worksheet.apply(try worksheet.addItems(in: row.id, next: row.items[0].id, before: true, count: 2, firstName: "Mon").edit)
		#expect(worksheet.itemNames(worksheet.rowCategory) == ["Mon", "Tue", "Item A1"])
	}

	@Test func takenFirstNameIsRefused() {
		let worksheet = Model.makeNew().worksheets[0]
		let row = worksheet.rowCategory
		#expect(throws: NameError.inUse("Item B1")) {
			try worksheet.addItems(in: row.id, next: row.items[0].id, before: false, count: 1, firstName: "Item B1")
		}
	}

	@Test func addingSeveralItemsIsOneUndoStep() throws {
		var worksheet = try worksheetWithRow(named: "Jan")
		let original = worksheet
		let row = worksheet.rowCategory
		let undo = worksheet.apply(try worksheet.addItems(in: row.id, next: row.items[0].id, before: false, count: 2).edit)
		worksheet.apply(undo)
		#expect(worksheet == original)
	}
}
