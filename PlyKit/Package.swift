// swift-tools-version: 6.0
// PlyKit: the knitting core, as a pure Swift package. PlyCore imports Foundation and nothing
// else (no SwiftUI, no AppKit, no Metal), so every rule about knitting is testable with
// `swift test` and shared by the Mac and iPad app.
// PlyRender draws a PlyCore Fabric with Metal. It imports PlyCore; PlyCore never imports it.
// PlyYarn renders yarn, on the CPU and with Metal. It imports PlyCore; nothing imports it but the app.
import PackageDescription

// M10.5's test steps in the package. Uncomment each one, in this order, when you start it: its suites turn on.
// Retired, with the #if lines, when the stage closes.
let m105Steps: [String] = [
  "M10_5_S1",  // Cable's middle, twist, strands, one code and howTo(on:); cables on WS rows
  // "M10_5_S2",  // Bobble, Wrap, their Stitch cases and group
  // "M10_5_S3",  // StitchUnit's units, shown and faces; Fabric.units; the yarn; FabricGeometry's faces
  // "M10_5_R1",  // MarkInstance, MarkLayout, FabricGeometry.marks
  // "M10_5_R2",  // the mark shaders, FabricRenderer's second draw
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
      swiftSettings: m105Steps.map { .define($0) },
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
      swiftSettings: m105Steps.map { .define($0) },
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
