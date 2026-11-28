// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import MyrioramaCore
import MyrioramaDrawing
import SwiftUI

/// Text field over the cell or item name being typed into.
struct CellEditor: View {
	@Bindable var session: WorksheetSession
	@FocusState private var focused: Bool
	@State private var textSelection: TextSelection?

	private var text: Binding<String> {
		Binding(
			get: { session.editor?.text ?? "" },
			set: { session.editor?.text = $0 }
		)
	}

	private var label: LocalizedStringResource {
		switch session.editor?.target {
		case .item, .group:
			Strings.nameEditor
		case .category:
			Strings.categoryNameEditor
		case .cell, nil:
			Strings.cellEditor
		}
	}

	/// The font of the cell or name being edited, so the text keeps its size
	/// and emphasis while typed.
	private var font: Font {
		session.editorStyle.map { StyleDrawing.font($0.style, fallback: $0.fallback) } ?? GridMetrics.font
	}

	var body: some View {
		TextField(text: text, selection: $textSelection) {
			Text(label)
		}
		.textFieldStyle(.plain)
		.autocorrectionDisabled()
		.font(font)
		.padding(.horizontal, GridMetrics.textMargin)
		.frame(maxHeight: .infinity)
		.background(.background)
		.border(GridStyle.accentLine, width: 2)
		.focused($focused)
		.accessibilityLabel(Text(label))
		.accessibilityIdentifier("editor")
		.onAppear {
			applySelection()
			focused = true
		}
		.onChange(of: session.editor?.generation) {
			applySelection()
			focused = true
		}
		.onChange(of: focused, initial: true) { _, focused in
			guard focused else {
				session.editorFieldFocused = false
				return
			}
			// A field taking the keyboard selects all its text, and a key
			// typed then would replace it. The editor's own selection goes
			// back first; until then the grid keeps passing the keys.
			textSelection = nil
			Task { @MainActor in
				guard self.focused else {
					return
				}
				applySelection()
				session.editorFieldFocused = true
			}
		}
		.onDisappear {
			session.editorFieldFocused = false
		}
		.onSubmit {
			session.commitEditing()
		}
		.onKeyPress(.escape) {
			session.cancelEditing()
			return .handled
		}
		.onKeyPress(keys: [.tab, .upArrow, .downArrow, .leftArrow, .rightArrow], phases: .down) { press in
			// In edit mode arrows move the insertion point; after typing over
			// the selection they finish the entry and move, as Tab always does.
			guard session.editor?.replacing == true || press.key == .tab else {
				return .ignored
			}
			let shift = press.modifiers.contains(.shift)
			let direction: MoveDirection = switch press.key {
			case .upArrow: .up
			case .downArrow: .down
			case .leftArrow: .left
			case .tab: shift ? .left : .right
			default: .right
			}
			session.commitEditing(thenMove: direction)
			return .handled
		}
	}

	private func applySelection() {
		let current = session.editor?.text ?? ""
		if session.editor?.selectsAll == true {
			textSelection = TextSelection(range: current.startIndex..<current.endIndex)
		} else {
			textSelection = TextSelection(insertionPoint: current.endIndex)
		}
	}
}
