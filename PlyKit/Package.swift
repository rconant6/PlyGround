// swift-tools-version: 6.0
// PlyKit: the knitting core, as a pure Swift package. PlyCore imports Foundation and nothing
// else (no SwiftUI, no AppKit, no Metal), so every rule about knitting is testable with
// `swift test` and shared by the Mac and iPad app.
// PlyRender draws a PlyCore Fabric with Metal. It imports PlyCore; PlyCore never imports it.
// PlyYarn renders yarn, on the CPU and with Metal. It imports PlyCore; nothing imports it but the app.
import PackageDescription

// M4.6's tests are written ahead of the code and switched on one step at a time.
// Uncomment a step's flag when you start it: its suite compiles from then on, and the step is
// done when `test` is green. Turn them on in order: each step's tests assume the ones before.
// The same names reach YarnProbes.metal as preprocessor macros (GPU/GPUSupport.swift), so each
// step's probe kernels compile only once the shaders they call exist.
// After M4.6: delete this list and the #if M46_* lines in the tests and probes, keeping what's inside.
let m46Steps: [String] = [
  // "M46_G1",  // FiberBSDF.Lobes, YarnScene, PathTracer, GPUParams
  // "M46_G2",  // YarnMath.metal, YarnGeometry.metal
  // "M46_G3",  // FiberBSDF.metal
  // "M46_G4",  // YarnTracer.metal
  // "M46_G5",  // TraceError, YarnShaders, Film, SwatchEngine, SwatchRenderer, GPUSwatchRenderer
  // "M46_R1",  // StrandAccelerator, YarnTracerRT.metal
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
    .target(name: "PlyCore"),
    .testTarget(
      name: "PlyCoreTests",
      dependencies: ["PlyCore"],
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
      swiftSettings: m46Steps.map { .define($0) },
    ),
  ],
)
