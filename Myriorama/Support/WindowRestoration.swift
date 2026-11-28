// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

#if os(macOS)
import Foundation

/// Open documents come back after Quit, also with the system's "Close
/// windows when quitting an application" left at its preset, which turns
/// restoration off. A choice the user made in System Settings still counts.
/// AppKit does not read the registration domain for this key, so the value
/// goes to the program's own domain, and only while the system has none.
enum WindowRestorationDefaults {
	private static let keepsWindows = "NSQuitAlwaysKeepsWindows"

	static func apply() {
		if UserDefaults(suiteName: UserDefaults.globalDomain)?.object(forKey: keepsWindows) == nil {
			UserDefaults.standard.set(true, forKey: keepsWindows)
		} else {
			UserDefaults.standard.removeObject(forKey: keepsWindows)
		}
	}
}
#endif
