// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation
import Testing
@testable import MyrioramaCore

struct CalendarFunctionTests {
	@Test("D360") func D360() {
		expectNumber("D360(DATE(89,4,16),DATE(89,9,25))", "159")
		expectNumber("D360(DATE(89,1,31),DATE(89,3,31))", "60")
		expectNumber("D360(DATE(89,1,30),DATE(89,3,31))", "60")
		expectNumber("D360(DATE(89,1,15),DATE(89,3,31))", "76")
		expectNumber("D360(DATE(89,2,28),DATE(89,3,31))", "30")
	}

	@Test("DATE") func DATE() {
		expectNumber("DATE(91,6,3)", "33392")
		expectNumber("DATE(1991,6,3)", "33392")
		expectNumber("DATE(30,1,1)", "10959")
		expectNumber("DATE(0,2,29)", "60")
		expectValue("DATE(91,2,30)", .error)
		expectValue("DATE(2100,1,1)", .error)
	}

	@Test("DATEDIF") func DATEDIF() {
		let span = "DATE(90,2,15),DATE(93,9,15)"
		expectNumber("DATEDIF(\(span),\"m\")", "43")
		expectNumber("DATEDIF(\(span),\"md\")", "0")
		expectNumber("DATEDIF(\(span),\"ym\")", "7")
		expectNumber("DATEDIF(\(span),\"y\")", "3")
		expectNumber("DATEDIF(\(span),\"d\")", "1308")
		expectNumber("DATEDIF(\(span),\"yd\")", "212")
		expectValue("DATEDIF(DATE(93,1,1),DATE(92,1,1),\"d\")", .error)
		expectValue("DATEDIF(\(span),\"w\")", .error)
	}

	@Test("DATEINFO") func DATEINFO() {
		expectNumber("DATEINFO(23063,7)", "28")
		expectNumber("DATEINFO(DATE(92,10,5),10)", "4")
		let day = "DATE(126,6,15)"
		expectText("DATEINFO(\(day),1)", "Mon")
		expectText("DATEINFO(\(day),2)", "Monday")
		expectNumber("DATEINFO(\(day),3)", "0")
		// January 1, 2026 is a Thursday: week 1 is December 29 to January 4.
		expectNumber("DATEINFO(\(day),4)", "25")
		expectNumber("DATEINFO(DATE(126,1,4),4)", "1")
		expectNumber("DATEINFO(DATE(126,1,5),4)", "2")
		expectText("DATEINFO(\(day),5)", "Jun")
		expectText("DATEINFO(\(day),6)", "June")
		expectNumber("DATEINFO(\(day),7)", "30")
		expectNumber("DATEINFO(\(day),8)", "15")
		expectNumber("DATEINFO(\(day),9)", "46203")
		expectNumber("DATEINFO(\(day),11)", "0")
		expectNumber("DATEINFO(DATE(124,3,1),11)", "1")
		expectNumber("DATEINFO(\(day),12)", "166")
		expectNumber("DATEINFO(\(day),13)", "199")
		expectValue("DATEINFO(\(day),14)", .error)
	}

	@Test("DATEVALUE") func DATEVALUE() {
		expectNumber("DATEVALUE(\"23-May-87\")", "31920")
		expectNumber("DATEVALUE(\"25-Sep-56\")", "20723")
		expectValue("DATEVALUE(\"someday\")", .error)
	}

	@Test("DAY") func DAY() {
		expectNumber("DAY(DATE(85,3,27))", "27")
		expectValue("DAY(0)", .error)
	}

	@Test("HOUR") func HOUR() {
		expectNumber("HOUR(TIME(13,45,18))", "13")
		expectNumber("HOUR(33392.75)", "18")
	}

	@Test("MINUTE") func MINUTE() {
		expectNumber("MINUTE(TIME(11,15,45))", "15")
	}

	@Test("MONTH") func MONTH() {
		expectNumber("MONTH(20181)", "4")
	}

	@Test("NOW") func NOW() {
		expectNumber("NOW", "46188.500000")
		expectNumber("NOW - DATE(126,6,15)", "0.500000")
	}

	@Test("SECOND") func SECOND() {
		expectNumber("SECOND(TIME(11,15,45))", "45")
	}

	@Test("TIME") func TIME() {
		expectNumber("(TIME(13,0,0)-TIME(9,15,0))*95*24", "356.25")
		expectNumber("TIME(22,30,0)", "0.9375")
		expectValue("TIME(24,0,0)", .error)
	}

	@Test("TIMEVALUE") func TIMEVALUE() {
		expectNumber("TIMEVALUE(\"08:19:27 AM\")", "0.34684")
		expectNumber("TIMEVALUE(\"16:15:37\")", "0.677512")
		expectNumber("TIMEVALUE(\"12:00 AM\")", "0")
		expectNumber("TIMEVALUE(\"4:15 PM\")", "0.677083")
		expectValue("TIMEVALUE(\"25:00\")", .error)
	}

	@Test("TODAY") func TODAY() {
		expectNumber("TODAY", "46188")
		expectNumber("TODAY - DATE(126,6,15)", "0")
	}

	@Test("WEEKDAY") func WEEKDAY() {
		expectNumber("WEEKDAY(DATE(91,7,3))", "2")
		expectNumber("WEEKDAY(DATE(126,6,14))", "6")
	}

	@Test("WORKDAY") func WORKDAY() {
		expectNumber("WORKDAY(DATE(92,1,22),4)", "33631")
		expectNumber("WORKDAY(DATE(92,1,22),-3)", "33620")
		expectNumber("WORKDAY(DATE(92,1,22),4,DATE(92,1,27))", "33632")
		expectNumber("WORKDAY(DATE(92,1,22),4,0,\"7\")", "33629")
		let dates = columnResult([.number(33630), .number(33631)], "WORKDAY(DATE(92,1,22),4,a1 .. a2)")
		expectNumber(dates, "33633", "WORKDAY with holidays")
		expectValue("WORKDAY(DATE(92,1,22),4,0,\"8\")", .error)
	}

	@Test("YEAR") func YEAR() {
		expectNumber("YEAR(20181)+1900", "1955")
	}
}

struct FinancialFunctionTests {
	@Test("ACCRUED") func ACCRUED() {
		expectNumber("ACCRUED(DATE(93,7,1),DATE(98,12,1),0.055,100,2,0)", "0.458333")
		expectNumber("ACCRUED(DATE(93,7,1),DATE(98,12,1),0.055)", "0.458333")
		expectValue("ACCRUED(DATE(98,12,1),DATE(93,7,1),0.055)", .error)
		expectValue("ACCRUED(DATE(93,7,1),DATE(98,12,1),0.055,100,3)", .error)
	}

	@Test("CTERM") func CTERM() {
		expectNumber("CTERM(.10/12,20000,10000)/12", "6.96")
	}

	@Test("DB") func DB() {
		expectNumber("DB(10000,1200,8,5)", "806.51")
	}

	@Test("DDB") func DDB() {
		expectNumber("DDB(10000,1200,8,5)", "791.02")
		expectNumber("DDB(10000,1200,8,1)", "2500")
	}

	@Test("FV") func FV() {
		expectNumber("FV(2000,8%,20)", "91523.93")
	}

	@Test("FVAL") func FVAL() {
		expectNumber("FVAL(2000,0.075,20,1)", "93105.06")
		expectNumber("FVAL(2000,0.075,20)", "86609.36")
	}

	@Test("IPAYMT") func IPAYMT() {
		expectNumber("IPAYMT(8000,0.105/12,36,25,36)", "170.45")
		expectNumber("IPAYMT(8000,0.105/12,36,1)", "70.00")
		expectNumber("IPAYMT(8000,0.105/12,36,1,1,1)", "0")
	}

	@Test("IRATE") func IRATE() {
		expectNumber("IRATE(96,100,6000,0,0,0.1)", "0.010623")
		expectNumber("IRATE(96,100,6000)", "0.010623")
	}

	@Test("IRR") func IRR() {
		let plan1 = [CellValue.number(-1000)] + Array(repeating: CellValue.number(120), count: 12)
		expectNumber(columnResult(plan1, "IRR(0.1, a1 .. a13)"), "0.0611", "IRR plan 1")
		let plan2 = numbers(-1000, 120, 124, 128, 132, 136, 130, 120, 124, 128, 132, 120, 124)
		expectNumber(columnResult(plan2, "IRR(0.1, a1 .. a13)"), "0.0709", "IRR plan 2")
		// Flows that never change sign have no rate.
		expectValue(columnResult(numbers(100, 120), "IRR(0.1, a1 .. a2)"), .error)
	}

	@Test("MIRR") func MIRR() {
		let flows = numbers(-100000, -100000, 45500, 47000, 48500, 50000, 50000)
		expectNumber(columnResult(flows, "MIRR(a1 .. a7, 9.5%, 11%)"), "0.07957", "MIRR")
		expectValue(columnResult(numbers(1, 2), "MIRR(a1 .. a2, 9.5%, 11%)"), .error)
	}

	@Test("NPER") func NPER() {
		expectNumber("NPER(2000,0.075,100000,1)", "20.76")
		expectNumber("NPER(2000,0.075,100000)", "21.54")
	}

	@Test("NPV") func NPV() {
		expectNumber(columnResult(numbers(1200, 1200, 1200, 1300, 1300), "NPV(7%, a1 .. a5)"), "5067.83", "NPV 7%")
		expectNumber(columnResult(numbers(1200, 1300, 1400, 1500, 1600), "NPV(8%, a1 .. a5)"), "5528.49", "NPV 8%")
	}

	@Test("PAYMT") func PAYMT() {
		expectNumber("PAYMT(8000,0.105/12,36,1,0)", "257.76")
		expectNumber("PAYMT(8000,0.105/12,36)", "260.02")
	}

	@Test("PMT") func PMT() {
		expectNumber("PMT(8000,.14/12,36)", "273.42")
		expectValue("PMT(1000,0,12)", .error)
	}

	@Test("PPAYMT") func PPAYMT() {
		expectNumber("PPAYMT(8000,0.105/12,36,25,36)", "2949.79")
		// Interest and principal add up to the payments.
		expectNumber("PPAYMT(8000,0.105/12,36,1,36)", "8000.00")
	}

	@Test("PRICE") func PRICE() {
		expectNumber("PRICE(DATE(93,7,1),DATE(98,12,1),0.055,0.0561,100,2,0)", "99.49")
	}

	@Test("PV") func PV() {
		expectNumber("PV(50000,.08,20)", "490907")
	}

	@Test("PVAL") func PVAL() {
		expectNumber("PVAL(50000,.08,20,1)", "530180")
		expectNumber("PVAL(50000,.08,20)", "490907")
	}

	@Test("RATE") func RATE() {
		expectNumber("RATE(18000,10000,60)", "0.0098")
	}

	@Test("SLN") func SLN() {
		expectNumber("SLN(10000,1200,10)", "880")
	}

	@Test("SYD") func SYD() {
		expectNumber("SYD(5000,500,4,3)", "900")
	}

	@Test("TERM") func TERM() {
		expectNumber("TERM(2000,7.5%,100000)", "21.54")
	}

	@Test("VDB") func VDB() {
		expectNumber("VDB(5000,500,4,0,1,1.5)", "1875.00")
		expectNumber("VDB(5000,500,4,1,2,1.5)", "1171.88")
		expectNumber("VDB(5000,500,4,2,3,1.5)", "732.42")
		expectNumber("VDB(5000,500,4,3,4,1.5)", "720.70")
		expectNumber("VDB(5000,500,4,0,4,1.5)", "4500.00")
		expectNumber("VDB(5000,500,4,3,4,1.5,1)", "457.76")
	}

	@Test("YIELD") func YIELD() {
		expectNumber("YIELD(DATE(93,7,1),DATE(98,12,1),0.055,99.5,100,2,0)", "0.056072")
	}
}

struct SpecialFunctionTests {
	@Test("CELLNAME") func CELLNAME() {
		let (sheet, calculation) = calculatedSheet([("Payment", ["Payment1", "Payment2"]), ("Quarters", ["Quarterly", "Monthly"])], entries: [:], formulas: ["Quarterly = CELLNAME(\"Payment\",\"Quarters\")"])
		#expect(calculation.value(at: sheet.cell("Quarterly", "Payment1"), in: sheet) == .text("Quarterly:Payment1"))
		#expect(calculation.value(at: sheet.cell("Quarterly", "Payment2"), in: sheet) == .text("Quarterly:Payment2"))
		let (other, failed) = calculatedSheet([("Quarters", ["Quarterly"]), ("Payment", ["Payment1"])], entries: [:], formulas: ["Quarterly = CELLNAME(\"Months\")"])
		#expect(failed.value(at: other.cell("Quarterly", "Payment1"), in: other) == .error)
	}

	@Test("CHOOSE") func CHOOSE() {
		expectText("CHOOSE(2,\"Old\",\"New\",\"Borrowed\",\"Blue\")", "Borrowed")
		expectText("CHOOSE(0,\"Old\",\"New\")", "Old")
		expectValue("CHOOSE(4,\"Old\",\"New\")", .error)
		expectNumber("CHOOSE(0,1,1/0)", "1")
	}

	@Test("ERR") func ERR() {
		expectValue("@ERR + 1", .error)
		expectValue("ERR", .error)
	}

	@Test("GETCELL") func GETCELL() {
		let (sheet, calculation) = calculatedSheet([("Line", ["Sales", "Month", "Result", "Missing"]), ("Period", ["June", "July"])], entries: [
			["Sales", "June"]: .number(3000),
			["Month", "July"]: .text("Sales:June"),
			["Month", "June"]: .text("Sales"),
		], formulas: ["Result = GETCELL(\"\",Month)", "Missing = GETCELL(\"\",\"Nothing:June\")"])
		#expect(number(calculation.value(at: sheet.cell("Result", "July"), in: sheet)) == 3000)
		// A name without the period follows the computed cell.
		#expect(number(calculation.value(at: sheet.cell("Result", "June"), in: sheet)) == 3000)
		#expect(calculation.value(at: sheet.cell("Missing", "June"), in: sheet) == .error)
	}

	@Test("INFO") func INFO() {
		expectText("INFO(\"recalc\")", "Automatic")
		expectText("INFO(\"release\")", "1.0")
		expectText("INFO(\"osversion\")", "27.2.0")
		expectText("INFO(\"directory\")", "")
		expectNumber("INFO(\"numfile\")", "1")
		expectValue("INFO(\"system\")", .na)
		expectValue("INFO(\"totmem\")", .na)
		expectValue("INFO(\"colors\")", .error)
	}

	@Test("ITEMCOUNT") func ITEMCOUNT() throws {
		var sheet = makeSheet([("Locations", ["Boston", "Chicago", "Denver", "Erie", "Count", "Group Count", "Item Count"]), ("Value", ["V"])], formulas: [
			"Count = ITEMCOUNT(\"Locations\")",
			"Group Count = ITEMCOUNT(\"East\")",
			"Item Count = ITEMCOUNT(\"Boston\")",
		])
		_ = try sheet.group(["Boston", "Chicago"], in: "Locations", as: "East")
		let calculation = calculated(sheet)
		// Top-level members: the group East, Denver, Erie and the three results.
		#expect(number(calculation.value(at: sheet.cell("Count", "V"), in: sheet)) == 6)
		#expect(number(calculation.value(at: sheet.cell("Group Count", "V"), in: sheet)) == 2)
		#expect(number(calculation.value(at: sheet.cell("Item Count", "V"), in: sheet)) == 1)
		let (plain, counted) = calculatedSheet([("Locations", ["L1", "L2", "L3", "L4"]), ("Field", ["Count"])], entries: [:], formulas: ["Count = ITEMCOUNT(\"Locations\")"])
		#expect(number(counted.value(at: plain.cell("L1", "Count"), in: plain)) == 4)
	}

	@Test("ITEMNAME") func ITEMNAME() {
		let (sheet, calculation) = calculatedSheet([("Staff", ["Ann", "Bob"]), ("Field", ["Second", "Third"])], entries: [:], formulas: [
			"Second = ITEMNAME(\"Staff\",2)",
			"Third = ITEMNAME(\"Staff\",3)",
		])
		#expect(calculation.value(at: sheet.cell("Ann", "Second"), in: sheet) == .text("Bob"))
		#expect(calculation.value(at: sheet.cell("Ann", "Third"), in: sheet) == .error)
	}

	@Test("LOOKUP") func LOOKUP() {
		func discount(_ key: Double) -> CellValue? {
			let (sheet, calculation) = calculatedSheet([("Field", ["Threshold", "Discount", "Result"]), ("Row", ["r1", "r2", "r3", "Out"])], entries: [
				["Threshold", "r1"]: .number(0), ["Threshold", "r2"]: .number(100), ["Threshold", "r3"]: .number(500),
				["Discount", "r1"]: .number(0), ["Discount", "r2"]: .number(0.05), ["Discount", "r3"]: .number(0.1),
			], formulas: ["Result:Out = LOOKUP(\(key), Threshold:r1 .. Threshold:r3, Discount:r1 .. Discount:r3)"])
			return calculation.value(at: sheet.cell("Result", "Out"), in: sheet)
		}
		#expect(number(discount(250)) == 0.05)
		#expect(number(discount(100)) == 0.05)
		#expect(number(discount(1000)) == 0.1)
		#expect(discount(-1) == .error)
	}

	@Test("NA") func NA() {
		expectValue("NA", .na)
		expectValue("@NA * 2", .na)
	}
}
