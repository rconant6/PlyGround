// swift-tools-version: 6.0
// PlyKit: the knitting core, as a pure Swift package. PlyCore imports Foundation and nothing
// else (no SwiftUI, no AppKit, no Metal), so every rule about knitting is testable with
// `swift test` and shared by the Mac and iPad app.
// PlyRender draws a PlyCore Fabric with Metal. It imports PlyCore; PlyCore never imports it.
// PlyYarn renders yarn, on the CPU and with Metal. It imports PlyCore; nothing imports it but the app.
import PackageDescription

// M10's test steps in the package. Uncomment each one, in this order, when you start it: its suites turn on.
// Retired, with the #if lines, when the stage closes.
let m10Steps: [String] = [
  "M10_R1",  // StitchShape without a default, the centered decrease in the shader
  // "M10_S1",  // Cable, Stitch, StitchGroup, and a shape for each new stitch
  // "M10_S2",  // StitchUnit.shown, Fabric.chartRow over units
]

let package = Package(
  name: "PlyKit",
  platforms: [.macOS("27.0"), .iOS("27.0")],
  products: [
    .library(name: "PlyCore", targets: ["PlyCore"]),
    .library(name: "PlyRender", targets: ["PlyRender"]),
    .library(name: "PlyYarn", targets: ["PlyYarn"]),
  ],
  targets: [
    .target(
      name: "PlyCore",
      // The stitch library's charts, bundled as data. Bundle.module finds them at runtime.
      resources: [.process("Fabric/StitchLibrary.json")],
    ),
    .testTarget(
      name: "PlyCoreTests",
      dependencies: ["PlyCore"],
      swiftSettings: m10Steps.map { .define($0) },
    ),

    // PlyRender's shaders: the .metal files are copied as text and compiled at runtime with
    // makeLibrary(source:) (ShaderLibrary), because `swift build` doesn't compile .metal files.
    .target(
      name: "PlyRender",
      dependencies: ["PlyCore"],
      resources: [
        .copy("GPU/Shaders/FabricShaders.metal"),
        .copy("GPU/Shaders/ModelShaders.metal"),
      ],
    ),
    .testTarget(
      name: "PlyRenderTests",
      // The tests build Fabric values, and real pieces from Designs.
      dependencies: ["PlyRender", "PlyCore"],
      swiftSettings: m10Steps.map { .define($0) },
    ),

    .target(
      name: "PlyYarn",
      dependencies: ["PlyCore"],
      // The shaders, copied as text and compiled at runtime (YarnShaders), as PlyRender's are. The
      // folder is copied whole, so a new .metal file needs no line here: Bundle.module's Shaders/.
      resources: [.copy("GPU/Shaders")],
    ),
    .testTarget(
      name: "PlyYarnTests",
      dependencies: ["PlyYarn", "PlyCore"],  // the tests build YarnStructure and YarnColor values
    ),
  ],
)
