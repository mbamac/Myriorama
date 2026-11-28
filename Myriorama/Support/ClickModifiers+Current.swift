// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

#if os(macOS)
import AppKit
#endif

extension ClickModifiers {
	/// Modifier keys held now. Tap gestures do not report modifiers; on
	/// macOS the event state does.
	static var current: ClickModifiers {
		#if os(macOS)
		let flags = NSEvent.modifierFlags
		var modifiers: ClickModifiers = []
		if flags.contains(.shift) {
			modifiers.insert(.shift)
		}
		if flags.contains(.command) {
			modifiers.insert(.command)
		}
		if flags.contains(.option) {
			modifiers.insert(.option)
		}
		return modifiers
		#else
		return []
		#endif
	}
}
