// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import MyrioramaCore
import SwiftUI

/// The inspector of a presentation: Style of the selected objects, Chart
/// of a selected chart, Page (grid and pages) and Notes.
struct PresentationInspector: View {
	enum Page: Hashable {
		case style
		case chart
		case presentation
		case notes

		var title: LocalizedStringResource {
			switch self {
			case .style: Strings.inspectorStyle
			case .chart: Strings.inspectorChart
			case .presentation: Strings.inspectorPresentation
			case .notes: Strings.inspectorNotes
			}
		}
	}

	let session: WorksheetSession
	@State private var page = Page.style

	var body: some View {
		VStack(spacing: 0) {
			Text(verbatim: session.selectionName)
				.font(.headline)
				.lineLimit(1)
				.truncationMode(.middle)
				.frame(maxWidth: .infinity, alignment: .leading)
				.padding([.horizontal, .top], 8)
				.accessibilityAddTraits(.isHeader)
				.accessibilityIdentifier("inspector.title")
			Picker(selection: $page) {
				ForEach([Page.style, .chart, .presentation, .notes], id: \.self) { page in
					Text(page.title)
						.tag(page)
				}
			} label: {
				Text(Strings.inspectorPages)
			}
			.pickerStyle(.segmented)
			.labelsHidden()
			.padding(8)
			.accessibilityIdentifier("inspector.page")
			Form {
				switch page {
				case .style:
					ObjectStylePage(presentation: session.presentation)
				case .chart:
					ChartSettingsPage(session: session)
				case .presentation:
					PresentationSettingsPage(presentation: session.presentation)
				case .notes:
					PresentationNotesPage(presentation: session.presentation)
				}
			}
			.formStyle(.grouped)
		}
		.modifier(InspectorWidth())
	}
}

/// Position, size and look of the selected objects; the first selected
/// shows its values, changes go to all.
struct ObjectStylePage: View {
	let presentation: PresentationSession
	@AppStorage(SettingsKey.customColors) private var customColors = CustomColors.defaultValue
	@State private var sizeDraft = 12.0
	@FocusState private var sizeFocused: Bool

	var body: some View {
		let source = presentation.styleSource
		let style = source?.style ?? .shape()
		let frame = presentation.selectedObjects.first?.frame ?? PageRect(x: 0, y: 0, width: 0, height: 0)
		let enabled = presentation.hasSelection
		let isLine = source?.endPoints != nil
		let isText = source?.isText == true
		Section {
			frameField(Strings.objectX, "objectStyle.x", frame.x) { var rect = frame; rect.x = $0; return rect }
			frameField(Strings.objectY, "objectStyle.y", frame.y) { var rect = frame; rect.y = $0; return rect }
			frameField(Strings.objectWidth, "objectStyle.width", frame.width) { var rect = frame; rect.width = $0; return rect }
			frameField(Strings.objectHeight, "objectStyle.height", frame.height) { var rect = frame; rect.height = $0; return rect }
		} header: {
			Text(Strings.positionAndSize)
		}
		.disabled(!enabled)
		Section {
			Picker(selection: Binding { style.line.style } set: { value in presentation.setStyle { $0.line.style = value } }) {
				ForEach(LineStyle.allCases, id: \.self) { style in
					Text(style.title)
						.tag(style)
				}
			} label: {
				Text(Strings.lineStyleLabel)
			}
			.accessibilityIdentifier("objectStyle.lineStyle")
			ColorField(title: Strings.lineColor, identifier: "objectStyle.lineColor", palette: customColors.colors, automatic: Strings.blackColor,
				value: { style.line.color },
				set: { color in presentation.setStyle { $0.line.color = color } })
			Picker(selection: Binding { style.arrows } set: { value in presentation.setStyle { $0.arrows = value } }) {
				ForEach(ArrowPlacement.allCases, id: \.self) { arrows in
					Text(Strings.arrows(arrows))
						.tag(arrows)
				}
			} label: {
				Text(Strings.arrowsLabel)
			}
			.disabled(!isLine)
			.accessibilityIdentifier("objectStyle.arrows")
		} header: {
			Text(Strings.lines)
		}
		.disabled(!enabled)
		Section {
			ColorField(title: Strings.fillColor, identifier: "objectStyle.fillColor", palette: customColors.colors, automatic: Strings.noFill,
				value: { if case .color(let color) = style.fill { color } else { nil } },
				set: { color in presentation.setStyle { $0.fill = color.map(Fill.color) ?? Fill.none } })
		} header: {
			Text(Strings.colors)
		}
		.disabled(!enabled || isLine)
		Section {
			Picker(selection: Binding { style.shadow } set: { value in presentation.setStyle { $0.shadow = value } }) {
				ForEach(ObjectShadow.allCases, id: \.self) { shadow in
					Text(Strings.shadow(shadow))
						.tag(shadow)
				}
			} label: {
				Text(Strings.shadowLabel)
			}
			.accessibilityIdentifier("objectStyle.shadow")
		}
		.disabled(!enabled)
		Section {
			Picker(selection: Binding { style.font.family } set: { value in presentation.setStyle { $0.font = FontSpec(family: value, size: $0.font.size) } }) {
				Text(Strings.systemFont)
					.tag("")
				Divider()
				ForEach(FontFamilies.installed, id: \.self) { family in
					Text(verbatim: family)
						.tag(family)
				}
			} label: {
				Text(Strings.fontFamily)
			}
			.accessibilityIdentifier("objectStyle.fontFamily")
			LabeledContent {
				HStack(spacing: 4) {
					// The typed size applies when it is committed: applying each
					// keystroke would clamp "1" of "18" to the smallest size.
					TextField(value: $sizeDraft, format: .number) {
						Text(Strings.fontSize)
					}
					.labelsHidden()
					.frame(width: 48)
					.multilineTextAlignment(.trailing)
					.focused($sizeFocused)
					.onSubmit {
						setFontSize(sizeDraft)
					}
					.onChange(of: sizeFocused) { _, focused in
						if !focused, sizeDraft != style.font.size {
							setFontSize(sizeDraft)
						}
					}
					.onChange(of: style.font.size, initial: true) { _, size in
						sizeDraft = size
					}
					.accessibilityIdentifier("objectStyle.fontSize")
					Stepper(value: Binding { style.font.size } set: { setFontSize($0) }, in: FontSpec.sizeRange) {
						Text(Strings.fontSize)
					}
					.labelsHidden()
				}
			} label: {
				Text(Strings.fontSize)
			}
			HStack {
				ForEach(Emphasis.allCases, id: \.self) { emphasis in
					Toggle(isOn: Binding { style[keyPath: emphasis.objectKeyPath] } set: { on in presentation.setStyle { $0[keyPath: emphasis.objectKeyPath] = on } }) {
						EmphasisLabel(emphasis: emphasis)
					}
					.toggleStyle(.button)
					.accessibilityIdentifier("objectStyle.\(emphasis)")
				}
			}
			ColorField(title: Strings.textColor, identifier: "objectStyle.textColor", palette: customColors.colors, automatic: Strings.blackColor,
				value: { style.textColor },
				set: { color in presentation.setStyle { $0.textColor = color } })
			Picker(selection: Binding { style.alignment == .smart ? .left : style.alignment } set: { value in presentation.setStyle { $0.alignment = value } }) {
				ForEach([CellAlignment.left, .center, .right], id: \.self) { alignment in
					Text(alignment.title)
						.tag(alignment)
				}
			} label: {
				Text(Strings.alignmentMenu)
			}
			.pickerStyle(.segmented)
			.accessibilityIdentifier("objectStyle.alignment")
		} header: {
			Text(Strings.textLabel)
		}
		.disabled(!enabled || !isText)
	}

	private func setFontSize(_ size: Double) {
		presentation.setStyle { $0.font = FontSpec(family: $0.font.family, size: size) }
	}

	private func frameField(_ title: LocalizedStringResource, _ identifier: String, _ value: Double, _ make: @escaping (Double) -> PageRect) -> some View {
		TextField(value: Binding { value } set: { presentation.setFrame(make($0)) }, format: .number.precision(.fractionLength(0...1))) {
			Text(title)
		}
		.multilineTextAlignment(.trailing)
		.accessibilityIdentifier(identifier)
	}
}

/// Grid and pages of the presentation shown.
struct PresentationSettingsPage: View {
	let presentation: PresentationSession

	var body: some View {
		let settings = presentation.settings
		Section {
			TextField(value: binding(\.gridWidth), format: .number) {
				Text(Strings.gridWidth)
			}
			.multilineTextAlignment(.trailing)
			.accessibilityIdentifier("presentation.gridWidth")
			TextField(value: binding(\.gridHeight), format: .number) {
				Text(Strings.gridHeight)
			}
			.multilineTextAlignment(.trailing)
			.accessibilityIdentifier("presentation.gridHeight")
			Toggle(isOn: binding(\.showGrid)) {
				Text(Strings.showGrid)
			}
			.accessibilityIdentifier("presentation.showGrid")
			Toggle(isOn: binding(\.alignToGrid)) {
				Text(Strings.alignObjectsToGrid)
			}
			.accessibilityIdentifier("presentation.alignToGrid")
		} header: {
			Text(Strings.gridSection)
		}
		Section {
			Stepper(value: binding(\.horizontalPages), in: PresentationSettings.pageRange) {
				LabeledContent {
					Text(verbatim: settings.horizontalPages.formatted())
				} label: {
					Text(Strings.horizontalPages)
				}
			}
			.accessibilityIdentifier("presentation.horizontalPages")
			Stepper(value: binding(\.verticalPages), in: PresentationSettings.pageRange) {
				LabeledContent {
					Text(verbatim: settings.verticalPages.formatted())
				} label: {
					Text(Strings.verticalPages)
				}
			}
			.accessibilityIdentifier("presentation.verticalPages")
			Toggle(isOn: binding(\.showPageBreaks)) {
				Text(Strings.showPageBreaks)
			}
			.accessibilityIdentifier("presentation.showPageBreaks")
		} header: {
			Text(Strings.pagesSection)
		}
	}

	private func binding<Value>(_ field: WritableKeyPath<PresentationSettings, Value>) -> Binding<Value> {
		Binding {
			presentation.settings[keyPath: field]
		} set: { value in
			var settings = presentation.settings
			settings[keyPath: field] = value
			presentation.setSettings(settings)
		}
	}
}

/// The note of the presentation shown, stored when the field loses the
/// keyboard, as for views.
struct PresentationNotesPage: View {
	let presentation: PresentationSession
	@State private var draft = ""
	@FocusState private var focused: Bool

	var body: some View {
		Section {
			TextEditor(text: $draft)
				.focused($focused)
				.frame(minHeight: 160)
				.font(.body)
				.accessibilityLabel(Text(Strings.inspectorNotes))
				.accessibilityIdentifier("inspector.notes")
				.onChange(of: draft) { _, text in
					if text.count > ViewLimits.noteLength {
						draft = String(text.prefix(ViewLimits.noteLength))
					}
				}
		} header: {
			Text(verbatim: presentation.presentation?.name ?? "")
		}
		.onAppear {
			draft = presentation.presentation?.note ?? ""
		}
		// The draft belongs to the presentation it was typed for.
		.onChange(of: presentation.presentationID) { previous, _ in
			if let previous {
				presentation.setNote(draft, of: previous)
			}
			draft = presentation.presentation?.note ?? ""
		}
		.onChange(of: presentation.presentation?.note) {
			if !focused {
				draft = presentation.presentation?.note ?? ""
			}
		}
		.onChange(of: focused) { _, isFocused in
			if !isFocused {
				presentation.setNote(draft)
			}
		}
		.onDisappear {
			presentation.setNote(draft)
		}
	}
}
