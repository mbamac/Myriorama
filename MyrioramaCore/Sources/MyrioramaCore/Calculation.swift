// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation

/// Result of checking one formula line.
public struct FormulaCheck: Equatable, Sendable {
	public enum Status: Equatable, Sendable {
		/// Edited while formulas are not checked automatically.
		case unchecked
		case checked
		case mismatch
		case error
		case circular
	}

	public var status: Status
	/// The error, or the warning of a mismatched or circular formula.
	public var problem: FormulaProblem?
}

/// Formulas covering the same cells as one formula of its worksheet.
public struct FormulaOverlap: Equatable, Sendable {
	/// Formulas with lower numbers this one computes cells of.
	public var overlaps: [FormulaID]
	/// Formulas with higher numbers computing cells of this one.
	public var overlappedBy: [FormulaID]

	public init(overlaps: [FormulaID], overlappedBy: [FormulaID]) {
		self.overlaps = overlaps
		self.overlappedBy = overlappedBy
	}

	public var isEmpty: Bool {
		overlaps.isEmpty && overlappedBy.isEmpty
	}
}

/// How a cell relates to a formula, for marking.
public enum FormulaMark: Equatable, Sendable {
	/// The formula computes the cell.
	case computes
	/// The cell is in the formula's region, but a formula with a higher
	/// number or an entered value covers its result.
	case covered
}

/// Calculated values of a model and the dependencies between cells.
///
/// After a change of formulas or structure every calculated cell is
/// computed again; after a change of data only the cells depending on the
/// changed ones. Dependencies are recorded while computing, so a branch of
/// `IF` not taken adds none. Cells depending on each other in a cycle are
/// computed in passes, each from the values of the previous one.
public final class Calculation {
	/// Checks of formula lines; empty and comment-only lines have none.
	public private(set) var checks: [FormulaID: FormulaCheck] = [:]
	/// Cells computed by formulas in the last recalculation.
	public private(set) var evaluationCount = 0
	/// Worksheets with cells in a cycle, in model order.
	public private(set) var cycleWorksheets: [WorksheetID] = []
	public private(set) var overlaps: [FormulaID: FormulaOverlap] = [:]

	private struct Entry {
		var id: FormulaID
		var sheet: Int
		var formula: ParsedFormula
		/// Position of each item among the items the left side covers,
		/// per category.
		var pairing: [[ItemID: Int]]
		/// Items of each category the formula computes.
		var targets: [Set<ItemID>]
		/// Categories its group functions aggregate over.
		var groupSlots: Set<Int>
	}

	private var layout = ModelLayout(Model(worksheets: []))
	/// Results of formulas per worksheet; entered values are not repeated.
	private var sheetResults: [[CellKey: CellValue]] = []
	private var entries: [Entry] = []
	/// Index into `entries` of the formula computing each cell: the one with
	/// the highest number among those covering it.
	private var owner: [SheetCell: Int] = [:]
	private var dependents: [SheetCell: Set<SheetCell>] = [:]
	private var precedents: [SheetCell: [SheetCell]] = [:]
	private var cycle: Set<SheetCell> = []
	private var iterations = 1
	/// Names of the model at the last check, for functions naming cells
	/// by text.
	private var names = ModelNames(Model(worksheets: []))
	/// The clock, random numbers and the rest formulas read from outside.
	public var environment = FormulaEnvironment()
	/// When set, a recalculation stops at this time and the cells not
	/// computed by then have no results.
	public var deadline: Date?
	/// Whether the last recalculation stopped at the deadline.
	public private(set) var stoppedAtDeadline = false
	private var steps = 0
	private var context: EvaluationContext?

	// State of one recalculation.
	private var entered: [CellStore] = []
	private var pending: Set<SheetCell> = []
	private var inProgress: Set<SheetCell> = []
	/// Results before the recalculation, where a cycle starts from.
	private var previous: [SheetCell: CellValue] = [:]
	private var computed: [SheetCell] = []
	private var sawCycle = false

	public init() {}

	// MARK: - Reading results

	/// Results of the formulas of a worksheet.
	public func results(of worksheet: WorksheetID) -> [CellKey: CellValue] {
		guard let sheet = layout.sheet(worksheet), sheet < sheetResults.count else {
			return [:]
		}
		return sheetResults[sheet]
	}

	/// Value shown in a cell: the entered one, otherwise the calculated one.
	public func value(at key: CellKey, in worksheet: Worksheet) -> CellValue? {
		worksheet.cells[key] ?? results(of: worksheet.id)[key]
	}

	/// Formula lines whose status is Error or Mismatch.
	public func hasWarnings(_ worksheet: Worksheet) -> Bool {
		firstWarning(in: worksheet) != nil
	}

	/// The first formula line whose status is Error or Mismatch.
	public func firstWarning(in worksheet: Worksheet) -> FormulaID? {
		worksheet.formulas.first { formula in
			switch checks[formula.id]?.status {
			case .error, .mismatch:
				true
			default:
				false
			}
		}?.id
	}

	/// The first formula line of the worksheet computing a cell of a cycle.
	public func firstCircular(in worksheet: Worksheet) -> FormulaID? {
		worksheet.formulas.first { checks[$0.id]?.status == .circular }?.id
	}

	/// The formula computing a cell, `nil` for a cell no formula computes
	/// or one whose entered value covers the result.
	public func formula(computing key: CellKey, in worksheet: Worksheet) -> FormulaID? {
		guard worksheet.cells[key] == nil, let sheet = layout.sheet(worksheet.id), let index = owner[SheetCell(sheet: sheet, key: key)] else {
			return nil
		}
		return entries[index].id
	}

	/// Whether a formula covers the cell, an entered value over it or not.
	public func isCalculated(_ key: CellKey, in worksheet: Worksheet) -> Bool {
		guard let sheet = layout.sheet(worksheet.id) else {
			return false
		}
		return owner[SheetCell(sheet: sheet, key: key)] != nil
	}

	/// Cells of a worksheet that formulas compute, in no particular order.
	public func calculatedKeys(in worksheet: Worksheet) -> [CellKey] {
		guard let sheet = layout.sheet(worksheet.id) else {
			return []
		}
		return owner.keys.filter { $0.sheet == sheet }.map(\.key)
	}

	/// How a cell relates to a formula, `nil` when it is outside the
	/// formula's region.
	public func mark(of key: CellKey, in worksheet: Worksheet, for formula: FormulaID) -> FormulaMark? {
		guard let entry = entries.first(where: { $0.id == formula }), layout.ids.indices.contains(entry.sheet), layout.ids[entry.sheet] == worksheet.id,
			key.items.count == entry.targets.count,
			zip(key.items, entry.targets).allSatisfy({ $1.contains($0) })
		else {
			return nil
		}
		return self.formula(computing: key, in: worksheet) == formula ? .computes : .covered
	}

	/// Cells of a formula's region whose entered values cover its results,
	/// in no particular order.
	public func enteredOverResults(of formula: FormulaID, in worksheet: Worksheet) -> [CellKey] {
		guard let sheet = layout.sheet(worksheet.id) else {
			return []
		}
		return worksheet.cells.values.keys.filter { key in
			owner[SheetCell(sheet: sheet, key: key)].map { entries[$0].id == formula } ?? false
		}
	}

	// MARK: - Recalculating

	/// Checks every formula and computes every calculated cell of a
	/// worksheet taken on its own.
	public func recalculateAll(_ worksheet: Worksheet) {
		recalculateAll(Model(worksheets: [worksheet]))
	}

	/// Computes again the cells depending on `changed` cells of a worksheet
	/// taken on its own.
	public func recalculate(changed: some Sequence<CellKey>, in worksheet: Worksheet) {
		recalculate(changed: [worksheet.id: Array(changed)], in: Model(worksheets: [worksheet]))
	}

	/// Checks every formula and computes every calculated cell.
	public func recalculateAll(_ model: Model) {
		let old = resultsByCell(in: model)
		check(model)
		findOwners()
		sheetResults = model.worksheets.map { _ in [:] }
		cycle = []
		previous = old
		run(Set(owner.keys), model: model)
	}

	/// Checks every formula without computing anything: results stay as
	/// they were, and a new formula's cells stay empty. For recalculating
	/// by hand.
	public func recheck(_ model: Model) {
		let circular = Set(checks.filter { $0.value.status == .circular }.keys)
		let old = resultsByCell(in: model)
		check(model)
		findOwners()
		sheetResults = model.worksheets.map { _ in [:] }
		// Cells no formula computes any more lose their results.
		for (cell, value) in old where owner[cell] != nil {
			sheetResults[cell.sheet][cell.key] = value
		}
		cycle = []
		for id in circular {
			if let check = checks[id], check.status == .checked || check.status == .mismatch {
				checks[id] = FormulaCheck(status: .circular, problem: FormulaProblem(.circular, range: 0..<0))
			}
		}
	}

	/// Current results keyed by the worksheets' positions in `model`.
	private func resultsByCell(in model: Model) -> [SheetCell: CellValue] {
		var old: [SheetCell: CellValue] = [:]
		let ids = model.worksheets.map(\.id)
		for (sheet, results) in sheetResults.enumerated() where sheet < layout.ids.count {
			guard let index = ids.firstIndex(of: layout.ids[sheet]) else {
				continue
			}
			for (key, value) in results {
				old[SheetCell(sheet: index, key: key)] = value
			}
		}
		return old
	}

	private func findOwners() {
		owner = [:]
		dependents = [:]
		precedents = [:]
		for (index, entry) in entries.enumerated() {
			forEachTarget(of: entry) { owner[$0] = index }
		}
	}

	/// Computes again the cells depending on `changed` cells, whose entered
	/// values changed.
	public func recalculate(changed: [WorksheetID: [CellKey]], in model: Model) {
		iterations = model.settings.iterations
		var dirty: Set<SheetCell> = []
		var queue: [SheetCell] = []
		for (id, keys) in changed {
			guard let sheet = layout.sheet(id) else {
				continue
			}
			for key in keys {
				let cell = SheetCell(sheet: sheet, key: key)
				// An entered value may now cover a calculated cell or uncover it.
				if owner[cell] != nil {
					dirty.insert(cell)
				}
				queue.append(cell)
			}
		}
		while let cell = queue.popLast() {
			for dependent in dependents[cell] ?? [] where dirty.insert(dependent).inserted {
				queue.append(dependent)
			}
		}
		previous = [:]
		for cell in dirty {
			previous[cell] = sheetResults[cell.sheet].removeValue(forKey: cell.key)
			cycle.remove(cell)
		}
		run(dirty, model: model)
	}

	/// Reads every formula line: statuses, the cells each formula covers and
	/// how formulas overlap.
	private func check(_ model: Model) {
		names = ModelNames(model)
		layout = ModelLayout(model)
		iterations = model.settings.iterations
		checks = [:]
		entries = []
		for (sheet, worksheet) in model.worksheets.enumerated() {
			let context = FormulaContext(model: model, sheet: sheet, names: names)
			for line in worksheet.formulas {
				if line.isUnchecked, !line.text.isEmpty {
					checks[line.id] = FormulaCheck(status: .unchecked, problem: nil)
					continue
				}
				switch FormulaParser.parse(line.text, context: context) {
				case nil:
					continue
				case .failure(let problem):
					checks[line.id] = FormulaCheck(status: .error, problem: problem)
				case .success(let formula):
					let status: FormulaCheck.Status = formula.isMismatched ? .mismatch : .checked
					checks[line.id] = FormulaCheck(status: status, problem: formula.isMismatched ? FormulaProblem(.mismatch, range: 0..<0) : nil)
					let items = layout.items[sheet]
					let pairing = items.indices.map { slot in
						let covered = formula.target.restrictions[slot] ?? items[slot]
						return Dictionary(covered.enumerated().map { ($1, $0) }, uniquingKeysWith: { first, _ in first })
					}
					entries.append(Entry(id: line.id, sheet: sheet, formula: formula, pairing: pairing, targets: formula.targetItems(items).map(Set.init), groupSlots: FormulaEvaluator.groupFunctionSlots(formula.expression)))
				}
			}
		}
		findOverlaps()
	}

	/// Formulas of one worksheet overlap when they cover a common cell;
	/// the cells covered form a product of items, so it is enough that
	/// they share an item in every category.
	private func findOverlaps() {
		overlaps = [:]
		for (index, entry) in entries.enumerated() {
			for other in entries[..<index] where other.sheet == entry.sheet {
				let shared = zip(entry.targets, other.targets).allSatisfy { !$0.isDisjoint(with: $1) }
				guard shared, !entry.targets.isEmpty else {
					continue
				}
				overlaps[entry.id, default: FormulaOverlap(overlaps: [], overlappedBy: [])].overlaps.append(other.id)
				overlaps[other.id, default: FormulaOverlap(overlaps: [], overlappedBy: [])].overlappedBy.append(entry.id)
			}
		}
	}

	private func forEachTarget(of entry: Entry, _ body: (SheetCell) -> Void) {
		let items = layout.items[entry.sheet].indices.map { slot in
			layout.items[entry.sheet][slot].filter { entry.targets[slot].contains($0) }
		}
		guard items.allSatisfy({ !$0.isEmpty }) else {
			return
		}
		var key = items.map { $0[0] }
		func walk(_ slot: Int) {
			if slot == items.count {
				body(SheetCell(sheet: entry.sheet, key: CellKey(key)))
				return
			}
			for item in items[slot] {
				key[slot] = item
				walk(slot + 1)
			}
		}
		walk(0)
	}

	// MARK: - Computing

	private func run(_ cells: Set<SheetCell>, model: Model) {
		entered = model.worksheets.map(\.cells)
		context = EvaluationContext(model: model, names: names, environment: environment)
		pending = cells
		computed = []
		stoppedAtDeadline = false
		steps = 0
		sawCycle = false
		evaluationCount = 0
		for cell in cells {
			if stoppedAtDeadline {
				break
			}
			compute(cell)
		}
		if sawCycle {
			iterateCycles()
		}
		entered = []
		context = nil
		previous = [:]
		computed = []
		updateCircularChecks()
	}

	/// Computes a cell and, first, the cells it reads that are not computed
	/// yet. The work is kept on a stack instead of recursion, as a formula
	/// over positions (`Balance[PREV]`) chains every cell of a category.
	private func compute(_ start: SheetCell) {
		guard pending.contains(start) else {
			return
		}
		var stack = [start]
		while let cell = stack.last {
			if reachedDeadline() {
				pending.removeAll()
				inProgress.removeAll()
				return
			}
			guard pending.contains(cell) else {
				stack.removeLast()
				continue
			}
			var missing: [SheetCell] = []
			var reads: [SheetCell] = []
			let value = evaluate(cell, reads: &reads) { read in
				if self.pending.contains(read), !self.inProgress.contains(read) {
					missing.append(read)
					return .blank
				}
				return self.current(read)
			}
			if missing.isEmpty {
				finish(cell, value: value, reads: reads)
				inProgress.remove(cell)
				stack.removeLast()
			} else {
				inProgress.insert(cell)
				stack.append(contentsOf: missing)
			}
		}
	}

	/// Whether the deadline has passed; the clock is read every 256 steps.
	private func reachedDeadline() -> Bool {
		guard let deadline, !stoppedAtDeadline else {
			return stoppedAtDeadline
		}
		steps &+= 1
		if steps & 255 == 1, Date() >= deadline {
			stoppedAtDeadline = true
		}
		return stoppedAtDeadline
	}

	/// The value a computed cell sees: an entered one, a result, or, for a
	/// cell still waiting in a cycle, where the cycle starts from.
	private func current(_ cell: SheetCell) -> CalcValue {
		if let value = entered[cell.sheet][cell.key] {
			return CalcValue(value)
		}
		if inProgress.contains(cell) {
			sawCycle = true
			return CalcValue(previous[cell])
		}
		return CalcValue(sheetResults[cell.sheet][cell.key])
	}

	/// The formula's value at a cell, with the cells it read; `nil` for a
	/// cell with an entered value or no formula.
	private func evaluate(_ cell: SheetCell, reads: inout [SheetCell], read: (SheetCell) -> CalcValue) -> CalcValue? {
		guard entered[cell.sheet][cell.key] == nil, let index = owner[cell] else {
			return nil
		}
		let entry = entries[index]
		guard let context else {
			return nil
		}
		let evaluator = FormulaEvaluator(formula: entry.formula, sheet: entry.sheet, target: cell.key, layout: layout, pairing: entry.pairing, context: context)
		var list: [SheetCell] = []
		let value = evaluator.value { other in
			list.append(other)
			return read(other)
		} skips: { other, slots in
			// A value entered over a summary counts as an ordinary one. The
			// cell is a dependency either way: an entry there changes this.
			list.append(other)
			guard self.entered[other.sheet][other.key] == nil, let index = self.owner[other], self.entries[index].sheet == other.sheet else {
				return false
			}
			return !self.entries[index].groupSlots.isDisjoint(with: slots)
		}
		reads = list
		return value
	}

	private func finish(_ cell: SheetCell, value: CalcValue?, reads: [SheetCell]) {
		pending.remove(cell)
		for precedent in precedents.removeValue(forKey: cell) ?? [] {
			dependents[precedent]?.remove(cell)
		}
		guard let value else {
			sheetResults[cell.sheet][cell.key] = nil
			return
		}
		evaluationCount += 1
		computed.append(cell)
		sheetResults[cell.sheet][cell.key] = value.cellValue
		precedents[cell] = reads
		for read in reads {
			dependents[read, default: []].insert(cell)
		}
	}

	// MARK: - Cycles

	/// Computes the cells of cycles in passes, each from the values of the
	/// previous pass, then the cells depending on them again.
	private func iterateCycles() {
		let members = cycleMembers()
		guard !members.isEmpty else {
			return
		}
		cycle.formUnion(members)
		var values: [SheetCell: CalcValue] = [:]
		for cell in members {
			values[cell] = CalcValue(previous[cell])
		}
		for _ in 0..<max(iterations, 1) {
			if reachedDeadline() {
				break
			}
			var next: [SheetCell: CalcValue] = [:]
			for cell in members {
				var reads: [SheetCell] = []
				let value = evaluate(cell, reads: &reads) { read in
					if let value = values[read] {
						return value
					}
					if let value = self.entered[read.sheet][read.key] {
						return CalcValue(value)
					}
					return CalcValue(self.sheetResults[read.sheet][read.key])
				}
				evaluationCount += 1
				next[cell] = value ?? .blank
			}
			values = next
		}
		for (cell, value) in values {
			sheetResults[cell.sheet][cell.key] = value.cellValue
		}
		// Cells depending on a cycle saw its values from before the passes.
		var after: Set<SheetCell> = []
		var queue = Array(members)
		while let cell = queue.popLast() {
			for dependent in dependents[cell] ?? [] where !cycle.contains(dependent) && after.insert(dependent).inserted {
				queue.append(dependent)
			}
		}
		pending = after
		for cell in after {
			compute(cell)
		}
	}

	/// Cells computed in this recalculation that lie on a cycle: strongly
	/// connected components of the graph of reads with more than one cell,
	/// or a cell reading itself. Found without recursion.
	private func cycleMembers() -> Set<SheetCell> {
		let nodes = Set(computed)
		var indices: [SheetCell: Int] = [:]
		var lowlinks: [SheetCell: Int] = [:]
		var onStack: Set<SheetCell> = []
		var stack: [SheetCell] = []
		var next = 0
		var members: Set<SheetCell> = []
		for root in computed where indices[root] == nil {
			var work: [(cell: SheetCell, edge: Int)] = [(root, 0)]
			indices[root] = next
			lowlinks[root] = next
			next += 1
			stack.append(root)
			onStack.insert(root)
			while let (cell, edge) = work.last {
				let edges = (precedents[cell] ?? []).filter { nodes.contains($0) }
				if edge < edges.count {
					work[work.count - 1].edge += 1
					let other = edges[edge]
					if indices[other] == nil {
						indices[other] = next
						lowlinks[other] = next
						next += 1
						stack.append(other)
						onStack.insert(other)
						work.append((other, 0))
					} else if onStack.contains(other) {
						lowlinks[cell] = min(lowlinks[cell]!, indices[other]!)
					}
					continue
				}
				work.removeLast()
				if let parent = work.last {
					lowlinks[parent.cell] = min(lowlinks[parent.cell]!, lowlinks[cell]!)
				}
				guard lowlinks[cell] == indices[cell] else {
					continue
				}
				var component: [SheetCell] = []
				while let top = stack.popLast() {
					onStack.remove(top)
					component.append(top)
					if top == cell {
						break
					}
				}
				if component.count > 1 || edges.contains(cell) {
					members.formUnion(component)
				}
			}
		}
		return members
	}

	private func updateCircularChecks() {
		var circular: Set<FormulaID> = []
		var sheets: Set<Int> = []
		for cell in cycle {
			if let index = owner[cell] {
				circular.insert(entries[index].id)
			}
			sheets.insert(cell.sheet)
		}
		cycleWorksheets = sheets.sorted().map { layout.ids[$0] }
		for entry in entries {
			guard var check = checks[entry.id] else {
				continue
			}
			if circular.contains(entry.id) {
				check = FormulaCheck(status: .circular, problem: FormulaProblem(.circular, range: 0..<0))
			} else if check.status == .circular {
				check = entry.formula.isMismatched
					? FormulaCheck(status: .mismatch, problem: FormulaProblem(.mismatch, range: 0..<0))
					: FormulaCheck(status: .checked, problem: nil)
			}
			checks[entry.id] = check
		}
	}
}
