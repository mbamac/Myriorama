// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import SwiftUI
#if os(macOS)
import AppKit
#endif

extension View {
	/// Reports where a secondary click (right click or Control-click) lands,
	/// in the view's own coordinates, before its context menu opens. The
	/// last hover position is not enough: the pointer can jump to a name and
	/// click before any hover event arrives, and the menu would act on the
	/// name the pointer left.
	func onSecondaryClick(_ action: @escaping (CGPoint) -> Void) -> some View {
		#if os(macOS)
		background(SecondaryClickProbe(action: action))
		#else
		self
		#endif
	}
}

#if os(macOS)
/// A view in the frame of its owner that watches the window's mouse-down
/// events without taking them.
private struct SecondaryClickProbe: NSViewRepresentable {
	let action: (CGPoint) -> Void

	func makeNSView(context: Context) -> ProbeView {
		let view = ProbeView()
		view.action = action
		return view
	}

	func updateNSView(_ nsView: ProbeView, context: Context) {
		nsView.action = action
	}

	static func dismantleNSView(_ nsView: ProbeView, coordinator: ()) {
		nsView.stopWatching()
	}

	final class ProbeView: NSView {
		var action: ((CGPoint) -> Void)?
		private var monitor: Any?

		/// Top-left origin, like SwiftUI's own coordinates.
		override var isFlipped: Bool {
			true
		}

		/// Clicks pass through to the SwiftUI view above.
		override func hitTest(_ point: NSPoint) -> NSView? {
			nil
		}

		override func viewDidMoveToWindow() {
			super.viewDidMoveToWindow()
			stopWatching()
			guard window != nil else {
				return
			}
			monitor = NSEvent.addLocalMonitorForEvents(matching: [.rightMouseDown, .leftMouseDown]) { [weak self] event in
				self?.received(event)
				return event
			}
		}

		func stopWatching() {
			if let monitor {
				NSEvent.removeMonitor(monitor)
				self.monitor = nil
			}
		}

		private func received(_ event: NSEvent) {
			guard event.type == .rightMouseDown || event.modifierFlags.contains(.control),
				let window, event.window === window
			else {
				return
			}
			let point = convert(event.locationInWindow, from: nil)
			if bounds.contains(point) {
				action?(point)
			}
		}
	}
}
#endif
