// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import MyrioramaCore
import MyrioramaDrawing
import SwiftUI
#if os(macOS)
import AppKit
#endif

// MARK: - Names of style values

extension CellAlignment {
	var title: LocalizedStringResource {
		switch self {
		case .smart: Strings.alignSmart
		case .left: Strings.alignLeft
		case .center: Strings.alignCenter
		case .right: Strings.alignRight
		}
	}
}

extension LineStyle {
	var title: LocalizedStringResource {
		Strings.lineStyle(self)
	}
}

extension LineScope {
	var title: LocalizedStringResource {
		Strings.lineScope(self)
	}
}

extension NumberFormat.RegionStyle {
	var title: LocalizedStringResource {
		Strings.regionFormat(self)
	}
}

extension NumberFormat {
	/// How the status bar names a format.
	var title: Text {
		switch self {
		case .general:
			Text(Strings.formatGeneral)
		case .number(let options):
			if options.scientific {
				Text(Strings.scientific)
			} else if options.percent {
				Text(Strings.percent)
			} else if options.currency {
				Text(Strings.currency)
			} else {
				Text(Strings.formatNumber)
			}
		case .code(let code):
			Text(verbatim: code)
		case .region(let style):
			Text(style.title)
		}
	}
}

/// Font families offered: the system font first, then those installed.
enum FontFamilies {
	static let sizes: [Double] = [9, 10, 11, 12, 13, 14, 18, 24, 36]

	@MainActor static var installed: [String] {
		#if os(macOS)
		NSFontManager.shared.availableFontFamilies
		#else
		UIFont.familyNames.sorted()
		#endif
	}

	/// Families of fixed width, for formulas. Made once: it opens a font of
	/// every face.
	@MainActor static let monospaced: [String] = {
		#if os(macOS)
		let names = NSFontManager.shared.availableFontNames(with: .fixedPitchFontMask) ?? []
		return Set(names.compactMap { NSFont(name: $0, size: 12)?.familyName }).sorted()
		#else
		return UIFont.familyNames.filter { family in
			UIFont.fontNames(forFamilyName: family).contains { name in
				UIFont(name: name, size: 12)?.fontDescriptor.symbolicTraits.contains(.traitMonoSpace) == true
			}
		}
		.sorted()
		#endif
	}()
}

// MARK: - Menus

/// Items of `Format > Number Format`, the status bar's format menu and the
/// toolbar's.
struct NumberFormatMenuItems: View {
	let session: WorksheetSession
	/// Runs before a format is set: the cells' context menu selects the
	/// cell under the pointer. `false` when there is nothing to format.
	var prepare: () -> Bool = { true }

	private func apply(_ format: NumberFormat) {
		if prepare() {
			session.setNumberFormat(format)
		}
	}

	var body: some View {
		let format = session.shownStyle?.format ?? .general
		let options: NumberOptions = if case .number(let options) = format { options } else { NumberOptions() }
		Button {
			apply(.general)
		} label: {
			Text(Strings.formatGeneral)
		}
		Button {
			apply(.number(options))
		} label: {
			Text(Strings.formatNumber)
		}
		// Choosing an option of a General cell makes it a Number cell.
		Menu {
			ForEach(NumberOptions.placesRange, id: \.self) { places in
				Button {
					var changed = options
					changed.places = places
					apply(.number(changed))
				} label: {
					Text(verbatim: places.formatted())
				}
			}
		} label: {
			Text(Strings.decimalPlaces)
		}
		optionToggle(Strings.currency, options: options, \.currency)
		optionToggle(Strings.thousandsSeparator, options: options, \.thousands, enabled: !options.scientific)
		optionToggle(Strings.negativeInParentheses, options: options, \.parentheses)
		optionToggle(Strings.scientific, options: options, \.scientific)
		optionToggle(Strings.percent, options: options, \.percent)
		Divider()
		Menu {
			ForEach(NumberFormat.builtInDateTimeCodes + session.customFormats.filter { (try? FormatCode($0))?.isDateTime == true }, id: \.self) { code in
				Button {
					apply(.code(code))
				} label: {
					Text(verbatim: code)
				}
			}
			Divider()
			ForEach(NumberFormat.RegionStyle.allCases, id: \.self) { style in
				Button {
					apply(.region(style))
				} label: {
					Text(style.title)
				}
			}
			Divider()
			editFormatsButton
		} label: {
			Text(Strings.formatDateTime)
		}
		Menu {
			ForEach(NumberFormat.builtInCustomCodes + session.customFormats.filter { (try? FormatCode($0))?.isDateTime == false }, id: \.self) { code in
				Button {
					apply(.code(code))
				} label: {
					Text(verbatim: code)
				}
			}
			Divider()
			editFormatsButton
		} label: {
			Text(Strings.formatCustom)
		}
	}

	private var editFormatsButton: some View {
		Button {
			session.editFormatsRequested = true
		} label: {
			Text(Strings.editFormats)
		}
	}

	private func optionToggle(_ title: LocalizedStringResource, options: NumberOptions, _ keyPath: WritableKeyPath<NumberOptions, Bool>, enabled: Bool = true) -> some View {
		Toggle(isOn: Binding {
			options[keyPath: keyPath]
		} set: { on in
			var changed = options
			changed[keyPath: keyPath] = on
			// Scientific, percent and currency exclude each other.
			if on {
				for other in [\NumberOptions.scientific, \.percent, \.currency] where other != keyPath {
					changed[keyPath: other] = false
				}
			}
			apply(.number(changed))
		}) {
			Text(title)
		}
		.disabled(!enabled)
	}
}

/// Items of the font menus: families, sizes and the font panel.
struct FontMenuItems: View {
	let session: WorksheetSession

	var body: some View {
		Button {
			FontPanel.show(for: session)
		} label: {
			Text(Strings.showFonts)
		}
		.keyboardShortcut("t", modifiers: .command)
		Divider()
		Menu {
			Button {
				session.setFont(family: "")
			} label: {
				Text(Strings.systemFont)
			}
			Divider()
			ForEach(FontFamilies.installed, id: \.self) { family in
				Button {
					session.setFont(family: family)
				} label: {
					Text(verbatim: family)
				}
			}
		} label: {
			Text(Strings.fontFamily)
		}
		Menu {
			ForEach(FontFamilies.sizes, id: \.self) { size in
				Button {
					session.setFont(size: size)
				} label: {
					Text(verbatim: size.formatted())
				}
			}
		} label: {
			Text(Strings.fontSize)
		}
	}
}

/// The status bar's font and format of the selection.
struct StatusStyleMenus: View {
	let session: WorksheetSession

	var body: some View {
		let style = session.shownStyle
		Menu {
			FontMenuItems(session: session)
		} label: {
			Text(Strings.fontDescription(fontName(style), (style?.fontSize ?? 12).formatted()))
		}
		.menuStyle(.borderlessButton)
		.fixedSize()
		.disabled(!session.canStyle)
		.accessibilityLabel(Text(Strings.selectionFont))
		.accessibilityIdentifier("status.font")
		Menu {
			NumberFormatMenuItems(session: session)
		} label: {
			(style?.format ?? .general).title
		}
		.menuStyle(.borderlessButton)
		.fixedSize()
		.disabled(!session.canStyle)
		.accessibilityLabel(Text(Strings.selectionFormat))
		.accessibilityIdentifier("status.format")
	}

	private func fontName(_ style: Style?) -> String {
		let family = style?.fontFamily ?? ""
		return family.isEmpty ? String(localized: Strings.systemFont) : family
	}
}

/// `Format`: emphasis, font, number format and alignment.
struct FormatCommands: Commands {
	@FocusedValue(\.worksheetSession) private var session

	var body: some Commands {
		CommandMenu(Text(Strings.formatMenu)) {
			emphasis(.bold, Strings.bold, key: "b")
			emphasis(.italic, Strings.italic, key: "i")
			emphasis(.underline, Strings.underline, key: "u")
			emphasis(.strikethrough, Strings.strikethrough, key: nil)
			Divider()
			Menu {
				if let session {
					FontMenuItems(session: session)
				}
			} label: {
				Text(Strings.fontMenu)
			}
			.disabled(session?.canStyle != true)
			Menu {
				if let session {
					NumberFormatMenuItems(session: session)
				}
			} label: {
				Text(Strings.numberFormatMenu)
			}
			.disabled(session?.canStyle != true)
			Menu {
				ForEach(CellAlignment.allCases, id: \.self) { alignment in
					Button {
						session?.setAlignment(alignment)
					} label: {
						Text(alignment.title)
					}
				}
			} label: {
				Text(Strings.alignmentMenu)
			}
			.disabled(session?.canStyle != true)
		}
	}

	@ViewBuilder
	private func emphasis(_ emphasis: Emphasis, _ title: LocalizedStringResource, key: KeyEquivalent?) -> some View {
		// In a presentation the emphasis of the selected text blocks.
		let toggle = Toggle(isOn: Binding {
			if let session, session.showsPresentation {
				return session.presentation.textStyleSource?.style[keyPath: emphasis.objectKeyPath] == true
			}
			return session?.isOn(emphasis) == true
		} set: { on in
			if let session, session.showsPresentation {
				session.presentation.setTextStyle { $0[keyPath: emphasis.objectKeyPath] = on }
			} else {
				session?.toggle(emphasis)
			}
		}) {
			Text(title)
		}
		.disabled(session?.canStyle != true && session?.presentation.textStyleSource == nil)
		if let key {
			toggle.keyboardShortcut(key, modifiers: .command)
		} else {
			toggle
		}
	}
}

/// The system font panel; its choice goes to the selection of the window
/// that opened it.
@MainActor
enum FontPanel {
	#if os(macOS)
	private final class Receiver: NSObject {
		weak var session: WorksheetSession?

		@objc func changeFont(_ sender: Any?) {
			guard let manager = sender as? NSFontManager, let session else {
				return
			}
			let current = NSFont.systemFont(ofSize: CGFloat(session.shownStyle?.fontSize ?? 12))
			let font = manager.convert(current)
			let family = font.familyName == NSFont.systemFont(ofSize: 12).familyName ? "" : font.familyName ?? ""
			session.setFont(family: family, size: Double(font.pointSize))
		}
	}

	private static let receiver = Receiver()
	#endif

	static func show(for session: WorksheetSession) {
		#if os(macOS)
		receiver.session = session
		let manager = NSFontManager.shared
		manager.target = receiver
		manager.action = #selector(Receiver.changeFont(_:))
		let style = session.shownStyle
		let size = CGFloat(style?.fontSize ?? 12)
		let family = style?.fontFamily ?? ""
		let font = family.isEmpty ? NSFont.systemFont(ofSize: size) : NSFont(name: family, size: size) ?? NSFont.systemFont(ofSize: size)
		manager.setSelectedFont(font, isMultiple: false)
		manager.orderFrontFontPanel(nil)
		#endif
	}
}

// MARK: - Inspector

/// Style of the selection: format, font, emphasis, colors, pattern, lines
/// and alignment.
struct StylePage: View {
	let session: WorksheetSession
	@AppStorage(SettingsKey.customColors) private var customColors = CustomColors.defaultValue
	@State private var lineScope = LineScope.selectedItem
	@State private var sizeDraft = 12.0
	@FocusState private var sizeFocused: Bool

	var body: some View {
		let style = session.shownStyle ?? Style.defaults(font: .standard)
		let enabled = session.canStyle
		Section {
			Menu {
				NumberFormatMenuItems(session: session)
			} label: {
				(style.format ?? .general).title
			}
			.accessibilityLabel(Text(Strings.numberFormatMenu))
			.accessibilityIdentifier("style.format")
		} header: {
			Text(Strings.styleFormat)
		}
		.disabled(!enabled)
		Section {
			Picker(selection: Binding { style.fontFamily ?? "" } set: { session.setFont(family: $0) }) {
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
			.accessibilityIdentifier("style.fontFamily")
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
						session.setFont(size: sizeDraft)
					}
					.onChange(of: sizeFocused) { _, focused in
						if !focused, sizeDraft != (style.fontSize ?? 12) {
							session.setFont(size: sizeDraft)
						}
					}
					.onChange(of: style.fontSize, initial: true) { _, size in
						sizeDraft = size ?? 12
					}
					.accessibilityIdentifier("style.fontSize")
					Stepper(value: Binding { style.fontSize ?? 12 } set: { session.setFont(size: $0) }, in: FontSpec.sizeRange) {
						Text(Strings.fontSize)
					}
					.labelsHidden()
				}
			} label: {
				Text(Strings.fontSize)
			}
			HStack {
				ForEach(Emphasis.allCases, id: \.self) { emphasis in
					Toggle(isOn: Binding { style[keyPath: emphasis.keyPath] == true } set: { _ in session.toggle(emphasis) }) {
						EmphasisLabel(emphasis: emphasis)
					}
					.toggleStyle(.button)
					.accessibilityIdentifier("style.\(emphasis)")
				}
			}
		} header: {
			Text(Strings.fontMenu)
		}
		.disabled(!enabled)
		Section {
			ColorField(title: Strings.textColor, identifier: "style.textColor", palette: customColors.colors, automatic: Strings.automaticColor,
				value: { if case .color(let color)? = style.textColor { color } else { nil } },
				set: { session.setTextColor($0.map(TextColor.color) ?? .automatic) })
			ColorField(title: Strings.fillColor, identifier: "style.fillColor", palette: customColors.colors, automatic: Strings.noFill,
				value: { if case .color(let color)? = style.fillColor { color } else { nil } },
				set: { session.setFill($0.map(Fill.color) ?? Fill.none) })
		} header: {
			Text(Strings.colors)
		}
		.disabled(!enabled)
		Section {
			let scopes = session.lineScopes
			let scope = scopes.contains(lineScope) ? lineScope : scopes[0]
			let line = session.line(for: scope)
			Picker(selection: Binding { scope } set: { lineScope = $0 }) {
				ForEach(scopes, id: \.self) { scope in
					Text(scope.title)
						.tag(scope)
				}
			} label: {
				Text(Strings.lineScopeLabel)
			}
			.accessibilityIdentifier("style.lineScope")
			Picker(selection: Binding { line.style } set: { session.setLine(LineSpec(style: $0, color: line.color), scope: scope) }) {
				ForEach(LineStyle.allCases, id: \.self) { style in
					Text(style.title)
						.tag(style)
				}
			} label: {
				Text(Strings.lineStyleLabel)
			}
			.accessibilityIdentifier("style.lineStyle")
			ColorField(title: Strings.lineColor, identifier: "style.lineColor", palette: customColors.colors, automatic: Strings.automaticColor,
				value: { line.color },
				set: { session.setLine(LineSpec(style: line.style == .none ? .thin : line.style, color: $0), scope: scope) })
		} header: {
			Text(Strings.lines)
		}
		.disabled(!enabled)
		Section {
			Picker(selection: Binding { style.alignment ?? .smart } set: { session.setAlignment($0) }) {
				ForEach(CellAlignment.allCases, id: \.self) { alignment in
					Text(alignment.title)
						.tag(alignment)
				}
			} label: {
				Text(Strings.alignmentMenu)
			}
			.pickerStyle(.segmented)
			// The section header names it already.
			.labelsHidden()
			.accessibilityIdentifier("style.alignment")
		} header: {
			Text(Strings.alignmentMenu)
		}
		.disabled(!enabled)
	}
}

/// A color: automatic (or none), one of the palette, or any from the
/// system color picker.
struct ColorField: View {
	let title: LocalizedStringResource
	let identifier: String
	let palette: [StyleColor]
	let automatic: LocalizedStringResource
	let value: () -> StyleColor?
	let set: (StyleColor?) -> Void

	var body: some View {
		LabeledContent {
			HStack(spacing: 4) {
				Button {
					set(nil)
				} label: {
					Text(automatic)
				}
				.buttonStyle(.borderless)
				.font(.caption)
				.accessibilityAddTraits(value() == nil ? .isSelected : [])
				ForEach(Array(palette.enumerated()), id: \.offset) { index, color in
					Button {
						set(color)
					} label: {
						RoundedRectangle(cornerRadius: 2)
							.fill(StyleDrawing.color(color))
							.stroke(value() == color ? Color.accentColor : Color.secondary, lineWidth: value() == color ? 2 : 0.5)
							.frame(width: 14, height: 14)
					}
					.buttonStyle(.plain)
					.accessibilityLabel(Text(Strings.customColor(index + 1)))
					.accessibilityAddTraits(value() == color ? .isSelected : [])
				}
				ColorPicker(selection: Binding {
					value().map(StyleDrawing.color) ?? .clear
				} set: { color in
					set(StyleColor(color))
				}, supportsOpacity: false) {
					Text(title)
				}
				.labelsHidden()
			}
		} label: {
			Text(title)
		}
		.accessibilityElement(children: .contain)
		.accessibilityLabel(Text(title))
		.accessibilityValue(value().map { Text(verbatim: $0.description) } ?? Text(automatic))
		.accessibilityIdentifier(identifier)
	}
}

extension StyleColor {
	/// The sRGB components of a color, rounded to whole steps.
	init?(_ color: Color) {
		let resolved = color.resolve(in: EnvironmentValues())
		func component(_ value: Float) -> UInt8 {
			UInt8(max(0, min(255, (Double(value) * 255).rounded())))
		}
		self.init(red: component(resolved.red), green: component(resolved.green), blue: component(resolved.blue))
	}
}

/// The 8 colors of the user's own palette, kept in the settings as text.
struct CustomColors: RawRepresentable {
	static let defaultValue = CustomColors(colors: [
		"#FFFFFF", "#E0E0E0", "#A0A0A0", "#FFF5B0", "#CDEFC4", "#C8DDF7", "#F8D0E0", "#FDDCB5",
	].compactMap(StyleColor.init(hex:)))

	var colors: [StyleColor]

	init(colors: [StyleColor]) {
		self.colors = colors
	}

	init?(rawValue: String) {
		let colors = rawValue.split(separator: " ").compactMap { StyleColor(hex: String($0)) }
		guard colors.count == 8 else {
			return nil
		}
		self.colors = colors
	}

	var rawValue: String {
		colors.map(\.description).joined(separator: " ")
	}
}

// MARK: - Edit Formats

/// `Edit Formats…`: the model's own format codes, with a preview of a new
/// one on the active cell's value.
struct EditFormatsSheet: View {
	let session: WorksheetSession
	@Environment(\.dismiss) private var dismiss
	@State private var formats: [String] = []
	@State private var selected: String?
	@State private var newCode = ""

	private var problem: LocalizedStringResource? {
		guard !newCode.isEmpty else {
			return nil
		}
		do {
			_ = try FormatCode(newCode)
		} catch {
			return Strings.formatError(error)
		}
		if formats.contains(newCode) || NumberFormat.isBuiltIn(code: newCode) {
			return Strings.formatInList
		}
		return nil
	}

	private var preview: String {
		guard let code = try? FormatCode(newCode) else {
			return ""
		}
		let value = session.formatPreviewValue ?? (code.isDateTime ? Self.now : 1234.5)
		return ValueFormatter(locale: session.locale).text(for: value, format: .code(newCode))
	}

	/// The date number of now, for previews of date formats.
	private static var now: Double {
		let parts = Calendar(identifier: .gregorian).dateComponents([.year, .month, .day, .hour, .minute, .second], from: Date())
		let day = DateSerial.serial(year: parts.year ?? 2000, month: parts.month ?? 1, day: parts.day ?? 1) ?? 1
		let hours: Int = parts.hour ?? 0
		let minutes: Int = parts.minute ?? 0
		let seconds: Int = hours * 3600 + minutes * 60 + (parts.second ?? 0)
		return Double(day) + Double(seconds) / 86400
	}

	private func add() {
		guard !newCode.isEmpty, problem == nil else {
			return
		}
		formats.append(newCode)
		selected = newCode
		newCode = ""
	}

	var body: some View {
		VStack(alignment: .leading, spacing: 12) {
			Text(Strings.formatsTitle)
				.font(.headline)
				.accessibilityAddTraits(.isHeader)
			List(selection: $selected) {
				ForEach(NumberFormat.builtInDateTimeCodes + NumberFormat.builtInCustomCodes, id: \.self) { code in
					Text(verbatim: code)
						.foregroundStyle(.secondary)
				}
				ForEach(formats, id: \.self) { code in
					Text(verbatim: code)
						.tag(code)
				}
			}
			.frame(height: 200)
			.accessibilityLabel(Text(Strings.formatsTitle))
			.accessibilityIdentifier("formats.list")
			TextField(text: $newCode) {
				Text(Strings.newFormat)
			}
			.autocorrectionDisabled()
			.onSubmit(add)
			.onChange(of: newCode) {
				if let problem {
					AccessibilityNotification.Announcement(AttributedString(localized: problem)).post()
				}
			}
			.accessibilityIdentifier("formats.new")
			if let problem {
				Text(problem)
					.font(.caption)
					.foregroundStyle(.red)
					.accessibilityIdentifier("formats.problem")
			} else if !newCode.isEmpty {
				Text(Strings.formatPreview(preview))
					.font(.caption)
					.foregroundStyle(.secondary)
					.accessibilityIdentifier("formats.preview")
			}
			HStack {
				Button(action: add) {
					Text(Strings.addFormat)
				}
				.disabled(newCode.isEmpty || problem != nil)
				.accessibilityIdentifier("formats.add")
				Button {
					if let selected {
						formats.removeAll { $0 == selected }
					}
					selected = nil
				} label: {
					Text(Strings.deleteFormat)
				}
				.disabled(selected.map { !formats.contains($0) } ?? true)
				.accessibilityIdentifier("formats.delete")
				Spacer()
				Button {
					// A valid code typed but not added goes in as well.
					add()
					session.setCustomFormats(formats)
					dismiss()
				} label: {
					Text(Strings.done)
				}
				.keyboardShortcut(.defaultAction)
				.accessibilityIdentifier("formats.done")
			}
		}
		.padding(20)
		.frame(width: 380)
		.onAppear {
			formats = session.customFormats
		}
	}
}

/// The button of an emphasis: the letter drawn in it, named in words for
/// VoiceOver and in the tooltip.
struct EmphasisLabel: View {
	let emphasis: Emphasis

	var body: some View {
		Label {
			Text(Strings.emphasis(emphasis))
		} icon: {
			Image(systemName: emphasis.symbol)
		}
		.labelStyle(.iconOnly)
		.help(Text(Strings.emphasis(emphasis)))
	}
}
