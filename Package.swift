// swift-tools-version:6.2
import PackageDescription

let package = Package(
	name: "LoopCore",
	platforms: [
		.iOS(.v16),
	],
	products: [
		.library(
			name: "LoopCore",
			targets: ["LoopCore"]
		),
	],
	targets: [
		.target(
			name: "LoopCore",
			path: "Sources"
		),
	],
	swiftLanguageModes: [.v6]
)
