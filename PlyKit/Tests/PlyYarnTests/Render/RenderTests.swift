// Step Y5's tests (M4.5): the camera, the scene, and repeatable parallel rendering.
// At 32 × 16 pixels on the 4 mm test strand (Support), with a camera framing 6 mm instead of 50.
import CoreGraphics
import Foundation
import PlyCore
import Testing
import simd

@testable import PlyYarn

#if M45_Y5
  @Suite("Render") struct RenderTests {
    private static let width = 32, height = 16

    /// The swatch camera's direction, moved in so the viewport is about 6 mm wide.
    private static func camera() -> SwatchCamera {
      SwatchCamera(width: width, height: height, lookFrom: [0, -2.9, 10.4])
    }

    private static func renderer(_ color: YarnColor = .natural, seed: UInt64 = 1) -> SwatchRenderer
    {
      SwatchRenderer(
        yarn: worstedWool,
        color: color,
        width: width,
        height: height,
        seed: seed,
        look: testLook(),
        path: testPath(),
        camera: camera(),
      )
    }

    /// `passes` passes onto a new film.
    private static func render(_ r: SwatchRenderer, passes: Int) async -> Film {
      var film = Film(width: r.width, height: r.height)
      for n in 0..<passes { film = await r.render(pass: n, onto: film) }
      return film
    }

    /// The mean of the middle 4 × 4 pixels: steadier than one pixel at a few passes.
    private static func middle(_ film: Film) -> SIMD3<Float> {
      var sum = SIMD3<Float>.zero
      for y in (height / 2 - 2)..<(height / 2 + 2) {
        for x in (width / 2 - 2)..<(width / 2 + 2) { sum += film.mean(x: x, y: y) }
      }
      return sum / 16
    }

    private static func bytes(_ image: CGImage) -> [UInt8] {
      Array(image.dataProvider!.data! as Data)
    }

    // MARK: the camera

    @Test func theCenterRayPointsAtLookAt() {
      let c = SwatchCamera(width: 800, height: 400)  // the swatch's own camera
      let ray = c.ray(400, 200)
      #expect(close(ray.origin, [0, -25, 90]))
      #expect(close(ray.direction, simd_normalize(SIMD3<Float>(0, 25, -90)), within: 1e-4))
    }

    @Test func topToBottomSpansTheFieldOfView() {
      let c = SwatchCamera(width: 800, height: 400)
      let top = c.ray(400, 0).direction
      let bottom = c.ray(400, 400).direction
      #expect(close(acos(simd_dot(top, bottom)) * 180 / .pi, 16, within: 1e-2))
      // Left to right is wider, in the image's shape.
      let left = c.ray(0, 200).direction
      let right = c.ray(800, 200).direction
      #expect(acos(simd_dot(left, right)) > acos(simd_dot(top, bottom)))
    }

    // MARK: the scene

    @Test func theMiddleSeesFibersAndTheCornerSeesTheCard() throws {
      let r = Self.renderer()
      var fibers = 0
      for y in (Self.height / 2 - 1)...(Self.height / 2 + 1) {
        for x in (Self.width / 2 - 1)...(Self.width / 2 + 1) {
          let hit = try #require(r.scene.intersect(r.camera.ray(Float(x) + 0.5, Float(y) + 0.5)))
          if case .fiber = hit.surface { fibers += 1 }
        }
      }
      #expect(fibers >= 7)  // of 9: a ray can slip between this few fibers
      let corner = try #require(r.scene.intersect(r.camera.ray(0.5, 0.5)))
      guard case .card = corner.surface else {
        Issue.record("the corner should see the card")
        return
      }
      #expect(close(corner.point.z, 0, within: 1e-4))
    }

    @Test func aRayUpwardEscapes() {
      let r = Self.renderer()
      #expect(r.scene.intersect(Ray(origin: [20, 20, 1], direction: [0, 0, 1])) == nil)
    }

    // MARK: repeatable

    @Test func theSameSeedGivesTheSameBytes() async throws {
      let a = await Self.render(Self.renderer(), passes: 2)
      let b = await Self.render(Self.renderer(), passes: 2)
      let ia = try #require(a.cgImage())
      let ib = try #require(b.cgImage())
      #expect(Self.bytes(ia) == Self.bytes(ib))
    }

    @Test func bandsDontChangeAValue() async {
      // One band (every pixel in turn, on this thread) against render's many bands in parallel.
      let r = Self.renderer()
      let film = await r.render(pass: 3, onto: Film(width: r.width, height: r.height))
      for y in 0..<r.height {
        for x in 0..<r.width {
          #expect(film.mean(x: x, y: y) == r.sample(x: x, y: y, pass: 3), "pixel \(x), \(y)")
        }
      }
    }

    @Test func anotherPassGivesOtherSamples() {
      let r = Self.renderer()
      let a = (0..<r.width).map { r.sample(x: $0, y: 8, pass: 0) }
      let b = (0..<r.width).map { r.sample(x: $0, y: 8, pass: 1) }
      #expect(a != b)
    }

    // MARK: the film

    @Test func theFilmAveragesItsPasses() {
      var film = Film(width: 2, height: 3)
      #expect(film.passes == 0)
      #expect(film.mean(x: 1, y: 2) == .zero)  // nothing yet
      film.add(rows: 0..<3, Array(repeating: [1, 2, 3], count: 6))
      film.finishPass()
      film.add(rows: 0..<1, Array(repeating: [3, 2, 1], count: 2))  // two bands make one pass
      film.add(rows: 1..<3, Array(repeating: [3, 2, 1], count: 4))
      film.finishPass()
      #expect(film.passes == 2)
      #expect(film.mean(x: 1, y: 2) == [2, 2, 2])
    }

    @Test func eachPassCountsOnce() async {
      let film = await Self.render(Self.renderer(), passes: 3)
      #expect(film.passes == 3)
    }

    // MARK: color

    @Test func aRedYarnIsRed() async {
      let red = YarnColor.suggested.first { $0.name == "Red" }!
      let c = Self.middle(await Self.render(Self.renderer(red), passes: 16))
      #expect(c.x > c.y && c.x > c.z, "\(c)")
    }

    @Test func whiteIsBrighterThanNavy() async {
      let white = YarnColor(name: "White", red: 1, green: 1, blue: 1)
      let navy = YarnColor.suggested.first { $0.name == "Navy" }!
      let w = Self.middle(await Self.render(Self.renderer(white), passes: 16))
      let n = Self.middle(await Self.render(Self.renderer(navy), passes: 16))
      #expect(w.x + w.y + w.z > n.x + n.y + n.z, "\(w) against \(n)")
    }

    // MARK: the image

    @Test func theImageIsSRGBAtTheFilmsSize() async throws {
      let film = await Self.render(Self.renderer(), passes: 1)
      let image = try #require(film.cgImage())
      #expect(image.width == Self.width && image.height == Self.height)
      #expect(image.colorSpace?.name == CGColorSpace.sRGB)
    }

    @Test func aFilmWithNoPassesIsBlack() throws {
      let image = try #require(Film(width: 4, height: 2).cgImage())
      let b = Self.bytes(image)
      #expect(b.count == 4 * 4 * 2)
      for p in stride(from: 0, to: b.count, by: 4) { #expect(b[p..<p + 3].allSatisfy { $0 == 0 }) }
    }
  }
#endif
