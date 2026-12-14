// swift-tools-version: 6.0
// PlyKit: the knitting core, as a pure Swift package. PlyCore imports Foundation and nothing
// else (no SwiftUI, no AppKit, no Metal), so every rule about knitting is testable with
// `swift test` and shared by the Mac app now and the iPad app later.
// PlyRender draws a PlyCore Fabric with Metal. It imports PlyCore; PlyCore never imports it.
import PackageDescription

// M4's tests are written ahead of the code and switched on one step at a time.
// Uncomment a step's flag when you start it: its suite compiles from then on, and the step is
// done when `test` is green. Turn them on in order: each step's tests assume the ones before.
// After M4: delete this list and the #if M4_* lines in the tests, keeping what's inside them.
let m4Steps: [String] = [
  "M4_C1",  // ChartCell, ColorStitch, Chart<Cell>, every chart reader generic
  "M4_C2",  // ChartIssue.longFloat, the float check
  // "M4_C3",  // YarnColor, Materials.colors, DesignError.invalidColor, file v3, Design+Colors
  // "M4_C4",  // Fabric in color, Fabric+Yarn, plans without yarn, Derived.yarn, FabricGeometry
  // "M4_C5",  // PatternWriter in color, PatternWriter+Color, the color key
  // "M4_R1",  // Palette(colors:), capacity from Materials
]

let package = Package(
  name: "PlyKit",
  platforms: [.macOS("27.0"), .iOS("27.0")],
  products: [
    .library(name: "PlyCore", targets: ["PlyCore"]),
    .library(name: "PlyRender", targets: ["PlyRender"]),
  ],
  targets: [
    .target(name: "PlyCore"),
    .testTarget(
      name: "PlyCoreTests",
      dependencies: ["PlyCore"],
      swiftSettings: m4Steps.map { .define($0) },
    ),

    // PlyRender's shaders: the .metal file is copied as text and compiled at runtime with
    // makeLibrary(source:), because `swift build` doesn't compile .metal files.
    .target(
      name: "PlyRender",
      dependencies: ["PlyCore"],
      resources: [.copy("GPU/Shaders/FabricShaders.metal")],  // source text, compiled at runtime
    ),
    .testTarget(
      name: "PlyRenderTests",
      dependencies: ["PlyRender", "PlyCore"],  // the tests build Fabric values
      swiftSettings: m4Steps.map { .define($0) },
    ),
  ],
)
