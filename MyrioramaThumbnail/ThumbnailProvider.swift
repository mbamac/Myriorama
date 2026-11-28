// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import CoreGraphics
import Foundation
import MyrioramaDrawing
import QuickLookThumbnailing

/// Thumbnails of model files: the top left part of the view active when
/// the file was saved, drawn by the same code as the app's data pane. A
/// damaged file or one of a newer format gets no thumbnail, so the system
/// shows its icon.
nonisolated final class ThumbnailProvider: QLThumbnailProvider {
	override func provideThumbnail(for request: QLFileThumbnailRequest, _ handler: @escaping (QLThumbnailReply?, (any Error)?) -> Void) {
		let url = request.fileURL
		let maximum = request.maximumSize
		let scale = request.scale
		// SwiftUI draws on the main thread; the request comes on another.
		let picture: (image: CGImage, size: CGSize)? = DispatchQueue.main.sync {
			MainActor.assumeIsolated {
				guard let data = try? Data(contentsOf: url),
					let content = FilePreview.content(of: data, directory: url.deletingLastPathComponent().path)
				else {
					return nil
				}
				let size = FilePreview.thumbnail(content).size
				let fit = min(maximum.width / size.width, maximum.height / size.height)
				guard let image = FilePreview.thumbnailImage(content, scale: fit * scale) else {
					return nil
				}
				return (image, CGSize(width: size.width * fit, height: size.height * fit))
			}
		}
		guard let picture else {
			handler(nil, CocoaError(.fileReadCorruptFile))
			return
		}
		handler(QLThumbnailReply(contextSize: picture.size) { context in
			context.draw(picture.image, in: CGRect(origin: .zero, size: picture.size))
			return true
		}, nil)
	}
}
