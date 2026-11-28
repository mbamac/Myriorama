// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import SwiftUI

#if os(macOS)
import AppKit

extension View {
	/// Opens further document windows as tabs of the frontmost document
	/// window. SwiftUI has no scene option for this; the system setting
	/// only tabs documents in full screen by default.
	func opensAsDocumentTab() -> some View {
		background(DocumentTabbing())
	}
}

/// The system's tabbing preference, registered for the program: with it a
/// new window joins the tab group as AppKit creates it, before it is shown.
/// Joining a shown window afterwards moves it on screen. Registered, not
/// written, so a choice made in System Settings still wins; the view below
/// then joins the window itself.
enum DocumentTabbingDefaults {
	static func register() {
		UserDefaults.standard.register(defaults: ["AppleWindowTabbingMode": "always"])
	}
}

/// Joins its window to the tab group of the frontmost document window when
/// the window opens.
private struct DocumentTabbing: NSViewRepresentable {
	func makeNSView(context: Context) -> TabbingView {
		TabbingView()
	}

	func updateNSView(_ nsView: TabbingView, context: Context) {}

	final class TabbingView: NSView {
		override func viewDidMoveToWindow() {
			super.viewDidMoveToWindow()
			guard let window else {
				return
			}
			// The document window is already on screen when its content
			// arrives, so the tabbing mode alone is read too late; the window
			// is added to the group explicitly. Windows already in a group
			// (restored tabs) are left where they are.
			window.tabbingMode = .preferred
			guard window.tabbedWindows == nil,
				let front = NSApp.orderedWindows.first(where: {
					$0 !== window && $0.isVisible && $0.tabbingIdentifier == window.tabbingIdentifier
				})
			else {
				return
			}
			front.addTabbedWindow(window, ordered: .above)
			window.makeKeyAndOrderFront(nil)
		}
	}
}
#endif
