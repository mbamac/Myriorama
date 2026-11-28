// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import SwiftUI
#if os(macOS)
import AppKit
#endif

extension View {
	/// Gives a further window of a document (`Open in New Window`) the undo
	/// manager of the document's own window; `nil` for that window itself.
	/// Edits made in the further window register there, so with a manager
	/// of its own its Undo and Redo had nothing to undo. SwiftUI has no way
	/// to set a window's undo manager; AppKit asks the window's delegate.
	@ViewBuilder
	func sharesUndo(of document: MyrioramaDocument?) -> some View {
		#if os(macOS)
		if let document {
			background(UndoRedirect(document: document))
		} else {
			self
		}
		#else
		self
		#endif
	}
}

#if os(macOS)
private struct UndoRedirect: NSViewRepresentable {
	let document: MyrioramaDocument

	func makeNSView(context: Context) -> RedirectView {
		let view = RedirectView()
		view.document = document
		return view
	}

	func updateNSView(_ nsView: RedirectView, context: Context) {
		nsView.document = document
	}

	final class RedirectView: NSView {
		weak var document: MyrioramaDocument? {
			didSet {
				proxy?.document = document
			}
		}
		private var proxy: UndoDelegateProxy?
		private var observation: NSKeyValueObservation?

		override func viewWillMove(toWindow newWindow: NSWindow?) {
			// The original delegate goes back when the view leaves its window
			// while the window stays.
			if let window, let proxy, window.delegate === proxy {
				window.delegate = proxy.original
			}
			observation = nil
			proxy = nil
			super.viewWillMove(toWindow: newWindow)
		}

		override func viewDidMoveToWindow() {
			super.viewDidMoveToWindow()
			guard let window else {
				return
			}
			install(in: window)
			// A delegate set again later is wrapped as well.
			observation = window.observe(\.delegate) { [weak self] window, _ in
				MainActor.assumeIsolated {
					self?.install(in: window)
				}
			}
		}

		private func install(in window: NSWindow) {
			guard let delegate = window.delegate, delegate !== proxy else {
				return
			}
			let proxy = UndoDelegateProxy(original: delegate)
			proxy.document = document
			self.proxy = proxy
			window.delegate = proxy
		}
	}
}

/// Stands in for a window's delegate: answers the undo manager and passes
/// every other message to the original delegate.
private final class UndoDelegateProxy: NSObject, NSWindowDelegate {
	/// Kept strongly: a window holds its delegate weakly.
	nonisolated(unsafe) let original: NSWindowDelegate
	weak var document: MyrioramaDocument?
	/// For a window outliving the document's own one.
	private lazy var ownManager = UndoManager()

	init(original: NSWindowDelegate) {
		self.original = original
	}

	nonisolated override func responds(to selector: Selector!) -> Bool {
		super.responds(to: selector) || original.responds(to: selector)
	}

	nonisolated override func forwardingTarget(for selector: Selector!) -> Any? {
		original.responds(to: selector) ? original : super.forwardingTarget(for: selector)
	}

	func windowWillReturnUndoManager(_ window: NSWindow) -> UndoManager? {
		document?.undoManager ?? ownManager
	}
}
#endif
