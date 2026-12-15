// swift-tools-version: 6.0
// PlyKit: the knitting core, as a pure Swift package. PlyCore imports Foundation and nothing
// else (no SwiftUI, no AppKit, no Metal), so every rule about knitting is testable with
// `swift test` and shared by the Mac app now and the iPad app later.
// PlyRender draws a PlyCore Fabric with Metal. It imports PlyCore; PlyCore never imports it.
// PlyYarn renders yarn on the CPU. It imports PlyCore; nothing imports it but the app.
import PackageDescription

// M4.5's tests are written ahead of the code and switched on one step at a time.
// Uncomment a step's flag when you start it: its suite compiles from then on, and the step is
// done when `test` is green. Turn them on in order: each step's tests assume the ones before.
// After M4.5: delete this list and the #if M45_* lines in the tests, keeping what's inside them.
let m45Steps: [String] = [
  "M45_C1",  // YarnWeight.wrapsPerInch and diameterMm, Fiber, Twist, YarnStructure
  // "M45_Y1",  // PCG32, Ray, Frame, AABB
  // "M45_Y2",  // FiberLook, StrandPath, FiberSegment, YarnGeometry
  // "M45_Y3",  // BVH
  // "M45_Y4",  // FiberBSDF, Studio, ColorSpace
  // "M45_Y5",  // YarnScene, SwatchCamera, PathTracer, Film, SwatchRenderer
]

let package = Package(
  name: "PlyKit",
  platforms: [.macOS("27.0"), .iOS("27.0")],
  products: [
    .library(name: "PlyCore", targets: ["PlyCore"]),
    .library(name: "PlyRender", targets: ["PlyRender"]),
    // Y1: uncomment with the PlyYarn targets below.
    // .library(name: "PlyYarn", targets: ["PlyYarn"]),
  ],
  targets: [
    .target(name: "PlyCore"),
    .testTarget(
      name: "PlyCoreTests",
      dependencies: ["PlyCore"],
      swiftSettings: m45Steps.map { .define($0) },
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

    // Y1: uncomment the two targets below once Sources/PlyYarn has its first file (SwiftPM refuses
    // a target with no sources). Select from `.target(` through the last `),` and toggle the comment.
    // .target(
    //   name: "PlyYarn",
    //   dependencies: ["PlyCore"],
    // ),
    // .testTarget(
    //   name: "PlyYarnTests",
    //   dependencies: ["PlyYarn", "PlyCore"],  // the tests build YarnStructure and YarnColor values
    //   swiftSettings: m45Steps.map { .define($0) },
    // ),
  ],
)
