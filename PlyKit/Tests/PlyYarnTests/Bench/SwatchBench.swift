// The swatch card's speed on each engine (M4.6's bench). Off unless PLY_BENCH is set, so `test` never runs it: `yarnbench` runs it in Release.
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

  /// The app's own card: standard worsted wool in natural, 800 × 400 (YarnPreview's size).
  static let yarn = YarnStructure.standard(.worsted)
  static let width = 800, height = 400

  @Test(arguments: SwatchEngine.allCases)
  func swatch(_ engine: SwatchEngine) async throws {
    let device = MTLCreateSystemDefaultDevice()
    let clock = ContinuousClock()
    let start = clock.now
    let renderer = try await engine.makeRenderer(
      yarn: Self.yarn, color: .natural, width: Self.width, height: Self.height)
    let built = clock.now - start

    var film = Film(width: Self.width, height: Self.height)
    film = try await renderer.render(pass: 0, onto: film)  // warm-up: the first dispatch pays for setup
    let timed = 8
    let passStart = clock.now
    for n in 1...timed { film = try await renderer.render(pass: n, onto: film) }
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
}
