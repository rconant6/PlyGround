// Shared helpers for M4.6's GPU suites: the shaders compiled with the probes, buffers in and out, and
// dispatches. The probe structs mirror YarnProbes.metal's, field for field; layoutG2's test checks the
// ones the tracer itself uses.
#if M46_G2
import Foundation
import Metal
import PlyCore
import Testing
import simd

@testable import PlyYarn

enum GPU {
  /// nil on a machine with no Metal device; every GPU suite is skipped there.
  static let device: MTLDevice? = MTLCreateSystemDefaultDevice()
  static var available: Bool { device != nil }

  /// The shader files each step adds, in YarnShaders' order.
  static let filesByStep: [(step: String, files: [String])] = [
    ("M46_G2", ["YarnMath", "YarnGeometry"]),
    ("M46_G3", ["FiberBSDF"]),
    ("M46_G4", ["YarnTracer"]),
    ("M46_R1", ["YarnTracerRT"]),
  ]

  /// The steps switched on in Package.swift, as the macros YarnProbes.metal tests.
  static var steps: [String] {
    var s = ["M46_G2"]
    #if M46_G3
      s.append("M46_G3")
    #endif
    #if M46_G4
      s.append("M46_G4")
    #endif
    #if M46_R1
      s.append("M46_R1")
    #endif
    return s
  }

  /// Every shader file the switched-on steps have, then the probes, joined and compiled with those
  /// steps' macros. Built once: compiling takes a moment.
  static let library: MTLLibrary = {
    let files = filesByStep.filter { steps.contains($0.step) }.flatMap(\.files) + ["YarnProbes"]
    var joined = ""
    for name in files {
      let url = Bundle.module.url(forResource: name, withExtension: "metal", subdirectory: "Shaders")!
      joined += "#line 1 \"\(name).metal\"\n" + (try! String(contentsOf: url, encoding: .utf8)) + "\n"
    }
    let options = MTLCompileOptions()
    options.mathMode = .safe
    options.preprocessorMacros = Dictionary(uniqueKeysWithValues: steps.map { ($0, NSNumber(value: 1)) })
    return try! device!.makeLibrary(source: joined, options: options)
  }()

  static let queue: MTLCommandQueue = device!.makeCommandQueue()!

  /// A shared buffer holding these values as they are (48 zero bytes when there are none).
  static func buffer<T>(_ values: [T]) -> MTLBuffer {
    values.isEmpty
      ? device!.makeBuffer(length: 48, options: .storageModeShared)!
      : values.withUnsafeBytes {
        device!.makeBuffer(bytes: $0.baseAddress!, length: $0.count, options: .storageModeShared)!
      }
  }

  /// A zeroed shared buffer for `count` values of T.
  static func output<T>(_: T.Type, count: Int) -> MTLBuffer {
    let b = device!.makeBuffer(length: max(1, count) * MemoryLayout<T>.stride, options: .storageModeShared)!
    memset(b.contents(), 0, b.length)
    return b
  }

  /// The buffer's first `count` values, read back as T.
  static func read<T>(_ buffer: MTLBuffer, as _: T.Type, count: Int) -> [T] {
    Array(UnsafeBufferPointer(start: buffer.contents().bindMemory(to: T.self, capacity: count), count: count))
  }

  /// Runs `kernel` over a width × height grid, `bind` setting its arguments, and waits for it.
  static func run(
    _ kernel: String,
    width: Int,
    height: Int = 1,
    bind: (MTLComputeCommandEncoder) -> Void,
  ) {
    runLinked(kernel, width: width, height: height) { enc, _ in bind(enc) }
  }

  /// run, with `linking` linked into the pipeline (through YarnShaders.pipeline, as the app links them),
  /// and the pipeline handed to `bind` for anything made from it, such as an intersection function table.
  static func runLinked(
    _ kernel: String,
    width: Int,
    height: Int = 1,
    linking: [String] = [],
    bind: (MTLComputeCommandEncoder, MTLComputePipelineState) -> Void,
  ) {
    var pipeline = try! device!.makeComputePipelineState(function: library.makeFunction(name: kernel)!)
    #if M46_R1  // YarnShaders exists from G5; only R1's probes link anything
      if !linking.isEmpty { pipeline = try! YarnShaders.pipeline(kernel, in: library, device: device!, linking: linking) }
    #else
      precondition(linking.isEmpty, "linking functions comes in R1")
    #endif
    let cb = queue.makeCommandBuffer()!
    let enc = cb.makeComputeCommandEncoder()!
    enc.setComputePipelineState(pipeline)
    bind(enc, pipeline)
    enc.dispatchThreads(
      MTLSize(width: width, height: height, depth: 1),
      threadsPerThreadgroup: MTLSize(width: min(width, 8), height: min(height, 8), depth: 1),
    )
    enc.endEncoding()
    cb.commit()
    cb.waitUntilCompleted()
    #expect(cb.status == .completed, "\(kernel): \(String(describing: cb.error))")
  }

  /// A layout probe's numbers: sizes and offsets, in the order the kernel writes them.
  static func layout(_ kernel: String, count: Int) -> [Int] {
    let out = output(UInt32.self, count: count)
    run(kernel, width: 1) { $0.setBuffer(out, offset: 0, index: 0) }
    return read(out, as: UInt32.self, count: count).map(Int.init)
  }
}

/// MSL's Ray: the CPU's Ray with its optional skip flattened. 48 bytes.
struct GPURay {
  var origin: SIMD3<Float>
  var direction: SIMD3<Float>
  var hasSkip: Bool
  var skipFiber: UInt32
  var skipLo: UInt32
  var skipHi: UInt32

  init(_ ray: Ray) {
    origin = ray.origin
    direction = ray.direction
    hasSkip = ray.skip != nil
    skipFiber = ray.skip?.fiber ?? 0
    skipLo = ray.skip?.segments.lowerBound ?? 0
    skipHi = ray.skip?.segments.upperBound ?? 0
  }
}

/// MSL's FiberHit. 16 bytes.
struct GPUFiberHit {
  var found: Bool
  var segment: UInt32
  var t: Float
  var h: Float
}

/// Random rays at the test strand, each with the segment it was aimed at: from above the card, toward
/// a random point near that segment's middle, so most hit and some graze or miss. Same seed, same rays.
func raysAtTheStrand(_ segments: [FiberSegment], count: Int, seed: UInt64 = 11) -> [(ray: Ray, aimedAt: Int)] {
  var rng = PCG32(seed: seed, stream: 3)
  return (0..<count).map { _ in
    let k = Int(rng.next()) % segments.count
    let s = segments[k]
    let target = (s.a + s.b) / 2 + (rng.float() * 2 - 1) * 2 * s.radius * uniformSphere(rng.float2())
    let origin = target + 3 * simd_normalize(SIMD3<Float>(rng.float() - 0.5, rng.float() - 0.5, 1))
    return (Ray(origin: origin, direction: simd_normalize(target - origin)), k)
  }
}

/// Rays leaving a fiber the way the path tracer sends them: from a point on a segment, in a random
/// direction, skipping that segment and two neighbors each side.
func raysLeavingFibers(_ segments: [FiberSegment], count: Int, seed: UInt64 = 12) -> [Ray] {
  var rng = PCG32(seed: seed, stream: 4)
  return (0..<count).map { _ in
    let s = segments[Int(rng.next()) % segments.count]
    let point = s.a + rng.float() * (s.b - s.a)
    return Ray(
      origin: point,
      direction: uniformSphere(rng.float2()),
      skip: .init(fiber: s.fiber, segments: max(s.index, 2) - 2...s.index + 2),
    )
  }
}

/// a and b within `rel` of the larger, or within `abs` (for values near zero).
func near(_ a: Float, _ b: Float, rel: Float, abs: Float = 1e-6) -> Bool {
  Swift.abs(a - b) <= max(abs, rel * max(Swift.abs(a), Swift.abs(b)))
}

func near(_ a: SIMD3<Float>, _ b: SIMD3<Float>, rel: Float, abs: Float = 1e-6) -> Bool {
  near(a.x, b.x, rel: rel, abs: abs) && near(a.y, b.y, rel: rel, abs: abs) && near(a.z, b.z, rel: rel, abs: abs)
}
#endif

#if M46_G4
/// The CPU's 32 × 16 test card (as RenderTests frames it) with its GPU params: the scene both sides render.
struct TestCard {
  static let width = 32, height = 16
  let cpu: SwatchRenderer
  var params: GPUParams

  init(color: YarnColor = .natural, seed: UInt64 = 1) {
    cpu = SwatchRenderer(
      yarn: worstedWool,
      color: color,
      width: Self.width,
      height: Self.height,
      seed: seed,
      look: testLook(),
      path: testPath(),
      camera: SwatchCamera(width: Self.width, height: Self.height, lookFrom: [0, -2.9, 10.4]),
    )
    params = GPUParams(scene: cpu.scene, camera: cpu.camera, width: Self.width, height: Self.height, seed: seed)
  }

  /// The CPU's film after `passes` passes.
  func cpuFilm(passes: Int) async -> Film {
    var film = Film(width: Self.width, height: Self.height)
    for n in 0..<passes { film = await cpu.render(pass: n, onto: film) }
    return film
  }
}

/// The mean of each tile × tile block of a film, row by row: steadier than pixels at a few passes.
func tileMeans(_ film: Film, tile: Int = 8) -> [SIMD3<Float>] {
  var means: [SIMD3<Float>] = []
  for ty in stride(from: 0, to: film.height, by: tile) {
    for tx in stride(from: 0, to: film.width, by: tile) {
      var sum = SIMD3<Float>.zero
      for y in ty..<min(ty + tile, film.height) {
        for x in tx..<min(tx + tile, film.width) { sum += film.mean(x: x, y: y) }
      }
      means.append(sum / Float(tile * tile))
    }
  }
  return means
}
#endif

#if M46_G5
/// The root mean square of the tiles' differences, in luminance-ish units (the channels' mean).
func tileDifference(_ a: Film, _ b: Film) -> Float {
  let d = zip(tileMeans(a), tileMeans(b)).map { (($0 - $1).x + ($0 - $1).y + ($0 - $1).z) / 3 }
  return (d.map { $0 * $0 }.reduce(0, +) / Float(d.count)).squareRoot()
}

/// The whole image's mean brightness.
func brightness(_ film: Film) -> Float {
  let m = tileMeans(film)
  return m.map { ($0.x + $0.y + $0.z) / 3 }.reduce(0, +) / Float(m.count)
}

/// `passes` passes of any renderer onto a new film.
func render(_ r: any SwatchRendering, passes: Int) async throws -> Film {
  var film = Film(width: r.width, height: r.height)
  for n in 0..<passes { film = try await r.render(pass: n, onto: film) }
  return film
}
#endif
