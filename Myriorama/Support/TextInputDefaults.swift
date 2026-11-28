// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation

/// Text typed into cells, names and formulas is data: typographic quotes or
/// dashes would change what a formula means, and spelling and data
/// checking run when a field gives up focus and make the interface wait for
/// a background thread. These defaults turn the system's substitutions and
/// checking off for the program's text fields; they are registered, not
/// written, so a choice made in Edit > Substitutions still wins.
enum TextInputDefaults {
	static func register() {
		UserDefaults.standard.register(defaults: [
			"NSAutomaticQuoteSubstitutionEnabled": false,
			"NSAutomaticDashSubstitutionEnabled": false,
			"NSAutomaticTextReplacementEnabled": false,
			"NSAutomaticSpellingCorrectionEnabled": false,
			"NSAutomaticPeriodSubstitutionEnabled": false,
			"NSAutomaticCapitalizationEnabled": false,
			"NSAutomaticTextCompletionEnabled": false,
			"NSAutomaticLinkDetectionEnabled": false,
			"NSAutomaticDataDetectionEnabled": false,
			"NSContinuousSpellCheckingEnabled": false,
			"NSGrammarCheckingEnabled": false,
		])
	}
}
