// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation
import Testing
@testable import MyrioramaCore

struct MathematicalFunctionTests {
	@Test("ABS") func ABS() {
		expectNumber("ABS(-6.2)", "6.2")
		expectNumber("ABS(3)", "3")
	}

	@Test("ACOS") func ACOS() {
		expectNumber("ACOS(.5)*180/@PI", "60.000000")
		expectNumber("ACOS(SQRT(3)/2)", "0.523598")
		expectValue("ACOS(2)", .error)
	}

	@Test("ACOSH") func ACOSH() {
		expectNumber("ACOSH(2)", "1.316958")
		expectValue("ACOSH(0.5)", .error)
	}

	@Test("ACOTH") func ACOTH() {
		expectNumber("ACOTH(2)", "0.549306")
		expectValue("ACOTH(1)", .error)
	}

	@Test("ACSCH") func ACSCH() {
		expectNumber("ACSCH(1.54)", "0.61068")
		expectValue("ACSCH(0)", .error)
	}

	@Test("ASECH") func ASECH() {
		expectNumber("ASECH(0.5)", "1.316958")
		expectValue("ASECH(1.5)", .error)
	}

	@Test("ASIN") func ASIN() {
		expectNumber("ASIN(SQRT(2)/2)", "0.785398")
		expectNumber("ASIN(1)*180/@PI", "90.000000")
		expectValue("ASIN(-1.1)", .error)
	}

	@Test("ASINH") func ASINH() {
		expectNumber("ASINH(2)", "1.443635")
	}

	@Test("ATAN") func ATAN() {
		expectNumber("ATAN(1)", "0.785398")
		expectNumber("ATAN(SQRT(3))*180/@PI", "60.000000")
	}

	@Test("ATAN2") func ATAN2() {
		expectNumber("ATAN2(SQRT(2)/2,SQRT(2)/2)", "0.785398")
		expectNumber("ATAN2(SQRT(3)/2,1/2)*180/@PI", "30.000000")
		expectNumber("ATAN2(-1,0)", "3.141593")
		expectValue("ATAN2(0,0)", .error)
	}

	@Test("ATANH") func ATANH() {
		expectNumber("ATANH(0.544736)", "0.610865")
		expectValue("ATANH(1)", .error)
	}

	@Test("BETA") func BETA() {
		expectNumber("BETA(0.5,0.5)", "3.141593")
		expectNumber("BETA(2,3)", "0.083333")
		expectValue("BETA(-1,2)", .error)
	}

	@Test("COS") func COS() {
		expectNumber("COS(45*@PI/180)", "0.707107")
		expectNumber("COS(.523598)", "0.866026")
		expectValue("COS(2E10)", .error)
	}

	@Test("COSH") func COSH() {
		expectNumber("COSH(.523599)", "1.140238")
		expectValue("COSH(1000)", .error)
	}

	@Test("COTH") func COTH() {
		expectNumber("COTH(.523599)", "2.081283")
		expectValue("COTH(0)", .error)
	}

	@Test("CSCH") func CSCH() {
		expectNumber("CSCH(.523599)", "1.825304")
		expectValue("CSCH(0)", .error)
	}

	@Test("DECIMAL") func DECIMAL() {
		expectNumber("DECIMAL(\"1A\")", "26")
		expectNumber("DECIMAL(\"FFFFFFFE\")", "-2")
		expectValue("DECIMAL(\"123456789\")", .error)
		expectValue("DECIMAL(\"G\")", .error)
		expectValue("DECIMAL(26)", .error)
	}

	@Test("ERF") func ERF() {
		expectNumber("ERF(0.7)", "0.677801")
		expectNumber("ERF(0.8)", "0.742101")
		expectNumber("ERF(0.7,0.8)", "0.0643")
	}

	@Test("EXP") func EXP() {
		expectNumber("EXP(-1.25)", "0.286505")
		expectNumber("EXP(1.25)", "3.490342")
		expectValue("EXP(710)", .error)
	}

	@Test("FACT") func FACT() {
		expectNumber("FACT(0)", "1")
		expectNumber("FACT(5)", "120")
		expectNumber("FACT(5.9)", "120")
		expectValue("FACT(171)", .error)
		expectValue("FACT(-1)", .error)
	}

	@Test("GAMMA") func GAMMA() {
		expectNumber("GAMMA(0.5)", "1.772454")
		expectNumber("GAMMA(5)", "24.000000")
		expectValue("GAMMA(0)", .error)
		expectValue("GAMMA(-2)", .error)
	}

	@Test("HEX") func HEX() {
		expectText("HEX(162)", "A2")
		expectText("HEX(162.9)", "A2")
		expectText("HEX(-1)", "FFFFFFFF")
		expectValue("HEX(2147483648)", .error)
	}

	@Test("INT") func INT() {
		expectNumber("INT(35.67)", "35")
		expectNumber("INT(-3.7)", "-3")
	}

	@Test("LN") func LN() {
		expectNumber("LN(2)", "0.693147")
		expectValue("LN(0)", .error)
	}

	@Test("LOG") func LOG() {
		expectNumber("LOG(27)", "1.4313638")
		expectNumber("10^(LOG(8)/3)", "2.000000")
		expectValue("LOG(-1)", .error)
	}

	@Test("MOD") func MOD() {
		expectNumber("MOD(4,3)", "1")
		expectNumber("MOD(-14,3)", "-2")
		expectValue("MOD(4,0)", .error)
	}

	@Test("PI") func PI() {
		expectNumber("@PI", "3.1415926536")
		expectNumber("@PI*4^2", "50.26548")
		expectNumber("PI()", "3.1415926536")
	}

	@Test("RAND") func RAND() {
		let a = number(value(of: "INT(@RAND*50)+1"))!
		#expect((1...50).contains(a) && a == a.rounded())
		// One cell per worksheet: cells are computed in no set order, so
		// with two the numbers could go to them either way.
		let sheet = makeSheet([("Line", ["B"]), ("Column", ["Value"])], formulas: ["B = @RAND"])
		let b = number(calculated(sheet).value(at: sheet.cell("B", "Value"), in: sheet))!
		#expect(b >= 0 && b < 1)
		// The seeded generator repeats its numbers.
		let again = calculated(sheet)
		#expect(number(again.value(at: sheet.cell("B", "Value"), in: sheet)) == b)
	}

	@Test("ROUND") func ROUND() {
		expectNumber("ROUND(134.578,2)", "134.58")
		expectNumber("ROUND(134.578,0)", "135")
		expectNumber("ROUND(134.578,-2)", "100")
		#expect(number(value(of: "ROUND(-2.5,0)")) == -3)
		#expect(number(value(of: "ROUND(2.675,2)")) == 2.68)
		expectValue("ROUND(1,101)", .error)
	}

	@Test("ROUNDDOWN") func ROUNDDOWN() {
		#expect(number(value(of: "ROUNDDOWN(134.578,2)")) == 134.57)
		#expect(number(value(of: "ROUNDDOWN(134.578,0)")) == 134)
		#expect(number(value(of: "ROUNDDOWN(134.578,-2)")) == 100)
		#expect(number(value(of: "ROUNDDOWN(-134.578,2)")) == -134.58)
		#expect(number(value(of: "ROUNDDOWN(-134.578,2,1)")) == -134.57)
	}

	@Test("ROUNDUP") func ROUNDUP() {
		#expect(number(value(of: "ROUNDUP(134.578,2)")) == 134.58)
		#expect(number(value(of: "ROUNDUP(134.578,0)")) == 135)
		#expect(number(value(of: "ROUNDUP(134.578,-2)")) == 200)
		#expect(number(value(of: "ROUNDUP(-134.578,2)")) == -134.57)
		#expect(number(value(of: "ROUNDUP(-134.578,2,1)")) == -134.58)
	}

	@Test("SECH") func SECH() {
		expectNumber("SECH(.523599)", "0.87701")
	}

	@Test("SIN") func SIN() {
		expectNumber("SIN(.883)", "0.772647")
		expectNumber("SIN(35*@PI/180)", "0.573576")
	}

	@Test("SINH") func SINH() {
		expectNumber("SINH(.523599)", "0.547854")
		expectValue("SINH(1000)", .error)
	}

	@Test("SQRT") func SQRT() {
		expectNumber("SQRT(16)", "4")
		expectNumber("SQRT(ABS(-2))", "1.414214")
		expectValue("SQRT(-1)", .error)
	}

	@Test("TAN") func TAN() {
		expectNumber("TAN(.52)", "0.572562")
		expectNumber("TAN(35*@PI/180)", "0.700208")
	}

	@Test("TANH") func TANH() {
		expectNumber("TANH(.523599)", "0.480473")
	}
}
