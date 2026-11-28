// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

#if os(macOS)
import AppKit
import SwiftUI

/// What the About window shows that comes from the program's bundle.
struct AboutInfo {
	/// The marketing version (`MARKETING_VERSION`).
	let version: String
	/// The license file copied into the bundle; `nil` until it is there.
	let licenseURL: URL?

	init(bundle: Bundle = .main) {
		version = bundle.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
		licenseURL = bundle.url(forResource: "LICENSE", withExtension: nil)
	}

	/// The text of the license; empty when the file is missing or unreadable.
	var licenseText: String {
		licenseURL.flatMap { try? String(contentsOf: $0, encoding: .utf8) } ?? ""
	}
}

/// `Myriorama > About Myriorama`: a window without a title bar, in golden
/// proportions, with the program's name and version, credits and buttons.
/// It closes with its button, Esc, or a click in another window of the program.
struct AboutWindow: View {
	static let windowID = "about"
	static let size = CGSize(width: 485, height: 300)
	static let cornerRadius: CGFloat = 16
	/// The logo at its own size.
	static let logoSize = CGSize(width: 298, height: 94)
	/// The tail of the y ends this far from the left of the drawing and
	/// reaches its bottom; right of it the letters end this far from the top.
	static let logoTailRight: CGFloat = 106
	static let logoLettersBottom: CGFloat = 52.3
	/// Where the explanation of the name goes in the logo's frame: below the
	/// letters right of the tail of the y.
	static let nameMeaningTop: CGFloat = 58
	static let nameMeaningWidth: CGFloat = 174
	/// The explanation stands this much inside the margin of the text.
	static let nameMeaningIndent: CGFloat = 4
	/// The size of the `.caption` font, which the explanation uses.
	static let nameMeaningFontSize: CGFloat = 10
	static let margin: CGFloat = 20
	static let logoShift: CGFloat = 8

	let info: AboutInfo
	@Environment(\.dismissWindow) private var dismissWindow
	@Environment(\.openWindow) private var openWindow
	@Environment(\.colorScheme) private var colorScheme

	init(info: AboutInfo = AboutInfo()) {
		self.info = info
	}

	var body: some View {
		ZStack(alignment: .topLeading) {
			// The drawing is black: it serves as a mask, white in the dark
			// appearance so it keeps its contrast.
			Image(.aboutLogo)
				.renderingMode(.template)
				.resizable()
				.foregroundStyle(colorScheme == .dark ? Color.white : Color.black)
				.scaledToFit()
				.frame(width: Self.logoSize.width, height: Self.logoSize.height)
				.accessibilityHidden(true)
				// Under the letters right of the tail of the y, inside the
				// drawing's frame.
				.overlay(alignment: .topTrailing) {
					Text(Strings.aboutNameMeaning)
						.font(.caption)
						.foregroundStyle(.secondary)
						.multilineTextAlignment(.trailing)
						.frame(width: Self.nameMeaningWidth, alignment: .trailing)
						.fixedSize(horizontal: false, vertical: true)
						.textSelection(.enabled)
						.offset(x: -Self.logoShift - Self.nameMeaningIndent, y: Self.nameMeaningTop)
						.accessibilityIdentifier("about.nameMeaning")
				}
				// The drawing closer to the edge than the text, which keeps
				// the margin: the drawing has its own.
				.offset(x: Self.logoShift)
				.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
			Button {
				close()
			} label: {
				Image(systemName: "xmark.circle.fill")
					.font(.title2)
					.foregroundStyle(.secondary)
			}
			.buttonStyle(.plain)
			.keyboardShortcut(.cancelAction)
			.accessibilityLabel(Text(Strings.aboutClose))
			.accessibilityIdentifier("about.close")
			HStack(alignment: .bottom, spacing: 12) {
				VStack(alignment: .leading, spacing: 3) {
					Text(Strings.aboutVersion(info.version))
						.bold()
						.accessibilityIdentifier("about.version")
					Text(Strings.aboutCopyright)
					Text(Strings.aboutDesignedBy)
					Text(Strings.aboutGeneratedBy)
					Text(Strings.aboutBorrowed)
						.font(.caption)
						.foregroundStyle(.secondary)
						.fixedSize(horizontal: false, vertical: true)
						.padding(.top, 6)
				}
				.font(.callout)
				.textSelection(.enabled)
				Spacer(minLength: 0)
				Button {
					openWindow(id: LicenseWindow.windowID)
					close()
				} label: {
					Text(Strings.aboutLicensing)
				}
				.disabled(info.licenseURL == nil)
				.accessibilityIdentifier("about.licensing")
				.controlSize(.small)
			}
			.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
		}
		.padding(Self.margin)
		// The window takes its size from its frame (below), not from the
		// content: the hidden title bar would add its height.
		.frame(minWidth: 0, maxWidth: .infinity, minHeight: 0, maxHeight: .infinity)
		.background(.background, in: RoundedRectangle(cornerRadius: Self.cornerRadius))
		.overlay {
			RoundedRectangle(cornerRadius: Self.cornerRadius)
				.strokeBorder(Color.secondary.opacity(0.4), lineWidth: 1)
		}
		.clipShape(RoundedRectangle(cornerRadius: Self.cornerRadius))
		.background(AuxiliaryWindow(withoutTitleBar: true, size: Self.size, closesOnClickElsewhere: true))
	}

	private func close() {
		dismissWindow(id: Self.windowID)
	}
}

/// The license of the program, from the `LICENSE` file in its bundle: one
/// window, closed with Esc or ⌘W.
struct LicenseWindow: View {
	static let windowID = "license"
	static let defaultSize = CGSize(width: 600, height: 500)
	static let minimumSize = CGSize(width: 400, height: 300)

	let info: AboutInfo
	@Environment(\.dismissWindow) private var dismissWindow

	init(info: AboutInfo = AboutInfo()) {
		self.info = info
	}

	var body: some View {
		ScrollView {
			// The text may be aligned with spaces.
			Text(verbatim: info.licenseText)
				.font(.system(.body, design: .monospaced))
				.textSelection(.enabled)
				.frame(maxWidth: .infinity, alignment: .leading)
				.padding()
				.accessibilityIdentifier("license.text")
		}
		.frame(minWidth: Self.minimumSize.width, minHeight: Self.minimumSize.height)
		.background(AuxiliaryWindow(withoutTitleBar: false, size: nil, closesOnClickElsewhere: false))
		.background {
			// Esc closes the window, as ⌘W does.
			Button {
				dismissWindow(id: Self.windowID)
			} label: {
				Text(Strings.aboutClose)
			}
			.keyboardShortcut(.cancelAction)
			.opacity(0)
			.accessibilityHidden(true)
		}
	}
}

/// Sets up the window of About or License where SwiftUI has no options:
/// neither is listed in the Window menu, and About shows no title bar or
/// window buttons, drawing its own rounded frame. A borderless window
/// (`.plain`) would not take the keyboard, so Esc would not reach it; the
/// window keeps its hidden title bar and only its look changes.
private struct AuxiliaryWindow: NSViewRepresentable {
	let withoutTitleBar: Bool
	/// A fixed size of the whole window, title bar area included.
	let size: CGSize?
	/// Whether a click in another window of the program closes the window.
	/// Watching the key window instead closed About right after it opened
	/// again, when the window closed just before took the keyboard for a moment.
	let closesOnClickElsewhere: Bool

	func makeNSView(context: Context) -> ConfiguringView {
		let view = ConfiguringView()
		view.withoutTitleBar = withoutTitleBar
		view.size = size
		view.closesOnClickElsewhere = closesOnClickElsewhere
		return view
	}

	func updateNSView(_ nsView: ConfiguringView, context: Context) {}

	final class ConfiguringView: NSView {
		var withoutTitleBar = false
		var size: CGSize?
		var closesOnClickElsewhere = false
		private var monitor: Any?

		override func viewDidMoveToWindow() {
			super.viewDidMoveToWindow()
			if let monitor {
				NSEvent.removeMonitor(monitor)
				self.monitor = nil
			}
			guard let window else {
				return
			}
			if closesOnClickElsewhere {
				monitor = NSEvent.addLocalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown, .otherMouseDown]) { [weak window] event in
					if let window, let clicked = event.window, clicked !== window {
						window.close()
					}
					return event
				}
			}
			window.isExcludedFromWindowsMenu = true
			guard withoutTitleBar else {
				return
			}
			for button in [NSWindow.ButtonType.closeButton, .miniaturizeButton, .zoomButton] {
				window.standardWindowButton(button)?.isHidden = true
			}
			window.titleVisibility = .hidden
			window.titlebarAppearsTransparent = true
			window.isMovableByWindowBackground = true
			// The rounded frame is drawn by the content; the window around it
			// stays clear, and its shadow follows the frame.
			window.isOpaque = false
			window.backgroundColor = .clear
			window.hasShadow = true
			if let size {
				window.styleMask.remove(.resizable)
				window.setFrame(NSRect(origin: window.frame.origin, size: size), display: true)
				window.center()
			}
		}
	}
}

/// `Myriorama > About Myriorama`, in place of the system panel.
struct AboutCommands: Commands {
	@Environment(\.openWindow) private var openWindow

	var body: some Commands {
		CommandGroup(replacing: .appInfo) {
			Button {
				openWindow(id: AboutWindow.windowID)
			} label: {
				Text(Strings.aboutCommand)
			}
		}
	}
}
#endif
