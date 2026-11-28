// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import MyrioramaCore
import MyrioramaDrawing
import SwiftUI
#if os(macOS)
import AppKit
#endif

/// Keys of the program's settings in the user defaults.
nonisolated enum SettingsKey {
	static let appearance = "appearance"
	static let showWorksheetGrid = "showWorksheetGrid"
	static let automaticGroupSummary = "automaticGroupSummary"
	static let overlapInfoForNewModels = "overlapInfoForNewModels"
	static let autoFormatCells = "autoFormatCells"
	static let replicateStyles = "replicateStyles"
	static let defaultFontFamily = "defaultFontFamily"
	static let defaultFontSize = "defaultFontSize"
	static let monospaceFontFamily = "monospaceFontFamily"
	static let monospaceFontSize = "monospaceFontSize"
	static let units = "units"
	static let sortNumbers = "sortNumbers"
	static let customColors = "customColors"
	/// `#RRGGBB` of the marking color; empty for the default.
	static let markColor = "markColor"
	// Choices remembered by the `Import Text` and `Export Text` sheets.
	static let importDelimiter = "importDelimiter"
	static let importOtherDelimiter = "importOtherDelimiter"
	static let exportDelimiter = "exportDelimiter"
	static let exportOtherDelimiter = "exportOtherDelimiter"
	static let exportItemNames = "exportItemNames"
	static let exportFormattedValues = "exportFormattedValues"
	static let exportViewSeparator = "exportViewSeparator"

	/// Every key of the General tab, which `Restore Defaults` resets.
	static let general = [
		appearance, showWorksheetGrid, autoFormatCells, replicateStyles, defaultFontFamily, defaultFontSize,
		monospaceFontFamily, monospaceFontSize,
		automaticGroupSummary, overlapInfoForNewModels, units, sortNumbers, customColors, markColor,
	]
}

/// Settings of the program that new models start from.
enum AppSettings {
	/// Read when a model is created, outside any view.
	nonisolated static func newModelSettings(in defaults: UserDefaults = .standard) -> ModelSettings {
		let overlapInfo = defaults.string(forKey: SettingsKey.overlapInfoForNewModels).flatMap(ModelSettings.OverlapInfo.init) ?? .on
		return ModelSettings(overlapInfo: overlapInfo)
	}

	/// The color of formula marking: the chosen one, or the default.
	static func markColor(_ setting: String) -> Color {
		StyleColor(hex: setting).map(StyleDrawing.color) ?? GridStyle.markColor
	}

	/// The size of both font settings until they are changed.
	nonisolated static let fontSize = 13.0

	/// The font new worksheets start with.
	nonisolated static func defaultFont(in defaults: UserDefaults = .standard) -> FontSpec {
		let size = defaults.object(forKey: SettingsKey.defaultFontSize) as? Double ?? fontSize
		return FontSpec(family: defaults.string(forKey: SettingsKey.defaultFontFamily) ?? "", size: size)
	}

	/// The font of formulas: a family of fixed width, or the system's
	/// monospaced design when the family is empty.
	static func monospaceFont(family: String, size: Double) -> Font {
		let size = CGFloat(min(max(size, FontSpec.sizeRange.lowerBound), FontSpec.sizeRange.upperBound))
		return family.isEmpty ? .system(size: size, design: .monospaced) : .custom(family, size: size)
	}
}

/// Where numbers go when items are sorted by name.
enum SortNumbers: String, CaseIterable, Identifiable {
	case first
	case last

	var id: Self {
		self
	}

	var title: LocalizedStringResource {
		self == .first ? Strings.sortFirst : Strings.sortLast
	}
}

extension Units: Identifiable {
	var id: Self {
		self
	}

	var title: LocalizedStringResource {
		Strings.unitName(self)
	}
}

extension ModelSettings.OverlapInfo: @retroactive Identifiable {
	public var id: Self {
		self
	}

	var title: LocalizedStringResource {
		switch self {
		case .off:
			Strings.overlapInfoOff
		case .on:
			Strings.overlapInfoOn
		case .audit:
			Strings.overlapInfoAudit
		}
	}
}

/// The summary every new group gets, or none.
enum AutomaticGroupSummary: String, CaseIterable, Identifiable {
	case off = "none"
	case total
	case average
	case minimum
	case maximum
	case count
	case standardDeviation
	case custom

	var id: Self {
		self
	}

	var kind: SummaryKind? {
		SummaryKind(rawValue: rawValue)
	}

	var title: LocalizedStringResource {
		kind.map(Strings.summaryKind) ?? Strings.summaryNone
	}

	/// The setting as stored; commands read it when they run.
	static func current(in defaults: UserDefaults) -> AutomaticGroupSummary {
		defaults.string(forKey: SettingsKey.automaticGroupSummary).flatMap(Self.init) ?? .off
	}
}

/// Light, dark or the system's appearance for the program's windows.
enum AppearanceSetting: String, CaseIterable, Identifiable {
	case system
	case light
	case dark

	var id: Self {
		self
	}

	var colorScheme: ColorScheme? {
		switch self {
		case .system:
			nil
		case .light:
			.light
		case .dark:
			.dark
		}
	}

	var title: LocalizedStringResource {
		switch self {
		case .system:
			Strings.appearanceSystem
		case .light:
			Strings.appearanceLight
		case .dark:
			Strings.appearanceDark
		}
	}
}

/// Applies the appearance chosen in Settings.
///
/// On macOS `preferredColorScheme(nil)` does not bring back the system
/// appearance in the parts of a window drawn by AppKit (toolbar, sidebar)
/// after a forced one, so the appearance is set for the whole application
/// instead; `nil` there means the system's.
struct AppearanceModifier: ViewModifier {
	@AppStorage(SettingsKey.appearance) private var appearance = AppearanceSetting.system

	func body(content: Content) -> some View {
		#if os(macOS)
		content
			.onAppear {
				NSApplication.shared.appearance = appearance.applicationAppearance
			}
			.onChange(of: appearance) { _, setting in
				NSApplication.shared.appearance = setting.applicationAppearance
			}
		#else
		content.preferredColorScheme(appearance.colorScheme)
		#endif
	}
}

#if os(macOS)
extension AppearanceSetting {
	var applicationAppearance: NSAppearance? {
		switch self {
		case .system:
			nil
		case .light:
			NSAppearance(named: .aqua)
		case .dark:
			NSAppearance(named: .darkAqua)
		}
	}
}
#endif

/// The Settings window.
struct SettingsView: View {
	@AppStorage(SettingsKey.appearance) private var appearance = AppearanceSetting.system
	@AppStorage(SettingsKey.showWorksheetGrid) private var showWorksheetGrid = false
	@AppStorage(SettingsKey.automaticGroupSummary) private var automaticGroupSummary = AutomaticGroupSummary.off
	@AppStorage(SettingsKey.overlapInfoForNewModels) private var overlapInfo = ModelSettings.OverlapInfo.on
	@AppStorage(SettingsKey.autoFormatCells) private var autoFormatCells = true
	@AppStorage(SettingsKey.replicateStyles) private var replicateStyles = true
	@AppStorage(SettingsKey.defaultFontFamily) private var defaultFontFamily = ""
	@AppStorage(SettingsKey.defaultFontSize) private var defaultFontSize = AppSettings.fontSize
	@AppStorage(SettingsKey.monospaceFontFamily) private var monospaceFontFamily = ""
	@AppStorage(SettingsKey.monospaceFontSize) private var monospaceFontSize = AppSettings.fontSize
	@AppStorage(SettingsKey.units) private var units = Units.regionDefault
	@AppStorage(SettingsKey.sortNumbers) private var sortNumbers = SortNumbers.first
	@AppStorage(SettingsKey.customColors) private var customColors = CustomColors.defaultValue
	@AppStorage(SettingsKey.markColor) private var markColor = ""

	/// A font setting: the family (the system's first) and the size.
	private func fontRow(
		_ title: LocalizedStringResource, family: Binding<String>, size: Binding<Double>,
		system: LocalizedStringResource, families: [String], identifier: String
	) -> some View {
		LabeledContent {
			HStack {
				Picker(selection: family) {
					Text(system)
						.tag("")
					Divider()
					ForEach(families, id: \.self) { family in
						Text(verbatim: family)
							.tag(family)
					}
				} label: {
					Text(Strings.fontFamily)
				}
				.labelsHidden()
				.accessibilityIdentifier(identifier + "Family")
				TextField(value: size, format: .number) {
					Text(Strings.fontSize)
				}
				.labelsHidden()
				.frame(width: 44)
				.multilineTextAlignment(.trailing)
				.accessibilityIdentifier(identifier + "Size")
				Stepper(value: size, in: FontSpec.sizeRange) {
					Text(Strings.fontSize)
				}
				.labelsHidden()
			}
		} label: {
			Text(title)
		}
	}

	var body: some View {
		TabView {
			Tab {
				Form {
					Picker(selection: $appearance) {
						ForEach(AppearanceSetting.allCases) { setting in
							Text(setting.title)
								.tag(setting)
						}
					} label: {
						Text(Strings.appearance)
					}
					.pickerStyle(.segmented)
					.accessibilityIdentifier("appearance")
					Toggle(isOn: $showWorksheetGrid) {
						Text(Strings.showWorksheetGrid)
					}
					.accessibilityIdentifier("showWorksheetGrid")
					Toggle(isOn: $autoFormatCells) {
						Text(Strings.autoFormatCells)
					}
					.accessibilityIdentifier("autoFormatCells")
					Toggle(isOn: $replicateStyles) {
						Text(Strings.replicateStyles)
					}
					.accessibilityIdentifier("replicateStyles")
					fontRow(
						Strings.defaultFont, family: $defaultFontFamily, size: $defaultFontSize,
						system: Strings.systemFont, families: FontFamilies.installed, identifier: "defaultFont"
					)
					fontRow(
						Strings.monospaceFont, family: $monospaceFontFamily, size: $monospaceFontSize,
						system: Strings.systemMonospacedFont, families: FontFamilies.monospaced, identifier: "monospaceFont"
					)
					Picker(selection: $automaticGroupSummary) {
						ForEach(AutomaticGroupSummary.allCases) { setting in
							Text(setting.title)
								.tag(setting)
						}
					} label: {
						Text(Strings.automaticGroupSummary)
					}
					.accessibilityIdentifier("automaticGroupSummary")
					Picker(selection: $overlapInfo) {
						ForEach(ModelSettings.OverlapInfo.allCases) { setting in
							Text(setting.title)
								.tag(setting)
						}
					} label: {
						Text(Strings.overlapInfoForNewModels)
					}
					.accessibilityIdentifier("overlapInfoForNewModels")
					Picker(selection: $units) {
						ForEach(Units.allCases) { unit in
							Text(unit.title)
								.tag(unit)
						}
					} label: {
						Text(Strings.units)
					}
					.accessibilityIdentifier("units")
					Picker(selection: $sortNumbers) {
						ForEach(SortNumbers.allCases) { setting in
							Text(setting.title)
								.tag(setting)
						}
					} label: {
						Text(Strings.sortNumbers)
					}
					.accessibilityIdentifier("sortNumbers")
					LabeledContent {
						HStack(spacing: 4) {
							ForEach(customColors.colors.indices, id: \.self) { index in
								ColorPicker(selection: Binding {
									StyleDrawing.color(customColors.colors[index])
								} set: { color in
									if let picked = StyleColor(color) {
										customColors.colors[index] = picked
									}
								}, supportsOpacity: false) {
									Text(Strings.customColor(index + 1))
								}
								.labelsHidden()
							}
						}
					} label: {
						Text(Strings.customColors)
					}
					.accessibilityIdentifier("customColors")
					ColorField(title: Strings.markColor, identifier: "markColor", palette: customColors.colors, automatic: Strings.defaultMarkColor,
						value: { StyleColor(hex: markColor) },
						set: { markColor = $0?.description ?? "" })
					HStack {
						Spacer()
						Button {
							for key in SettingsKey.general {
								UserDefaults.standard.removeObject(forKey: key)
							}
						} label: {
							Text(Strings.restoreDefaults)
						}
						.accessibilityIdentifier("restoreDefaults")
					}
				}
				.formStyle(.grouped)
				// A scrolling form gave the window a fixed height of its own
				// and hid the last rows; at its full height the window fits
				// every setting.
				.scrollDisabled(true)
				.fixedSize(horizontal: false, vertical: true)
			} label: {
				Label {
					Text(Strings.settingsGeneral)
				} icon: {
					Image(systemName: "gearshape")
				}
			}
		}
		.frame(width: 480)
		.modifier(AppearanceModifier())
	}
}
