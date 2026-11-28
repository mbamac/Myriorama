// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation

/// A name written with its group prefixes, `A.B.Name`, as tokens.
struct NameChain {
	/// Token indices of the segments, outermost first.
	var tokens: [Int]
	/// Characters of the whole chain in the formula line.
	var range: Range<Int>
}

/// What a name chain stands for.
enum ChainResolution: Equatable {
	/// The part named, and for each prefix the group it matched.
	case target(NameTarget, prefixes: [NameTarget])
	/// Several parts at the same depth fit; `candidates` in structural order.
	case ambiguous(candidates: [NameTarget])
	/// The prefixes match no enclosing groups of a part with the name.
	case unknown
}

extension FormulaLexer {
	/// Name chains among `tokens`: names joined by dots. Only the tokens
	/// `include` accepts count, by default those of the formula's own
	/// worksheet.
	static func chains(in tokens: [Token], include: (Int) -> Bool = { _ in true }) -> [NameChain] {
		var result: [NameChain] = []
		var index = 0
		while index < tokens.count {
			guard case .name = tokens[index].kind, include(index) else {
				index += 1
				continue
			}
			var segments = [index]
			while index + 2 < tokens.count, tokens[index + 1].kind == .symbol(.dot), case .name = tokens[index + 2].kind {
				index += 2
				segments.append(index)
			}
			result.append(NameChain(tokens: segments, range: tokens[segments[0]].range.lowerBound..<tokens[index].range.upperBound))
			index += 1
		}
		return result
	}
}

extension Worksheet {
	/// Resolves a name with its group prefixes, given the parts each segment
	/// can name, outermost first. Prefixes are enclosing groups in order,
	/// not necessarily the nearest ones. Of several fitting parts the least
	/// nested one is meant; a tie is ambiguous.
	func resolve(_ segments: [[NameTarget]]) -> ChainResolution {
		let prefixes = segments.dropLast()
		var fits: [(target: NameTarget, depth: Int, matched: [NameTarget])] = []
		for candidate in segments.last ?? [] {
			guard let member = candidate.member, let category = category(candidate.category) else {
				if prefixes.isEmpty {
					fits.append((candidate, 0, []))
				}
				continue
			}
			let ancestors = category.ancestors(of: member)
			var matched: [NameTarget] = []
			var position = 0
			for prefix in prefixes {
				guard let found = ancestors[position...].firstIndex(where: { prefix.contains(.group(category.id, $0)) }) else {
					break
				}
				matched.append(.group(category.id, ancestors[found]))
				position = found + 1
			}
			if matched.count == prefixes.count {
				fits.append((candidate, ancestors.count, matched))
			}
		}
		guard let shallowest = fits.map(\.depth).min() else {
			return .unknown
		}
		let best = fits.filter { $0.depth == shallowest }
		if best.count == 1 {
			return .target(best[0].target, prefixes: best[0].matched)
		}
		return .ambiguous(candidates: best.map(\.target).sorted { structuralPosition($0) < structuralPosition($1) })
	}

	/// Position of a part's first leaf, for ordering candidates.
	private func structuralPosition(_ target: NameTarget) -> Int {
		guard let category = category(target.category), let member = target.member, let first = category.leaves(of: member).first else {
			return 0
		}
		return category.index(of: first) ?? 0
	}

	/// The shortest way to write a member in a formula: its name, preceded
	/// by as many of its nearest enclosing groups as it takes to tell it
	/// from members of other groups with the same name.
	public func formulaPath(_ member: Member, in categoryID: CategoryID) -> String {
		let category = category(categoryID)!
		let names = NameTable(self)
		let target: NameTarget = switch member {
		case .item(let id): .item(categoryID, id)
		case .group(let id): .group(categoryID, id)
		}
		let ancestors = category.ancestors(of: member).map { category.group($0)!.name }
		let own = category.name(of: member)
		for count in 0...ancestors.count {
			let path = Array(ancestors.suffix(count)) + [own]
			let segments = path.map { names.targets($0) ?? [] }
			if case .target(target, _) = resolve(segments) {
				return path.map(Names.formulaSpelling).joined(separator: ".")
			}
		}
		return (ancestors + [own]).map(Names.formulaSpelling).joined(separator: ".")
	}

	/// The parts each name token of a line stands for: the chain's part for
	/// its last segment and the matched groups for its prefixes. Chains that
	/// resolve to nothing or to several parts are left out.
	func resolvedNames(in tokens: [Token], include: (Int) -> Bool = { _ in true }) -> [(range: Range<Int>, target: NameTarget)] {
		var result: [(Range<Int>, NameTarget)] = []
		for chain in FormulaLexer.chains(in: tokens, include: include) {
			let segments = chain.tokens.map { index -> [NameTarget] in
				if case .name(let targets) = tokens[index].kind {
					return targets
				}
				return []
			}
			guard case .target(let target, let prefixes) = resolve(segments) else {
				continue
			}
			for (index, prefix) in zip(chain.tokens, prefixes) {
				result.append((tokens[index].range, prefix))
			}
			result.append((tokens[chain.tokens.last!].range, target))
		}
		return result
	}

	/// Rewrites the names of `target` in the formula lines as `name`,
	/// leaving the rest of each line as the user wrote it. Called before the
	/// part is renamed, while the old name still identifies it.
	mutating func renameReferences(to target: NameTarget, as name: String) {
		let names = NameTable(self)
		let spelling = Names.formulaSpelling(name)
		for index in formulas.indices {
			guard let tokens = try? FormulaLexer.tokens(of: formulas[index].text, names: names) else {
				continue
			}
			var characters = Array(formulas[index].text)
			var changed = false
			for (range, named) in resolvedNames(in: tokens, include: { !tokens[$0].isForeign }).reversed() where named == target {
				characters.replaceSubrange(range, with: spelling)
				changed = true
			}
			if changed {
				formulas[index].text = String(characters)
			}
		}
	}

	/// The formula lines after ungrouping `groupIDs`: a name of an
	/// ungrouped group becomes the range from its first to its last member
	/// without its summary, and a name with an ungrouped group among its
	/// prefixes is written as it reads in `regrouped`, the worksheet after
	/// the change.
	func formulasAfterUngroup(_ groupIDs: Set<GroupID>, in categoryID: CategoryID, regrouped: Worksheet) -> [Formula] {
		let category = category(categoryID)!
		// Members of an ungrouped group inside take its place.
		func expand(_ member: Member) -> [Member] {
			if case .group(let inner) = member, groupIDs.contains(inner) {
				return category.children(of: inner).flatMap(expand)
			}
			return [member]
		}
		func members(of group: GroupID) -> [Member] {
			let summary = category.group(group)?.summary.map(Member.item)
			return category.children(of: group).filter { $0 != summary }.flatMap(expand)
		}
		func rangeEnds(_ group: GroupID) -> (first: String, last: String, count: Int) {
			var list = members(of: group)
			if list.isEmpty, let summary = category.group(group)?.summary {
				list = [.item(summary)]
			}
			return (regrouped.formulaPath(list.first!, in: categoryID), regrouped.formulaPath(list.last!, in: categoryID), list.count)
		}
		func rangeText(_ group: GroupID) -> String {
			let ends = rangeEnds(group)
			return ends.count == 1 ? ends.first : ends.first + " .. " + ends.last
		}
		let names = NameTable(self)
		var list = formulas
		for index in list.indices {
			guard let tokens = try? FormulaLexer.tokens(of: list[index].text, names: names) else {
				continue
			}
			var characters = Array(list[index].text)
			for chain in FormulaLexer.chains(in: tokens, include: { !tokens[$0].isForeign }).reversed() {
				let last = chain.tokens.last!
				let following = tokens[min(last + 1, tokens.count - 1)].kind
				let preceding = chain.tokens[0] > 0 ? tokens[chain.tokens[0] - 1].kind : nil
				let segments = chain.tokens.map { index -> [NameTarget] in
					if case .name(let targets) = tokens[index].kind {
						return targets
					}
					return []
				}
				guard case .target(let target, let prefixes) = resolve(segments), target.category == categoryID, let member = target.member else {
					continue
				}
				let text: String
				if case .group(let group) = member, groupIDs.contains(group) {
					// A position counts in the group, which is gone: the name
					// stays and the formula reports it.
					if following == .symbol(.leftBracket) {
						continue
					}
					// A range end stands for the group's first or last member.
					if following == .symbol(.dotDot) {
						text = rangeEnds(group).first
					} else if preceding == .symbol(.dotDot) {
						text = rangeEnds(group).last
					} else {
						text = rangeText(group)
					}
				} else if prefixes.contains(where: { if case .group(_, let group) = $0 { groupIDs.contains(group) } else { false } }) {
					text = regrouped.formulaPath(member, in: categoryID)
				} else {
					continue
				}
				characters.replaceSubrange(chain.range, with: text)
			}
			list[index].text = String(characters)
		}
		return list
	}
}
