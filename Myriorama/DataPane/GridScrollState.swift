// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import CoreGraphics
import MyrioramaCore
import Observation
import SwiftUI

/// Scroll position of the grid. Kept apart from the data pane's own state so
/// that a scrolled frame updates only the views that read the offset (the
/// cell and header drawings), not the whole pane.
@Observable
final class GridScrollState {
	var offset: CGPoint = .zero
	var viewport: CGSize = .zero
	var isScrolling = false
}

/// Keeps accessibility elements of the visible part up to date without
/// rebuilding them on every scrolled frame: while scrolling they stay as they
/// are, and after a change they are rebuilt in the next frame, so drawing
/// the grid never waits for them.
struct DeferredAccessibility<Key: Equatable, Content: View>: View {
	let wanted: Key
	let scroll: GridScrollState
	@ViewBuilder let content: (Key) -> Content

	@State private var shown: Key?

	var body: some View {
		Group {
			if let shown {
				content(shown)
			}
		}
		.onChange(of: wanted, initial: true) { _, key in
			if !scroll.isScrolling {
				show(key)
			}
		}
		.onChange(of: scroll.isScrolling) { _, scrolling in
			if !scrolling {
				show(wanted)
			}
		}
	}

	private func show(_ key: Key) {
		Task { @MainActor in
			shown = key
		}
	}
}
