// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import CoreGraphics
import Foundation
import MyrioramaDrawing
import QuickLookUI
import UniformTypeIdentifiers

/// The preview of a model file under the space bar: a PDF with one page per
/// view, the active one first, drawn by the same code as the app's data
/// pane. A damaged file or one of a newer format gets no preview.
nonisolated final class PreviewProvider: QLPreviewProvider, QLPreviewingController {
	func providePreview(for request: QLFilePreviewRequest) async throws -> QLPreviewReply {
		let url = request.fileURL
		let data = try Data(contentsOf: url)
		let directory = url.deletingLastPathComponent().path
		let preview: (pdf: Data, size: CGSize)? = await MainActor.run {
			guard let content = FilePreview.content(of: data, directory: directory), let pdf = FilePreview.pdf(content) else {
				return nil
			}
			return (pdf, FilePreview.firstPageSize(content))
		}
		guard let preview else {
			throw CocoaError(.fileReadCorruptFile)
		}
		return QLPreviewReply(dataOfContentType: .pdf, contentSize: preview.size) { _ in
			preview.pdf
		}
	}
}
