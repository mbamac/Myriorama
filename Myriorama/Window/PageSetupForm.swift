// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import MyrioramaCore
import SwiftUI
#if os(macOS)
import AppKit
#endif

/// A page setup being changed in the page setup panel; the panel's OK
/// applies it.
@Observable
final class PageSetupDraft {
	var setup: PageSetup
	let isPresentation: Bool
	let units: Units
	/// The paper as the panel opened, turned: margins may take up to half
	/// of it.
	let paper: (width: Double, height: Double)

	init(setup: PageSetup, isPresentation: Bool, units: Units, paper: (width: Double, height: Double)) {
		self.setup = setup
		self.isPresentation = isPresentation
		self.units = units
		self.paper = paper
	}
}

/// A code the header and footer editor inserts.
enum HeaderCode: CaseIterable {
	case page, pages, date, time, view, part, model, file, left, center, right

	var text: String {
		switch self {
		case .page: "{#}"
		case .pages: "{P}"
		case .date: "{D}"
		case .time: "{T}"
		case .view: "{V}"
		case .part: "{W}"
		case .model: "{M}"
		case .file: "{N}"
		case .left: "{L}"
		case .center: "{C}"
		case .right: "{R}"
		}
	}
}

extension Units {
	/// Points in one unit.
	var points: Double {
		switch self {
		case .inches: 72
		case .centimeters: 72 / 2.54
		case .points: 1
		case .picas: 12
		}
	}
}

/// The fields added to the system's page setup panel.
struct PageSetupForm: View {
	@Bindable var draft: PageSetupDraft
	@State private var showsHeaderFooter = false

	var body: some View {
		Grid(alignment: .leadingFirstTextBaseline, horizontalSpacing: 8, verticalSpacing: 8) {
			if !draft.isPresentation {
				GridRow {
					Text(Strings.pageSetupContent)
					VStack(alignment: .leading, spacing: 4) {
						Toggle(isOn: $draft.setup.dataPane) {
							Text(Strings.pageSetupDataPane)
						}
						.disabled(!draft.setup.formulaPane)
						.accessibilityIdentifier("pageSetup.dataPane")
						Toggle(isOn: $draft.setup.formulaPane) {
							Text(Strings.pageSetupFormulaPane)
						}
						.disabled(!draft.setup.dataPane)
						.accessibilityIdentifier("pageSetup.formulaPane")
						Toggle(isOn: $draft.setup.bothPanesOnSamePage) {
							Text(Strings.pageSetupBothPanes)
						}
						.padding(.leading, 18)
						.disabled(!(draft.setup.dataPane && draft.setup.formulaPane))
						.accessibilityIdentifier("pageSetup.bothPanes")
					}
				}
				GridRow {
					Text(Strings.pageSetupItemNames)
					Picker(selection: $draft.setup.itemNames) {
						Text(Strings.pageSetupAllPages).tag(PageSetup.ItemNames.allPages)
						Text(Strings.pageSetupTopAndLeftPages).tag(PageSetup.ItemNames.topAndLeftPages)
					} label: {
						Text(Strings.pageSetupItemNames)
					}
					.labelsHidden()
					.pickerStyle(.radioGroup)
					.accessibilityIdentifier("pageSetup.itemNames")
				}
				GridRow {
					Text(Strings.pageSetupPageOrder)
					Picker(selection: $draft.setup.pageOrder) {
						Text(Strings.pageSetupLeftToRight).tag(PageSetup.PageOrder.leftToRight)
						Text(Strings.pageSetupTopToBottom).tag(PageSetup.PageOrder.topToBottom)
					} label: {
						Text(Strings.pageSetupPageOrder)
					}
					.labelsHidden()
					.pickerStyle(.radioGroup)
					.accessibilityIdentifier("pageSetup.pageOrder")
				}
			}
			GridRow {
				Text(Strings.pageSetupMargins)
				Grid(alignment: .leadingFirstTextBaseline, horizontalSpacing: 6, verticalSpacing: 4) {
					GridRow {
						marginField(Strings.pageSetupTop, \.top, id: "top")
						marginField(Strings.pageSetupBottom, \.bottom, id: "bottom")
					}
					GridRow {
						marginField(Strings.pageSetupLeft, \.left, id: "left")
						marginField(Strings.pageSetupRight, \.right, id: "right")
					}
				}
			}
			if !draft.isPresentation {
				GridRow {
					Color.clear.frame(width: 1, height: 1)
					VStack(alignment: .leading, spacing: 4) {
						Toggle(isOn: $draft.setup.centerHorizontally) {
							Text(Strings.pageSetupCenterHorizontally)
						}
						.accessibilityIdentifier("pageSetup.centerHorizontally")
						Toggle(isOn: $draft.setup.centerVertically) {
							Text(Strings.pageSetupCenterVertically)
						}
						.accessibilityIdentifier("pageSetup.centerVertically")
					}
				}
			}
			if !draft.isPresentation {
				GridRow {
					Color.clear.frame(width: 1, height: 1)
					// The scaling itself is the system panel's field.
					Toggle(isOn: $draft.setup.fitToPage) {
						Text(Strings.pageSetupFitToPage)
					}
					.accessibilityIdentifier("pageSetup.fitToPage")
				}
			}
			if !draft.isPresentation {
				GridRow {
					Text(Strings.pageSetupFirstPageNumber)
					TextField(value: firstPageNumber, format: .number) {
						Text(Strings.pageSetupFirstPageNumber)
					}
					.labelsHidden()
					.frame(width: 56)
					.accessibilityIdentifier("pageSetup.firstPageNumber")
				}
			}
			GridRow {
				Color.clear.frame(width: 1, height: 1)
				Button {
					showsHeaderFooter = true
				} label: {
					Text(Strings.pageSetupHeaderFooter)
				}
				.accessibilityIdentifier("pageSetup.headerFooter")
				.popover(isPresented: $showsHeaderFooter, arrowEdge: .trailing) {
					HeaderFooterEditor(draft: draft)
				}
			}
		}
		.padding(16)
		.fixedSize()
	}

	private var firstPageNumber: Binding<Int> {
		Binding {
			draft.setup.firstPageNumber
		} set: {
			draft.setup.firstPageNumber = min(max($0, PageSetup.firstPageRange.lowerBound), PageSetup.firstPageRange.upperBound)
		}
	}

	/// A margin in the program's units, from 0 to half of the paper.
	private func marginField(_ label: LocalizedStringResource, _ side: WritableKeyPath<PageMargins, Double>, id: String) -> some View {
		let units = draft.units
		let value = Binding<Double> {
			draft.setup.margins[keyPath: side] / units.points
		} set: { value in
			let horizontal = side == \PageMargins.left || side == \PageMargins.right
			let largest = (horizontal ? draft.paper.width : draft.paper.height) / 2
			draft.setup.margins[keyPath: side] = min(max(value * units.points, 0), largest)
		}
		let places = units == .points ? 0 : 2
		// Cells of the margins grid, so the fields stand in columns.
		return Group {
			Text(label)
			TextField(value: value, format: .number.precision(.fractionLength(places))) {
				Text(label)
			}
			.labelsHidden()
			.frame(width: 56)
			.accessibilityLabel(Text(label))
			.accessibilityIdentifier("pageSetup.margin.\(id)")
			Text(Strings.unitSymbol(units))
		}
	}
}

/// The header and footer fields with buttons inserting codes.
struct HeaderFooterEditor: View {
	@Bindable var draft: PageSetupDraft
	@State private var headerSelection: TextSelection?
	@State private var footerSelection: TextSelection?
	@State private var editsFooter = false
	@FocusState private var focus: Field?

	enum Field {
		case header
		case footer
	}

	private static let sizes = [8, 9, 10, 12, 14, 18, 24]

	var body: some View {
		VStack(alignment: .leading, spacing: 8) {
			Text(Strings.pageSetupHeader)
			TextEditor(text: $draft.setup.header, selection: $headerSelection)
				.font(.body.monospaced())
				.frame(width: 360, height: 54)
				.focused($focus, equals: .header)
				.accessibilityLabel(Text(Strings.pageSetupHeader))
				.accessibilityIdentifier("pageSetup.header")
			Text(Strings.pageSetupFooter)
			TextEditor(text: $draft.setup.footer, selection: $footerSelection)
				.font(.body.monospaced())
				.frame(width: 360, height: 54)
				.focused($focus, equals: .footer)
				.accessibilityLabel(Text(Strings.pageSetupFooter))
				.accessibilityIdentifier("pageSetup.footer")
			Text(Strings.pageSetupInsert)
			HStack(spacing: 4) {
				ForEach(HeaderCode.allCases, id: \.self) { code in
					Button {
						insert(code.text)
					} label: {
						Text(Strings.headerCode(code))
					}
					.controlSize(.small)
					.accessibilityIdentifier("pageSetup.code.\(code.text)")
				}
			}
			HStack {
				Menu {
					Button {
						insert("{F}")
					} label: {
						Text(Strings.pageSetupDefaultFont)
					}
					Divider()
					ForEach(Self.families, id: \.self) { family in
						Button {
							insert("{F \"\(family)\"}")
						} label: {
							Text(verbatim: family)
						}
					}
				} label: {
					Text(Strings.pageSetupFont)
				}
				.fixedSize()
				Menu {
					ForEach(Self.sizes, id: \.self) { size in
						Button {
							insert("{F \(size)}")
						} label: {
							Text(verbatim: String(size))
						}
					}
				} label: {
					Text(Strings.pageSetupFontSize)
				}
				.fixedSize()
			}
		}
		.padding(16)
		.onChange(of: focus) { _, field in
			if let field {
				editsFooter = field == .footer
			}
		}
	}

	private static var families: [String] {
		#if os(macOS)
		NSFontManager.shared.availableFontFamilies
		#else
		[]
		#endif
	}

	/// Puts `code` at the cursor of the field edited last, in place of
	/// selected text.
	private func insert(_ code: String) {
		if editsFooter {
			insert(code, into: &draft.setup.footer, selection: &footerSelection)
		} else {
			insert(code, into: &draft.setup.header, selection: &headerSelection)
		}
	}

	private func insert(_ code: String, into text: inout String, selection: inout TextSelection?) {
		var range = text.endIndex..<text.endIndex
		if case .selection(let chosen)? = selection?.indices, chosen.lowerBound >= text.startIndex, chosen.upperBound <= text.endIndex {
			range = chosen
		}
		let start = text.distance(from: text.startIndex, to: range.lowerBound)
		text.replaceSubrange(range, with: code)
		let cursor = text.index(text.startIndex, offsetBy: start + code.count)
		selection = TextSelection(insertionPoint: cursor)
	}
}
