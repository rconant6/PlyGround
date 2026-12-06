// swift-tools-version: 6.0
// PlyKit: the knitting core, as a pure Swift package. PlyCore imports Foundation and nothing
// else (no SwiftUI, no AppKit, no Metal), so every rule about knitting is testable with
// `swift test` and shared by the Mac app now and the iPad app later.
// M3 adds a PlyRender target (Metal) beside it; PlyCore never depends on it.
import PackageDescription

let package = Package(
	name: "PlyKit",
	platforms: [.macOS("27.0"), .iOS("27.0")],
	products: [
		.library(name: "PlyCore", targets: ["PlyCore"]),
	],
	targets: [
		.target(name: "PlyCore"),
		.testTarget(name: "PlyCoreTests", dependencies: ["PlyCore"]),
	]
)
