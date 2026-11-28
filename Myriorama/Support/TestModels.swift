// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

#if DEBUG
import Foundation
import MyrioramaCore

/// Argument of interface tests: a new document starts with a ready model
/// instead of one built by typing in the window, which took most of the
/// time of the tests. The models are made by the operations the window
/// uses, from the model of a new document.
nonisolated enum TestModels {
	static let key = "testModel"

	/// The model named by the argument, or `nil` without it.
	static func requested() -> Model? {
		guard let name = UserDefaults.standard.string(forKey: key), !name.isEmpty else {
			return nil
		}
		return model(named: name)
	}

	static func model(named name: String) -> Model? {
		switch name {
		case "travel":
			travel()
		case "countries":
			countries()
		case "soda":
			soda()
		case "sample":
			Model.sample()
		default:
			nil
		}
	}

	/// Category A: Planes, Trains, Automobiles; Category B: This Year,
	/// Next Year; This Year holds 740, 140 and 640.
	private static func travel() -> Model {
		var sheet = Sheet()
		sheet.rename("Item A1", to: "Planes")
		sheet.rename("Item B1", to: "This Year")
		sheet.add("Next Year", after: "This Year")
		sheet.add("Trains", after: "Planes")
		sheet.add("Automobiles", after: "Trains")
		sheet.enter(740, at: ["Planes", "This Year"])
		sheet.enter(140, at: ["Trains", "This Year"])
		sheet.enter(640, at: ["Automobiles", "This Year"])
		return sheet.model
	}

	/// Travel (Planes, Trains, Automobiles) in the rows with Country
	/// (Canada, Japan, France, Germany) inside it, Hours (This Year, Next
	/// Year) in the columns; This Year holds data of every country but
	/// Canada, and `Next Year = This Year * 1.2`.
	private static func countries() -> Model {
		var sheet = Sheet()
		sheet.rename("Item A1", to: "Planes")
		sheet.rename("Item B1", to: "This Year")
		sheet.add("Next Year", after: "This Year")
		sheet.add("Trains", after: "Planes")
		sheet.add("Automobiles", after: "Trains")
		sheet.renameCategory("Category A", to: "Travel")
		sheet.renameCategory("Category B", to: "Hours")
		sheet.addCategory(after: "Travel", named: "Country")
		sheet.rename("Item C1", to: "Canada")
		sheet.add("Japan", after: "Canada")
		sheet.add("France", after: "Japan")
		sheet.add("Germany", after: "France")
		let data: [(String, [Double])] = [("Japan", [430, 290, 150]), ("France", [320, 460, 210]), ("Germany", [425, 430, 325])]
		for (country, values) in data {
			for (kind, value) in zip(["Planes", "Trains", "Automobiles"], values) {
				sheet.enter(value, at: [kind, "This Year", country])
			}
		}
		sheet.setFormula("Next Year = This Year * 1.2")
		return sheet.model
	}

	/// Category A: Cola, Rootbeer; Category B: Q1, Q2; Q1:Cola holds 1 and
	/// Q2:Cola 2.
	private static func soda() -> Model {
		var sheet = Sheet()
		sheet.rename("Item A1", to: "Cola")
		sheet.rename("Item B1", to: "Q1")
		sheet.add("Rootbeer", after: "Cola")
		sheet.add("Q2", after: "Q1")
		sheet.enter(1, at: ["Cola", "Q1"])
		sheet.enter(2, at: ["Cola", "Q2"])
		return sheet.model
	}

	/// The first worksheet of a new model, changed by names; a refused
	/// operation stops the program, since the test could not go on.
	private nonisolated struct Sheet {
		var model = Model.makeNew(settings: AppSettings.newModelSettings(), font: AppSettings.defaultFont())

		private var worksheet: Worksheet {
			get { model.worksheets[0] }
			set { model.worksheets[0] = newValue }
		}

		private func category(_ name: String) -> ItemCategory {
			worksheet.categories.first { $0.name == name }!
		}

		/// The category holding an item named `name`, and the item.
		private func item(_ name: String) -> (ItemCategory, Item) {
			for category in worksheet.categories {
				if let item = category.items.first(where: { $0.name == name }) {
					return (category, item)
				}
			}
			fatalError("No item \(name)")
		}

		mutating func rename(_ old: String, to new: String) {
			let (category, item) = item(old)
			worksheet.apply(try! worksheet.renameItem(item.id, in: category.id, to: new)!)
		}

		/// Like Return on a name and typing: the item gets the next default
		/// name first, which moves the counter of default names on.
		mutating func add(_ name: String, after previous: String) {
			let (category, item) = item(previous)
			let added = worksheet.addItem(in: category.id, next: item.id, before: false)
			worksheet.apply(added.edit)
			if let rename = try! worksheet.renameItem(added.item, in: category.id, to: name) {
				worksheet.apply(rename)
			}
		}

		mutating func renameCategory(_ old: String, to new: String) {
			worksheet.apply(try! worksheet.renameCategory(category(old).id, to: new)!)
		}

		/// A new category in the rows right after (inside) `outer`.
		mutating func addCategory(after outer: String, named name: String) {
			let view = worksheet.views[0].id
			let outerID = category(outer).id
			let added = try! worksheet.addCategory(in: view, nextTo: outerID)
			worksheet.apply(added.edit)
			// It comes in as the outer neighbour; the index counts the tiles
			// before the move.
			let outerIndex = worksheet.views[0].arrangement.rows.firstIndex(of: outerID)!
			if let move = try! worksheet.moveCategory(added.category, in: view, to: .rows, at: outerIndex + 1) {
				worksheet.apply(move)
			}
			worksheet.apply(try! worksheet.renameCategory(added.category, to: name)!)
		}

		/// Enters a number in the cell named by one item of every category.
		mutating func enter(_ value: Double, at names: [String]) {
			let key = CellKey(worksheet.categories.map { category in
				category.items.first { names.contains($0.name) }!.id
			})
			worksheet.apply(.setCells([key: .number(value)]))
		}

		mutating func setFormula(_ text: String) {
			worksheet.apply(.setFormulas(worksheet.formulasSettingText(text, at: 0)))
		}
	}
}
#endif
