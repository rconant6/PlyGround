// Step B1 (M4.6): the swatch card's speed on each engine, the number every GPU step is measured
// against. Off unless PLY_BENCH is set, so `test` never runs it: `yarnbench` runs it in Release.
// Run it on both Macs (the M2 here, the M5) and put the printed lines in NOTES.
import Foundation
import Metal
import PlyCore
import Testing

@testable import PlyYarn

// Serialized: Swift Testing runs a parameterized test's cases in parallel, and engines timed side by
// side share the machine.
@Suite("Swatch bench", .serialized, .enabled(if: ProcessInfo.processInfo.environment["PLY_BENCH"] != nil))
struct SwatchBench {
  /// The engines that exist so far: the CPU from the start, the GPU ones from G5 and R1.
  static var engines: [String] {
    var e = ["cpu"]
    #if M46_G5
      e.append("gpu")
    #endif
    #if M46_R1
      e.append("gpuRayTracing")
    #endif
    return e
  }

  /// The app's own card: standard worsted wool in natural, 800 × 400 (YarnPreview's size).
  static let yarn = YarnStructure.standard(.worsted)
  static let width = 800, height = 400

  @Test(arguments: engines)
  func swatch(_ engine: String) async throws {
    let device = MTLCreateSystemDefaultDevice()
    let clock = ContinuousClock()
    let start = clock.now
    let renderer: Renderer = try await Self.make(engine)
    let built = clock.now - start

    var film = Film(width: Self.width, height: Self.height)
    film = try await renderer.render(0, film)  // warm-up: the first dispatch pays for setup
    let timed = 8
    let passStart = clock.now
    for n in 1...timed { film = try await renderer.render(n, film) }
    let perPass = (clock.now - passStart) / timed

    let ms = { (d: Duration) in Double(d.components.seconds) * 1e3 + Double(d.components.attoseconds) * 1e-15 }
    print(
      "yarnbench", device?.name ?? "no GPU",
      "hardware ray tracing:", device?.supportsFamily(.apple9) ?? false,
      "| \(engine): build \(Int(ms(built))) ms, \(String(format: "%.1f", ms(perPass))) ms a pass,",
      "64 passes \(String(format: "%.1f", ms(perPass) * 64 / 1e3)) s",
    )
    #expect(film.passes == timed + 1)
  }

  /// One pass at a time, whichever engine: the CPU's renderer before SwatchRendering exists.
  struct Renderer {
    let render: (Int, Film) async throws -> Film
  }

  static func make(_ engine: String) async throws -> Renderer {
    #if M46_G5
      let e = SwatchEngine(rawValue: engine)!
      let r = try await e.makeRenderer(yarn: yarn, color: .natural, width: width, height: height)
      return Renderer { n, film in try await r.render(pass: n, onto: film) }
    #else
      let r = await SwatchRenderer.make(yarn: yarn, color: .natural, width: width, height: height)
      return Renderer { n, film in await r.render(pass: n, onto: film) }
    #endif
  }
}
