// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import os

/// Points of interest for measuring with Instruments: opening a document,
/// drawing the cells and moving the selection.
nonisolated enum Signposts {
	static let signposter = OSSignposter(subsystem: "org.bartosiak.Myriorama", category: .pointsOfInterest)
}
