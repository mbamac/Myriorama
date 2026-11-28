// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import CoreGraphics
import ImageIO
import MyrioramaCore
import MyrioramaDrawing
import SwiftUI
import UniformTypeIdentifiers

/// Room around an object's frame for its line, arrowheads and shadow, so a
/// line with a frame of no height is still drawn.
let objectMargin: CGFloat = 16

/// Draws one object that is not a group, in a frame grown by
/// `objectMargin` on every side.
struct ObjectView: View {
	let object: PresentationObject
	/// Draws the content of a hotview or chart; `nil` when its view is
	/// gone.
	let linked: (PresentationObject, CGSize) -> AnyView?

	var body: some View {
		let size = CGSize(width: object.frame.width, height: object.frame.height)
		ZStack(alignment: .topLeading) {
			content(size: size)
				.frame(width: max(size.width, 1), height: max(size.height, 1), alignment: .topLeading)
				.clipped()
				.offset(x: objectMargin, y: objectMargin)
			Canvas { context, _ in
				context.translateBy(x: objectMargin, y: objectMargin)
				ObjectDrawing.drawOutline(object, size: size, in: &context)
			}
		}
		.frame(width: size.width + 2 * objectMargin, height: size.height + 2 * objectMargin, alignment: .topLeading)
		.compositingGroup()
		.shadow(color: object.style.shadow == .none ? .clear : .black.opacity(0.35), radius: 0, x: object.style.shadow.offset, y: object.style.shadow.offset)
		.accessibilityHidden(true)
	}

	@ViewBuilder
	private func content(size: CGSize) -> some View {
		switch object.kind {
		case .oval, .rectangle:
			Canvas { context, _ in
				ObjectDrawing.drawFill(object, size: size, in: &context)
			}
		case .text(let text):
			ZStack(alignment: .topLeading) {
				Canvas { context, _ in
					ObjectDrawing.drawFill(object, size: size, in: &context)
				}
				TextBlockText(text: text, style: object.style)
					.frame(width: size.width, height: size.height, alignment: ObjectDrawing.frameAlignment(object.style.alignment))
			}
		case .image(let data, let type):
			if let image = PictureCache.shared.image(object.id, data: data, type: type) {
				Image(decorative: image, scale: 1)
					.resizable()
			} else {
				Color.gray.opacity(0.2)
			}
		case .hotview, .chart:
			if let view = linked(object, size) {
				view
			} else {
				ZStack {
					Color.gray.opacity(0.2)
					Text(Strings.hotviewMissing)
						.font(.callout)
						.foregroundStyle(.secondary)
				}
			}
		case .line, .group:
			Color.clear
		}
	}
}

/// The text of a block in its style, wrapped in the block's width.
struct TextBlockText: View {
	let text: String
	let style: ObjectStyle

	var body: some View {
		ObjectDrawing.text(text, style: style)
			.multilineTextAlignment(ObjectDrawing.textAlignment(style.alignment))
			.padding(2)
			.fixedSize(horizontal: false, vertical: true)
	}
}

/// Shapes, lines, fills and arrowheads of objects.
enum ObjectDrawing {
	/// Paper is white in both appearances, so the default ink is black.
	static func ink(_ color: StyleColor?) -> Color {
		color.map(StyleDrawing.color) ?? .black
	}

	@MainActor static func text(_ string: String, style: ObjectStyle) -> Text {
		let cellStyle = Style(fontFamily: style.font.family, fontSize: style.font.size, bold: style.bold, italic: style.italic, underline: style.underline, strikethrough: style.strikethrough)
		return StyleDrawing.text(string, style: cellStyle, fallback: style.font, color: ink(style.textColor))
	}

	static func textAlignment(_ alignment: CellAlignment) -> TextAlignment {
		switch alignment {
		case .center: .center
		case .right: .trailing
		case .smart, .left: .leading
		}
	}

	static func frameAlignment(_ alignment: CellAlignment) -> Alignment {
		switch alignment {
		case .center: .top
		case .right: .topTrailing
		case .smart, .left: .topLeading
		}
	}

	static func shapePath(_ object: PresentationObject, size: CGSize) -> Path? {
		let rect = CGRect(origin: .zero, size: size)
		switch object.kind {
		case .oval:
			return Path(ellipseIn: rect)
		case .rectangle, .text, .image, .hotview, .chart:
			return Path(rect)
		default:
			return nil
		}
	}

	/// The solid fill colour inside the shape.
	static func drawFill(_ object: PresentationObject, size: CGSize, in context: inout GraphicsContext) {
		guard let path = shapePath(object, size: size), case .color(let color) = object.style.fill else {
			return
		}
		context.fill(path, with: .color(StyleDrawing.color(color)))
	}

	/// The outline of a shape or the line with its arrowheads, in the
	/// object's own coordinates.
	static func drawOutline(_ object: PresentationObject, size: CGSize, in context: inout GraphicsContext) {
		let style = object.style
		guard style.line.style != .none else {
			return
		}
		if let (start, end) = object.endPoints {
			let origin = object.frame
			let a = CGPoint(x: start.x - origin.x, y: start.y - origin.y)
			let b = CGPoint(x: end.x - origin.x, y: end.y - origin.y)
			var path = Path()
			path.move(to: a)
			path.addLine(to: b)
			// A double line: a second one 2 pt beside the first.
			let length = hypot(b.x - a.x, b.y - a.y)
			var double: Path?
			if length > 0 {
				let nx = -(b.y - a.y) / length * 2
				let ny = (b.x - a.x) / length * 2
				var second = Path()
				second.move(to: CGPoint(x: a.x + nx, y: a.y + ny))
				second.addLine(to: CGPoint(x: b.x + nx, y: b.y + ny))
				double = second
			}
			StyleDrawing.stroke(path, line: style.line, in: &context, double: double, gridColor: .black)
			let color = ink(style.line.color)
			if style.arrows != .none {
				context.fill(arrowhead(at: b, from: a, length: style.arrowLength), with: .color(color))
			}
			if style.arrows == .both {
				context.fill(arrowhead(at: a, from: b, length: style.arrowLength), with: .color(color))
			}
			return
		}
		guard let path = shapePath(object, size: size), object.isOutlined else {
			return
		}
		// A double outline: a second line 2 pt inside the first.
		let inner = CGRect(origin: .zero, size: size).insetBy(dx: 2, dy: 2)
		let double = inner.width > 0 && inner.height > 0 ? (object.kind == .oval ? Path(ellipseIn: inner) : Path(inner)) : nil
		StyleDrawing.stroke(path, line: style.line, in: &context, double: double, gridColor: .black)
	}

	/// A filled head at `tip` of a line coming from `tail`, opening 30°.
	static func arrowhead(at tip: CGPoint, from tail: CGPoint, length: Double) -> Path {
		let angle = atan2(tip.y - tail.y, tip.x - tail.x)
		let spread = Double.pi / 12
		var path = Path()
		path.move(to: tip)
		path.addLine(to: CGPoint(x: tip.x - length * cos(angle - spread), y: tip.y - length * sin(angle - spread)))
		path.addLine(to: CGPoint(x: tip.x - length * cos(angle + spread), y: tip.y - length * sin(angle + spread)))
		path.closeSubpath()
		return path
	}
}

extension PresentationObject {
	/// Whether the object draws an outline: shapes, text blocks, pictures
	/// and hotviews whose line is set.
	var isOutlined: Bool {
		switch kind {
		case .group, .line: false
		default: style.line.style != .none
		}
	}
}

/// Decoded pictures by object, so a picture is not decoded on every frame.
@MainActor
final class PictureCache {
	static let shared = PictureCache()

	private var images: [ObjectID: (count: Int, image: CGImage)] = [:]

	func image(_ id: ObjectID, data: Data, type: String) -> CGImage? {
		if let cached = images[id], cached.count == data.count {
			return cached.image
		}
		guard let image = Self.decode(data, type: type) else {
			return nil
		}
		images[id] = (data.count, image)
		return image
	}

	/// Bitmaps through Image I/O, PDF documents through their first page.
	nonisolated static func decode(_ data: Data, type: String) -> CGImage? {
		if UTType(type)?.conforms(to: .pdf) == true {
			return renderPDF(data)
		}
		guard let source = CGImageSourceCreateWithData(data as CFData, nil) else {
			return nil
		}
		return CGImageSourceCreateImageAtIndex(source, 0, nil)
	}

	/// The size of a picture in points.
	nonisolated static func size(_ data: Data, type: String) -> CGSize? {
		if UTType(type)?.conforms(to: .pdf) == true {
			guard let provider = CGDataProvider(data: data as CFData), let page = CGPDFDocument(provider)?.page(at: 1) else {
				return nil
			}
			return page.getBoxRect(.mediaBox).size
		}
		guard let source = CGImageSourceCreateWithData(data as CFData, nil),
			let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
			let width = properties[kCGImagePropertyPixelWidth] as? Double,
			let height = properties[kCGImagePropertyPixelHeight] as? Double
		else {
			return nil
		}
		// Pixels at the picture's resolution, 72 per inch when it has none.
		let dpi = properties[kCGImagePropertyDPIWidth] as? Double ?? 72
		let scale = dpi > 0 ? 72 / dpi : 1
		return CGSize(width: width * scale, height: height * scale)
	}

	nonisolated private static func renderPDF(_ data: Data) -> CGImage? {
		guard let provider = CGDataProvider(data: data as CFData), let page = CGPDFDocument(provider)?.page(at: 1) else {
			return nil
		}
		let box = page.getBoxRect(.mediaBox)
		let scale = 2.0
		let width = Int(box.width * scale)
		let height = Int(box.height * scale)
		guard width > 0, height > 0, let context = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else {
			return nil
		}
		context.scaleBy(x: scale, y: scale)
		context.translateBy(x: -box.minX, y: -box.minY)
		context.drawPDFPage(page)
		return context.makeImage()
	}

	/// PNG data of an image.
	nonisolated static func png(_ image: CGImage) -> Data? {
		let data = NSMutableData()
		guard let destination = CGImageDestinationCreateWithData(data, UTType.png.identifier as CFString, 1, nil) else {
			return nil
		}
		CGImageDestinationAddImage(destination, image, nil)
		guard CGImageDestinationFinalize(destination) else {
			return nil
		}
		return data as Data
	}
}
