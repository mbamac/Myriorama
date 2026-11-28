// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation

/// Settings of a model, shared by all its worksheets and saved with it.
public struct ModelSettings: Codable, Equatable, Sendable {
	public enum Recalculation: String, Codable, Sendable, CaseIterable {
		case automatic
		case manual
	}

	/// What a formula line tells about formulas covering the same cells.
	public enum OverlapInfo: String, Codable, Sendable, CaseIterable {
		case off
		case on
		/// Also the cells whose entered values cover the formula's results.
		case audit
	}

	public static let iterationRange = 1...32767

	public var recalculation: Recalculation
	/// Passes over the cells of a cycle in one recalculation.
	public var iterations: Int
	public var autoCheckFormulas: Bool
	public var inlineFormulaErrors: Bool
	public var overlapInfo: OverlapInfo
	public var autoMarkCalculatedCells: Bool

	public init(recalculation: Recalculation = .automatic, iterations: Int = 1, autoCheckFormulas: Bool = true, inlineFormulaErrors: Bool = true, overlapInfo: OverlapInfo = .on, autoMarkCalculatedCells: Bool = true) {
		self.recalculation = recalculation
		self.iterations = iterations
		self.autoCheckFormulas = autoCheckFormulas
		self.inlineFormulaErrors = inlineFormulaErrors
		self.overlapInfo = overlapInfo
		self.autoMarkCalculatedCells = autoMarkCalculatedCells
	}

	private enum CodingKeys: String, CodingKey {
		case recalculation, iterations, autoCheckFormulas, inlineFormulaErrors, overlapInfo, autoMarkCalculatedCells
	}

	/// Settings missing from a file take their default values.
	public init(from decoder: any Decoder) throws {
		let container = try decoder.container(keyedBy: CodingKeys.self)
		let defaults = ModelSettings()
		recalculation = try container.decodeIfPresent(Recalculation.self, forKey: .recalculation) ?? defaults.recalculation
		let iterations = try container.decodeIfPresent(Int.self, forKey: .iterations) ?? defaults.iterations
		self.iterations = min(max(iterations, Self.iterationRange.lowerBound), Self.iterationRange.upperBound)
		autoCheckFormulas = try container.decodeIfPresent(Bool.self, forKey: .autoCheckFormulas) ?? defaults.autoCheckFormulas
		inlineFormulaErrors = try container.decodeIfPresent(Bool.self, forKey: .inlineFormulaErrors) ?? defaults.inlineFormulaErrors
		overlapInfo = try container.decodeIfPresent(OverlapInfo.self, forKey: .overlapInfo) ?? defaults.overlapInfo
		autoMarkCalculatedCells = try container.decodeIfPresent(Bool.self, forKey: .autoMarkCalculatedCells) ?? defaults.autoMarkCalculatedCells
	}
}
