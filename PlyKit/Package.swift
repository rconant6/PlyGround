// swift-tools-version: 6.0
// PlyKit: the knitting core, as a pure Swift package. PlyCore imports Foundation and nothing
// else (no SwiftUI, no AppKit, no Metal), so every rule about knitting is testable with
// `swift test` and shared by the Mac and iPad app.
// PlyRender draws a PlyCore Fabric with Metal. It imports PlyCore; PlyCore never imports it.
// PlyYarn renders yarn, on the CPU and with Metal. It imports PlyCore; nothing imports it but the app.
import PackageDescription

// M5's test steps. Uncomment each step's flag when you start it: its suite (and the existing tests it
// changes, under #if) turns on. Retired, with the #if lines, when the stage closes.
let m5Steps: [String] = [
  "M5_S1",  // Stitch, ChartCell, StitchShape: the new stitches
  // "M5_S2",  // StitchUnit, Chart.units and place, ChartIssue's cable kinds
  // "M5_S3",  // PatternWriter: runs over units
  // "M5_R1",  // RepeatBox, Growth, Chart's box and checks, Chart+Layout, DesignError, Design v4
  // "M5_R2",  // Fabric, PatternWriter's regions, chartRounds, the scarf, cowl and hat
  // "M5_T1",  // the triangle shawl (needs R1 and R2)
  // "M5_L1",  // StitchLibrary (and uncomment PlyCore's resources line below)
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
      // L1: the stitch library's charts, bundled as data. Uncomment with M5_L1, once the file exists:
      // a resource that's missing fails the build.
      // resources: [.process("Fabric/StitchLibrary.json")],
    ),
    .testTarget(
      name: "PlyCoreTests",
      dependencies: ["PlyCore"],
      swiftSettings: m5Steps.map { .define($0) },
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
      swiftSettings: m5Steps.map { .define($0) },  // S1's StitchShape test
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
