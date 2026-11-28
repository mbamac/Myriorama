// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation

/// The categories functions are shown under in `Functions…` and the
/// Functions Reference.
public enum FunctionCategory: String, CaseIterable, Sendable {
	case calendar
	case financial
	case group
	case logical
	case mathematical
	case select
	case special
	case statistical
	case string
}

/// One argument of a function's signature.
public struct FunctionParameter: Equatable, Sendable {
	public enum Kind: Equatable, Sendable {
		/// One value; a reference stands for the one cell paired with the
		/// computed cell.
		case value
		/// Values, references standing for all their cells.
		case list
		/// One reference to a group or range, standing for all its cells.
		case range
	}

	/// The placeholder shown in the signature and inserted into a formula.
	public var name: String
	public var kind: Kind
	/// Can be left out, from the end only.
	public var isOptional: Bool
	/// Repeats any number of times; only the last parameter.
	public var repeats: Bool

	/// The placeholder of any number of values.
	static let listPlaceholder = "list"

	init(_ name: String, _ kind: Kind = .value, optional: Bool = false, repeats: Bool = false) {
		self.name = name
		self.kind = kind
		isOptional = optional
		self.repeats = repeats
	}
}

/// A function of the formula language as the program describes it: names
/// and placeholders belong to the language and are not translated.
public struct FunctionInfo: Equatable, Sendable, Identifiable {
	public let name: String
	public let category: FunctionCategory
	/// `nil` for a value written without parentheses.
	public let parameters: [FunctionParameter]?

	public var id: String {
		name
	}

	/// Allowed argument counts; `nil` upper bound when the last repeats.
	public var arity: (minimum: Int, maximum: Int?) {
		guard let parameters else {
			return (0, 0)
		}
		let minimum = parameters.filter { !$0.isOptional }.count
		return (minimum, parameters.last?.repeats == true ? nil : parameters.count)
	}

	/// `ROUNDUP(x, n, [type])`, `CELLNAME(category, …)`; the name alone for
	/// a value. A repeating argument is followed by `…`, except `list`, which
	/// stands for any number of values by itself.
	public var signature: String {
		guard let parameters else {
			return name
		}
		let names = parameters.map { parameter in
			var text = parameter.isOptional ? "[" + parameter.name + "]" : parameter.name
			if parameter.repeats, parameter.name != FunctionParameter.listPlaceholder {
				text += ", …"
			}
			return text
		}
		return name + "(" + names.joined(separator: ", ") + ")"
	}

	/// Placeholders of the arguments that cannot be left out, as a formula
	/// gets them when the function is inserted.
	public var requiredArguments: [String]? {
		parameters.map { $0.filter { !$0.isOptional }.map(\.name) }
	}

	/// The kind of the argument at `index`; the last parameter repeats.
	func kind(at index: Int) -> FunctionParameter.Kind {
		guard let parameters, !parameters.isEmpty else {
			return .value
		}
		return parameters[min(index, parameters.count - 1)].kind
	}

	/// Every function, alphabetically.
	public static let all: [FunctionInfo] = BuiltinFunction.allCases.map(\.info).sorted { $0.name < $1.name }

	public static func named(_ name: String) -> FunctionInfo? {
		BuiltinFunction(rawValue: name.uppercased())?.info
	}
}

private func argument(_ name: String) -> FunctionParameter {
	FunctionParameter(name)
}

private func optional(_ name: String) -> FunctionParameter {
	FunctionParameter(name, optional: true)
}

private func list(_ name: String = FunctionParameter.listPlaceholder) -> FunctionParameter {
	FunctionParameter(name, .list, repeats: true)
}

private func range(_ name: String = "range") -> FunctionParameter {
	FunctionParameter(name, .range)
}

private func plain(_ names: String...) -> [FunctionParameter] {
	names.map(argument)
}

extension BuiltinFunction {
	var info: FunctionInfo {
		FunctionInfo(name: rawValue, category: category, parameters: parameters)
	}

	var category: FunctionCategory {
		switch self {
		case .abs, .acos, .acosh, .acoth, .acsch, .asech, .asin, .asinh, .atan, .atan2, .atanh, .beta, .cos, .cosh, .coth, .csch,
			.decimal, .erf, .exp, .fact, .gamma, .hex, .int, .ln, .log, .mod, .pi, .rand, .round, .rounddown, .roundup, .sech,
			.sin, .sinh, .sqrt, .tan, .tanh:
			.mathematical
		case .avg, .binomial, .chidist, .combin, .count, .fdist, .max, .median, .min, .normal, .permut, .pureavg, .purecount,
			.puremax, .puremin, .purestd, .purestds, .purevar, .purevars, .rank, .skewness, .std, .stds, .sum, .sumproduct,
			.sumsq, .tdist, .var, .vars:
			.statistical
		case .groupsum, .groupavg, .groupcount, .groupmax, .groupmin, .groupstd, .groupstds, .groupvar, .groupvars:
			.group
		case .select, .selectavg, .selectcount, .selectmax, .selectmin, .selectsum, .selectstd, .selectstds, .selectvar, .selectvars:
			.select
		case .if, .true, .false, .isempty, .iserr, .isna, .isnumber, .isstring:
			.logical
		case .char, .code, .exact, .find, .left, .length, .lower, .mid, .n, .proper, .repeat, .replace, .right, .s, .string,
			.trim, .upper, .value:
			.string
		case .date, .datevalue, .day, .d360, .datedif, .dateinfo, .hour, .minute, .month, .now, .second, .time, .timevalue,
			.today, .weekday, .workday, .year:
			.calendar
		case .accrued, .cterm, .db, .ddb, .fv, .fval, .ipaymt, .irate, .irr, .mirr, .nper, .npv, .paymt, .pmt, .ppaymt, .price,
			.pv, .pval, .rate, .sln, .syd, .term, .vdb, .yield:
			.financial
		case .cellname, .choose, .err, .getcell, .info, .itemcount, .itemname, .lookup, .na:
			.special
		}
	}

	var parameters: [FunctionParameter]? {
		switch self {
		case .pi, .rand, .true, .false, .err, .na, .now, .today:
			nil
		case .abs, .acos, .acosh, .acoth, .acsch, .asech, .asin, .asinh, .atan, .atanh, .cos, .cosh, .coth, .csch, .exp, .gamma,
			.hex, .int, .ln, .log, .sech, .sin, .sinh, .sqrt, .tan, .tanh, .iserr, .isna, .isnumber, .isstring, .char:
			plain("x")
		case .atan2:
			plain("x", "y")
		case .beta:
			plain("z", "w")
		case .decimal:
			plain("hex")
		case .erf:
			[argument("lower"), optional("upper")]
		case .fact:
			plain("n")
		case .mod:
			plain("x", "y")
		case .round:
			plain("x", "n")
		case .rounddown, .roundup:
			[argument("x"), argument("n"), optional("type")]
		case .avg, .count, .max, .median, .min, .pureavg, .purecount, .puremax, .puremin, .purestd, .purestds, .purevar,
			.purevars, .std, .stds, .sum, .sumproduct, .sumsq, .var, .vars:
			[list()]
		case .binomial:
			[argument("trials"), argument("successes"), argument("p"), optional("type")]
		case .chidist:
			[argument("x"), argument("df"), optional("type")]
		case .combin, .permut:
			plain("n", "r")
		case .fdist:
			[argument("x"), argument("df1"), argument("df2"), optional("type")]
		case .normal:
			[argument("x"), optional("mean"), optional("std"), optional("type")]
		case .rank:
			[argument("x"), range(), optional("order")]
		case .skewness:
			[range(), optional("type")]
		case .tdist:
			[argument("x"), argument("df"), optional("type"), optional("tails")]
		case .groupsum, .groupavg, .groupcount, .groupmax, .groupmin, .groupstd, .groupstds, .groupvar, .groupvars:
			[range("group")]
		case .select, .selectavg, .selectcount, .selectmax, .selectmin, .selectsum, .selectstd, .selectstds, .selectvar, .selectvars:
			// Placeholders without hyphens, so a double-click selects one whole.
			[range("values"), range("search"), FunctionParameter("key", repeats: true)]
		case .if:
			plain("condition", "x", "y")
		case .isempty:
			plain("cell")
		case .code, .length, .lower, .proper, .trim, .upper, .value, .datevalue, .timevalue:
			plain("string")
		case .exact:
			plain("string1", "string2")
		case .find:
			plain("search", "lookup", "start")
		case .left, .right:
			plain("string", "n")
		case .mid:
			plain("string", "start", "n")
		case .n, .s:
			[range()]
		case .repeat:
			plain("string", "n")
		case .replace:
			plain("original", "start", "n", "new")
		case .string:
			plain("x", "n")
		case .date:
			plain("year", "month", "day")
		case .day, .month, .year, .weekday:
			plain("date")
		case .d360:
			plain("start", "end")
		case .datedif:
			plain("start", "end", "format")
		case .dateinfo:
			plain("date", "attribute")
		case .hour, .minute, .second:
			plain("time")
		case .time:
			plain("hour", "minute", "second")
		case .workday:
			[argument("start"), argument("days"), FunctionParameter("holidays", .list, optional: true), optional("weekends")]
		case .accrued:
			[argument("settlement"), argument("maturity"), argument("coupon"), optional("par"), optional("frequency"), optional("basis")]
		case .cterm:
			plain("int", "fv", "pv")
		case .db, .ddb, .syd:
			plain("cost", "salvage", "life", "period")
		case .fv, .pv:
			plain("pmt", "int", "n")
		case .fval:
			[argument("pmt"), argument("int"), argument("n"), optional("type"), optional("pv")]
		case .pval:
			[argument("pmt"), argument("int"), argument("n"), optional("type"), optional("fv")]
		case .ipaymt, .ppaymt:
			[argument("prin"), argument("int"), argument("n"), argument("start"), optional("end"), optional("type"), optional("fv")]
		case .irate:
			[argument("n"), argument("pmt"), argument("pv"), optional("type"), optional("fv"), optional("guess")]
		case .irr:
			[argument("guess"), range()]
		case .mirr:
			[range(), argument("finance"), argument("reinvest")]
		case .nper:
			[argument("pmt"), argument("int"), argument("fv"), optional("type"), optional("pv")]
		case .npv:
			[argument("int"), range()]
		case .paymt:
			[argument("prin"), argument("int"), argument("n"), optional("type"), optional("fv")]
		case .pmt:
			plain("prin", "int", "n")
		case .price:
			[argument("settlement"), argument("maturity"), argument("coupon"), argument("yield"), optional("redemption"), optional("frequency"), optional("basis")]
		case .yield:
			[argument("settlement"), argument("maturity"), argument("coupon"), argument("price"), optional("redemption"), optional("frequency"), optional("basis")]
		case .rate:
			plain("fv", "pv", "n")
		case .sln:
			plain("cost", "salvage", "life")
		case .term:
			plain("pmt", "int", "fv")
		case .vdb:
			[argument("cost"), argument("salvage"), argument("life"), argument("start"), argument("end"), optional("factor"), optional("switch")]
		case .cellname:
			[FunctionParameter("category", repeats: true)]
		case .choose:
			[argument("x"), FunctionParameter(FunctionParameter.listPlaceholder, repeats: true)]
		case .getcell:
			plain("worksheet", "cellname")
		case .info:
			plain("attribute")
		case .itemcount:
			plain("name")
		case .itemname:
			plain("name", "position")
		case .lookup:
			[argument("key"), range("search"), range("values")]
		}
	}
}
