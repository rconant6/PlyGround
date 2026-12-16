// swift-tools-version: 6.0
// PlyKit: the knitting core, as a pure Swift package. PlyCore imports Foundation and nothing
// else (no SwiftUI, no AppKit, no Metal), so every rule about knitting is testable with
// `swift test` and shared by the Mac app now and the iPad app later.
// PlyRender draws a PlyCore Fabric with Metal. It imports PlyCore; PlyCore never imports it.
// PlyYarn renders yarn on the CPU. It imports PlyCore; nothing imports it but the app.
import PackageDescription

// M6's tests are written ahead of the code and switched on one step at a time.
// Uncomment a step's flag when you start it: its suite compiles from then on, and the step is
// done when `test` is green. Turn them on in order: each step's tests assume the ones before.
// After M6: delete this list and the #if M6_* lines in the tests, keeping what's inside them.
let m6Steps: [String] = [
  // "M6_G1",  // ModelVertex, Mesh, OrbitCamera, ModelUniforms
  // "M6_G2",  // Figure, Mannequin
  // "M6_D1",  // PieceMesh and its hat, cowl and scarf, ModelScene
  // "M6_R1",  // RenderError, ShaderLibrary, FabricRenderer's encode, FabricTexture, ModelShaders, ModelRenderer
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
        .copy("GPU/Shaders/FabricShaders.metal")  // M3: the fabric, flat
        // M6: the piece on the model. Uncomment at R1, once the file exists: a missing resource fails the build.
        // .copy("GPU/Shaders/ModelShaders.metal"),
      ],
    ),
    .testTarget(
      name: "PlyRenderTests",
      // The tests build Fabric values, and real pieces from Designs.
      dependencies: ["PlyRender", "PlyCore"],
      swiftSettings: m6Steps.map { .define($0) },
    ),

    .target(
      name: "PlyYarn",
      dependencies: ["PlyCore"],
    ),
    .testTarget(
      name: "PlyYarnTests",
      dependencies: ["PlyYarn", "PlyCore"],  // the tests build YarnStructure and YarnColor values
    ),
  ],
)
