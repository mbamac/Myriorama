// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation

extension FormulaLexer {
	/// The worksheet whose names each token holds: `own` outside a region
	/// of another worksheet, the worksheet written before `::` inside one,
	/// `nil` when that worksheet is unknown.
	static func worksheets(of tokens: [Token], own: WorksheetID) -> [WorksheetID?] {
		var result: [WorksheetID?] = []
		var named: WorksheetID?
		for (index, token) in tokens.enumerated() {
			if !token.isForeign {
				result.append(own)
				if case .worksheet(let id) = token.kind {
					named = id
				} else if case .unknownWorksheet = token.kind {
					named = nil
				}
				continue
			}
			if index > 0, !tokens[index - 1].isForeign, tokens[index - 1].kind != .symbol(.doubleColon) {
				named = nil
			}
			result.append(named)
		}
		return result
	}
}

extension Model {
	/// Rewrites, in formulas of the other worksheets, the names of `target`
	/// of worksheet `sheet` written after `::` as `name`. Called before the
	/// part is renamed, while the old name still identifies it.
	mutating func renameForeignReferences(to target: NameTarget, in sheet: Int, as name: String) {
		let names = ModelNames(self)
		let id = worksheets[sheet].id
		let source = worksheets[sheet]
		let spelling = Names.formulaSpelling(name)
		for other in worksheets.indices where other != sheet {
			for line in worksheets[other].formulas.indices {
				let text = worksheets[other].formulas[line].text
				guard text.contains("::"), let tokens = try? FormulaLexer.tokens(of: text, names: names.tables[other], model: names) else {
					continue
				}
				let owners = FormulaLexer.worksheets(of: tokens, own: worksheets[other].id)
				var characters = Array(text)
				var changed = false
				for (range, named) in source.resolvedNames(in: tokens, include: { tokens[$0].isForeign && owners[$0] == id }).reversed() where named == target {
					characters.replaceSubrange(range, with: spelling)
					changed = true
				}
				if changed {
					worksheets[other].formulas[line].text = String(characters)
				}
			}
		}
	}

	/// Rewrites the name of worksheet `id` before `::` in every formula.
	mutating func renameWorksheetReferences(_ id: WorksheetID, as name: String) {
		let names = ModelNames(self)
		let spelling = Names.formulaSpelling(name)
		for sheet in worksheets.indices {
			for line in worksheets[sheet].formulas.indices {
				let text = worksheets[sheet].formulas[line].text
				guard text.contains("::"), let tokens = try? FormulaLexer.tokens(of: text, names: names.tables[sheet], model: names) else {
					continue
				}
				var characters = Array(text)
				var changed = false
				for token in tokens.reversed() where token.kind == .worksheet(id) {
					characters.replaceSubrange(token.range, with: spelling)
					changed = true
				}
				if changed {
					worksheets[sheet].formulas[line].text = String(characters)
				}
			}
		}
	}

	/// `Create > Worksheet`: a new worksheet like a new model's, after the
	/// others, named with the next free number.
	public func addWorksheet(font: FontSpec = .standard) -> (edit: ModelEdit, worksheet: WorksheetID) {
		let worksheet = Worksheet.makeNew(name: addedWorksheetName, font: font)
		return (.insertWorksheet(worksheet, index: worksheets.count), worksheet.id)
	}

	/// Renames a worksheet; names are unique in the model. `nil` when the
	/// name does not change.
	public func renameWorksheet(_ id: WorksheetID, to raw: String) throws(NameError) -> ModelEdit? {
		let name = try Names.normalized(raw)
		guard let worksheet = worksheet(id), worksheet.name != name else {
			return nil
		}
		if partNameTaken(name, except: id.uuid) {
			throw .inUse(name)
		}
		return .renameWorksheet(id, name)
	}
}

/// What `Edit > Clear…` removes from the selected cells.
public enum ClearMode: String, CaseIterable, Sendable {
	/// Entered values and empty overlays; calculated values come back.
	case dataOnly
	/// Also hides calculated values under empty overlays.
	case dataAndCalculatedValues
}

extension Worksheet {
	/// `Edit > Clear…` on cells; `calculated` tells which of them a formula
	/// computes. `nil` when nothing changes.
	public func clear(_ keys: [CellKey], mode: ClearMode, calculated: (CellKey) -> Bool) -> WorksheetEdit? {
		var changes: [CellKey: CellValue?] = [:]
		for key in keys {
			let wanted: CellValue? = mode == .dataAndCalculatedValues && calculated(key) ? .blank : nil
			if cells[key] != wanted {
				changes[key] = .some(wanted)
			}
		}
		return changes.isEmpty ? nil : .setCells(changes)
	}

	/// The formula list with line `from` moved to position `to` (both
	/// indices in the current list), which changes its priority.
	public func formulasMoving(_ id: FormulaID, to index: Int) -> [Formula]? {
		guard let from = formulas.firstIndex(where: { $0.id == id }), !formulas[from].text.isEmpty else {
			return nil
		}
		var list = formulas
		let line = list.remove(at: from)
		// The empty last line stays last.
		let limit = list.last?.text.isEmpty == true ? list.count - 1 : list.count
		list.insert(line, at: min(max(index, 0), limit))
		return list == formulas ? nil : list
	}

	/// The formula list after checking `ids`, or every line when empty.
	/// `nil` when no line was unchecked.
	public func formulasChecking(_ ids: Set<FormulaID>) -> [Formula]? {
		var list = formulas
		var changed = false
		for index in list.indices where list[index].isUnchecked && (ids.isEmpty || ids.contains(list[index].id)) {
			list[index].isUnchecked = false
			changed = true
		}
		return changed ? list : nil
	}
}
