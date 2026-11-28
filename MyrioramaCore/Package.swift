// swift-tools-version: 6.2

// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import PackageDescription

let package = Package(
	name: "MyrioramaCore",
	defaultLocalization: "en",
	platforms: [
		.macOS("27.2"),
		// Not built yet; declared so the package keeps compiling for a later iOS app.
		.iOS("27.2"),
	],
	products: [
		.library(name: "MyrioramaCore", targets: ["MyrioramaCore"]),
		.library(name: "MyrioramaDrawing", targets: ["MyrioramaDrawing"]),
		.executable(name: "make-demos", targets: ["MakeDemos"]),
	],
	targets: [
		.target(name: "MyrioramaCore"),
		// The still drawing of tables shared by the app and its Quick Look
		// extensions; SwiftUI drawing runs on the main actor, as in the app.
		.target(
			name: "MyrioramaDrawing",
			dependencies: ["MyrioramaCore"],
			resources: [.process("Resources")],
			swiftSettings: [.defaultIsolation(MainActor.self)]
		),
		// Writes the demonstration models of the stages: `swift run make-demos <directory>`.
		.executableTarget(name: "MakeDemos", dependencies: ["MyrioramaCore"]),
		.testTarget(name: "MyrioramaCoreTests", dependencies: ["MyrioramaCore"]),
		.testTarget(name: "MyrioramaDrawingTests", dependencies: ["MyrioramaDrawing", "MyrioramaCore"]),
	]
)
