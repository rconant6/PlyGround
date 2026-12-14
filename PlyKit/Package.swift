// swift-tools-version: 6.0
// PlyKit: the knitting core, as a pure Swift package. PlyCore imports Foundation and nothing
// else (no SwiftUI, no AppKit, no Metal), so every rule about knitting is testable with
// `swift test` and shared by the Mac app now and the iPad app later.
// PlyRender (M3) draws a PlyCore Fabric with Metal. It imports PlyCore; PlyCore never imports it.
import PackageDescription

// M3's tests are written ahead of the code and switched on one step at a time.
// Uncomment a step's flag when you start it: its suite compiles from then on, and the step is
// done when `test` is green. After M3: delete this list and the #if M3_* lines in the tests.
let m3Steps: [String] = [
  "M3_K1"  // Stitch.lean, Side.rsFace, Rib.worked, EvenSpread.worked, Fabric
  // "M3_K2",  // TemplateSpec.fabric, Fabric+Scarf/Cowl/Hat, Derived.fabric
  // "M3_R1",  // StitchShape, StitchInstance, Palette, FabricGeometry
  // "M3_R2",  // FabricCamera, FabricUniforms
  // "M3_R3",  // RenderError, FabricShaders.metal, FabricRenderer
]

let package = Package(
  name: "PlyKit",
  platforms: [.macOS("27.0"), .iOS("27.0")],
  products: [
    .library(name: "PlyCore", targets: ["PlyCore"])
    // R1: uncomment with the PlyRender target below.
    // .library(name: "PlyRender", targets: ["PlyRender"]),
  ],
  targets: [
    .target(name: "PlyCore"),
    .testTarget(
      name: "PlyCoreTests",
      dependencies: ["PlyCore"],
      swiftSettings: m3Steps.map { .define($0) },
    ),

    // R1: uncomment the two targets below once Sources/PlyRender has its first file (SwiftPM refuses
    // a target with no sources). Select from `.target(` through the last `),` and toggle the comment.
    // The resources line stays commented until R3: the .metal file is copied as text and compiled at
    // runtime with makeLibrary(source:), because `swift build` doesn't compile .metal files.

    // .target(
    // 	name: "PlyRender",
    // 	dependencies: ["PlyCore"],
    // 	// resources: [.copy("GPU/Shaders/FabricShaders.metal")],  // R3: uncomment when the file exists
    // ),
    // .testTarget(
    // 	name: "PlyRenderTests",
    // 	dependencies: ["PlyRender", "PlyCore"],  // the tests build Fabric values
    // 	swiftSettings: m3Steps.map { .define($0) }
    // ),
  ],
)
