// swift-tools-version: 6.0
// PlyKit: the knitting core, as a pure Swift package. PlyCore imports Foundation and nothing
// else (no SwiftUI, no AppKit, no Metal), so every rule about knitting is testable with
// `swift test` and shared by the Mac app now and the iPad app later.
// M3 adds a PlyRender target (Metal) beside it; PlyCore never depends on it.
import PackageDescription

// M2's tests are written ahead of the code and switched on one step at a time.
// Uncomment a step's flag when you start it: its suites (and the M1 suites it changes,
// through #if M2_G / #else) compile from then on, and the step is done when `test` is green.
// G2–G4 share one flag because their API changes only build together.
// After M2: delete this list, the flags in the tests, and their #else branches.
let m2Steps: [String] = [
	"M2_G1",  // ClosedRange+Require, Yarn
	"M2_G",      // Materials, Construction, ScarfSpec, Chart, Template, Plan, Derived, PatternWriter, Design v2
	// "M2_R1",  // DesignError.invalidShaping, Rib, EvenSpread
	// "M2_R2",  // RoundSizing, CowlSpec, CowlPlan
	// "M2_R3",  // HatSpec, HatPlan
	// "M2_R4",  // PatternWriter+Round
]

let package = Package(
	name: "PlyKit",
	platforms: [.macOS("27.0"), .iOS("27.0")],
	products: [
		.library(name: "PlyCore", targets: ["PlyCore"]),
	],
	targets: [
		.target(name: "PlyCore"),
		.testTarget(
			name: "PlyCoreTests",
			dependencies: ["PlyCore"],
			swiftSettings: m2Steps.map { .define($0) }
		),
	]
)
