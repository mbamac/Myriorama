// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import CoreGraphics
import MyrioramaCore
@testable import MyrioramaDrawing
import Testing

/// Sizes of the grid: rows and columns past the last ones have the size
/// items added there will get.
@MainActor
struct GridMetricsTests {
	@Test func rowsAndColumnsPastTheCellsTakeTheirOwnSize() {
		let worksheet = Model.makeNew().worksheets[0]
		var metrics = GridMetrics(layout: worksheet.source(of: worksheet.views[0]).layout)
		let bottom = metrics.rowTop(metrics.rowCount)
		let right = metrics.columnLeft(metrics.columnCount)
		#expect(metrics.rowTop(metrics.rowCount + 2) == bottom + 2 * metrics.defaultRowHeight)
		#expect(metrics.columnLeft(metrics.columnCount + 2) == right + 2 * metrics.defaultColumnWidth)
		metrics.pastRowHeight = 40
		metrics.pastColumnWidth = 150
		#expect(metrics.rowTop(metrics.rowCount) == bottom)
		#expect(metrics.rowTop(metrics.rowCount + 2) == bottom + 80)
		#expect(metrics.columnLeft(metrics.columnCount + 2) == right + 300)
	}
}
