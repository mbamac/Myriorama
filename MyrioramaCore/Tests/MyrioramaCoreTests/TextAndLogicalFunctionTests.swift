// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation
import Testing
@testable import MyrioramaCore

/// The value of `ISxxx(a1)` for each kind of cell content.
private func kinds(_ function: String) -> [Double?] {
	let contents: [CellValue?] = [.number(5), .na, .error, nil, .text("x"), .text("  ")]
	return contents.map { number(columnResult([$0], "\(function)(a1)")) }
}

struct LogicalFunctionTests {
	@Test("FALSE") func FALSE() {
		expectNumber("FALSE", "0")
		expectNumber("FALSE()", "0")
	}

	@Test("IF") func IF() {
		func bonus(_ june: Double) -> Double? {
			number(value(of: "IF(\(june)>=10000, \(june)*.15, IF(\(june)>=5000, \(june)*.10, \(june)*.02))"))
		}
		#expect(bonus(1000) == 20)
		#expect(bonus(11500) == 1725)
		#expect(bonus(10000) == 1500)
		#expect(bonus(5000) == 500)
		// Only the chosen argument is computed.
		expectNumber("IF(1, 1, 1/0)", "1")
		expectValue("IF(@NA, 1, 2)", .na)
	}

	@Test("ISEMPTY") func ISEMPTY() {
		#expect(kinds("ISEMPTY") == [0, 0, 0, 1, 0, 0])
		expectNumber(columnResult([.text("")], "ISEMPTY(a1)"), "0", "ISEMPTY(\"\")")
	}

	@Test("ISERR") func ISERR() {
		#expect(kinds("ISERR") == [0, 0, 1, 0, 0, 0])
		expectNumber("ISERR(\"Error\")", "0")
		var sheet = makeSheet([("Line", ["June", "July", "Change", "Bonus"]), ("Person", ["P1", "P2"])], formulas: [
			"Change = (July-June)/June",
			"Bonus = 1000*IF(ISERR(Change),0,1+Change)",
		])
		sheet.enter(["June": 0, "July": 3300], at: "P1")
		sheet.enter(["June": 2400, "July": 3400], at: "P2")
		let calculation = calculated(sheet)
		expectNumber(calculation.value(at: sheet.cell("Bonus", "P1"), in: sheet), "0", "Bonus P1")
		expectNumber(calculation.value(at: sheet.cell("Bonus", "P2"), in: sheet), "1416.67", "Bonus P2")
	}

	@Test("ISNA") func ISNA() {
		#expect(kinds("ISNA") == [0, 1, 0, 0, 0, 0])
	}

	@Test("ISNUMBER") func ISNUMBER() {
		#expect(kinds("ISNUMBER") == [1, 1, 1, 1, 0, 0])
	}

	@Test("ISSTRING") func ISSTRING() {
		#expect(kinds("ISSTRING") == [0, 0, 0, 0, 1, 1])
	}

	@Test("TRUE") func TRUE() {
		expectNumber("TRUE", "1")
		expectNumber("@TRUE", "1")
	}
}

struct StringFunctionTests {
	@Test("CHAR") func CHAR() {
		expectText("CHAR(163)", "£")
		expectText("CHAR(65)", "A")
		expectText("CHAR(65.7)", "A")
		expectValue("CHAR(0)", .error)
		expectValue("CHAR(1114112)", .error)
	}

	@Test("CODE") func CODE() {
		expectNumber("CODE(\"Boston\")", "66")
		expectValue("CODE(\"\")", .error)
	}

	@Test("EXACT") func EXACT() {
		expectNumber("EXACT(\"ATHENS\",\"Athens\")", "0")
		expectNumber("EXACT(\"Athens\",\"Athens\")", "1")
		expectNumber("EXACT(\"Athens \",\"Athens\")", "0")
		expectValue("EXACT(\"400\",400)", .error)
	}

	@Test("FIND") func FIND() {
		expectNumber("FIND(\"P\",\"Accounts Payable\",0)", "9")
		expectNumber("FIND(\"a\",\"Accounts Payable\",0)", "10")
		expectValue("FIND(\"P\",\"Accounts Payable\",10)", .error)
		expectValue("FIND(\"P\",\"Accounts\",20)", .error)
	}

	@Test("LEFT") func LEFT() {
		expectText("LEFT(\"Condominium\",5)", "Condo")
		expectText("LEFT(\"Condominium\",0)", "")
		expectText("LEFT(\"Condo\",50)", "Condo")
	}

	@Test("LENGTH") func LENGTH() {
		expectNumber("LENGTH(\"refrigerator\")", "12")
		expectValue("LENGTH(12)", .error)
	}

	@Test("LOWER") func LOWER() {
		expectText("LOWER(\"Rachel LEE\")", "rachel lee")
	}

	@Test("MID") func MID() {
		expectText("MID(\"Daily Account Balance\",6,7)", "Account")
		expectText("MID(\"Daily\",9,2)", "")
		expectText("MID(\"Daily\",3,20)", "ly")
	}

	@Test("N") func N() {
		expectNumber(columnResult([.number(7), .number(8)], "N(a1 .. a2)"), "7", "N(7, 8)")
		expectNumber(columnResult([.text("x")], "N(a1)"), "0", "N(x)")
		expectNumber(columnResult([nil], "N(a1)"), "0", "N(blank)")
	}

	@Test("PROPER") func PROPER() {
		expectText("PROPER(\"RACHEL LEE\")", "Rachel Lee")
		expectText("PROPER(\"o'neil-smith jr\")", "O'Neil-Smith Jr")
	}

	@Test("REPEAT") func REPEAT() {
		expectText("REPEAT(\"Hello\",3)", "HelloHelloHello")
		expectText("REPEAT(\"Hello\",0)", "")
	}

	@Test("REPLACE") func REPLACE() {
		expectText("REPLACE(\"Jane Smith\",0,4,\"Malcolm\")", "Malcolm Smith")
		expectText("REPLACE(\"Jane Smith\",5,0,\"J. \")", "Jane J. Smith")
		expectText("REPLACE(\"Jane\",10,2,\" Smith\")", "Jane Smith")
	}

	@Test("RIGHT") func RIGHT() {
		expectText("RIGHT(\"Average Daily Balance\",7)", "Balance")
	}

	@Test("S") func S() {
		expectValue(columnResult([.text("North"), .text("South")], "S(a1 .. a2)"), .text("North"))
		expectValue(columnResult([.number(3)], "S(a1)"), .text(""))
	}

	@Test("STRING") func STRING() {
		expectText("STRING(203,3)", "203.000")
		expectText("STRING(20%,1)", "0.2")
		expectValue("STRING(1,16)", .error)
	}

	@Test("TRIM") func TRIM() {
		expectNumber("LENGTH(TRIM(\"  Mr. Jones  \"))", "9")
		expectText("TRIM(\"  Mr.   Jones  \")", "Mr. Jones")
	}

	@Test("UPPER") func UPPER() {
		expectText("UPPER(\"Rachel Lee\")", "RACHEL LEE")
	}

	@Test("VALUE") func VALUE() {
		expectNumber("VALUE(\"22\")+VALUE(\"20\")", "42")
		expectNumber("VALUE(\"456.7\")", "456.7")
		expectNumber("VALUE(\"4.567E2\")", "456.7")
		expectNumber("VALUE(\"45 7/8\")", "45.875")
		expectNumber("VALUE(\"$32.85\")", "32.85")
		expectNumber("VALUE(\"85%\")", "0.85")
		expectNumber("VALUE(\"\")", "0")
		expectValue("VALUE(\"abc\")", .error)
		expectValue("VALUE(\"$ 32.85\")", .error)
	}
}
