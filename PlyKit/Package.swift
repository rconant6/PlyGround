// swift-tools-version: 6.0
// PlyKit: the knitting core, as a pure Swift package. PlyCore imports Foundation and nothing
// else (no SwiftUI, no AppKit, no Metal), so every rule about knitting is testable with
// `swift test` and shared by the Mac app now and the iPad app later.
// PlyRender draws a PlyCore Fabric with Metal. It imports PlyCore; PlyCore never imports it.
import PackageDescription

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
    ),
  ],
)
