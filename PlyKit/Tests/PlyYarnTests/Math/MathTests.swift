// Step Y1's tests (M4.5): PCG32, the fiber frame, and the box's slab test.
// The PCG32 outputs are the reference implementation's (pcg-random.org, pcg32-demo), checked against its C.
import Testing
import simd

@testable import PlyYarn

#if M45_Y1
  @Suite("Math") struct MathTests {
    // MARK: PCG32

    @Test func pcgMatchesTheReference() {
      var rng = PCG32(seed: 42, stream: 54)
      let first6 = (0..<6).map { _ in rng.next() }
      #expect(
        first6 == [0xa15c_02b7, 0x7b47_f409, 0xba1d_3330, 0x83d2_f293, 0xbfa4_784b, 0xcbed_606e]
      )
    }

    @Test func floatsStayInZeroToOneWithAMeanOfAHalf() {
      var rng = PCG32(seed: 1, stream: 2)
      var sum: Double = 0
      for _ in 0..<100_000 {
        let u = rng.float()
        #expect(u >= 0 && u < 1)
        sum += Double(u)
      }
      #expect(abs(sum / 100_000 - 0.5) < 0.01)
    }

    @Test func streamsWithTheSameSeedDiffer() {
      var a = PCG32(seed: 9, stream: 1)
      var b = PCG32(seed: 9, stream: 2)
      #expect((0..<4).map { _ in a.next() } != (0..<4).map { _ in b.next() })
    }

    @Test func theSameSeedAndStreamRepeat() {
      var a = PCG32(seed: 9, stream: 1)
      var b = PCG32(seed: 9, stream: 1)
      #expect((0..<4).map { _ in a.next() } == (0..<4).map { _ in b.next() })
    }

    // MARK: Frame

    static let fibers: [(SIMD3<Float>, SIMD3<Float>)] = [
      ([1, 0, 0], [0, 0, 1]),  // along x, seen from above
      ([1, 2, 0.5], [-0.3, 0.2, 1]),  // a slanted fiber
      ([0, 0, 3], [1, 1, 0.2]),  // a fiber standing up
    ]

    @Test(arguments: fibers.indices)
    func aFiberFrameIsOrthonormalAndRightHanded(_ i: Int) {
      let (tangent, wo) = Self.fibers[i]
      let f = Frame(fiber: tangent, toward: wo)
      for v in [f.x, f.y, f.z] { #expect(close(simd_length(v), 1)) }
      #expect(
        close(simd_dot(f.x, f.y), 0) && close(simd_dot(f.y, f.z), 0)
          && close(simd_dot(f.z, f.x), 0)
      )
      #expect(close(simd_cross(f.x, f.y), f.z))  // right-handed
      #expect(close(f.x, simd_normalize(tangent)))  // x runs along the fiber
    }

    @Test(arguments: fibers.indices)
    func theFrameFacesTheOutgoingDirection(_ i: Int) {
      let (tangent, wo) = Self.fibers[i]
      let f = Frame(fiber: tangent, toward: wo)
      #expect(close(simd_dot(f.z, simd_normalize(tangent)), 0))  // z is across the fiber
      #expect(simd_dot(f.z, wo) > 0)  // on wo's side
      #expect(close(f.local(simd_normalize(wo)).y, 0))  // wo has no y part: the ribbon faces it
    }

    @Test(arguments: fibers.indices)
    func worldUndoesLocal(_ i: Int) {
      let (tangent, wo) = Self.fibers[i]
      let f = Frame(fiber: tangent, toward: wo)
      let v = SIMD3<Float>(0.3, -1.2, 2.5)
      #expect(close(f.world(f.local(v)), v))
    }

    @Test func lookingStraightAlongAFiberStillGivesAFrame() {
      let f = Frame(fiber: [0, 0, 1], toward: [0, 0, 1])
      for v in [f.x, f.y, f.z] { #expect(close(simd_length(v), 1)) }
      #expect(close(simd_cross(f.x, f.y), f.z))
    }

    // MARK: AABB

    private let box = AABB([0, 0, 0], [1, 1, 1])

    private func hits(
      _ origin: SIMD3<Float>,
      _ dir: SIMD3<Float>,
      tMin: Float = 0,
      tMax: Float = 100,
    )
      -> Bool
    {
      let ray = Ray(origin: origin, direction: simd_normalize(dir))
      return box.hit(ray, inverse: 1 / ray.direction, tMin: tMin, tMax: tMax)
    }

    @Test func aRayThroughTheBoxHitsIt() {
      #expect(hits([-1, -1, -1], [1, 1, 1]))
    }

    @Test func aRayBesideTheBoxMisses() {
      #expect(!hits([-1, 2, 0.5], [1, 0, 0.01]))
    }

    @Test func aBoxBehindTMinOrPastTMaxIsMissed() {
      #expect(!hits([-5, 0.5, 0.5], [1, 0, 0.01], tMin: 7))  // the box is at t 5…6
      #expect(!hits([-5, 0.5, 0.5], [1, 0, 0.01], tMax: 4))
      #expect(hits([-5, 0.5, 0.5], [1, 0, 0.01], tMin: 5.5, tMax: 5.6))  // starting inside
    }

    @Test func anAxisAlignedRayHits() {
      // Zero y and z components: their inverse is ±∞, which the min and max handle.
      #expect(hits([-1, 0.5, 0.5], [1, 0, 0]))
      #expect(!hits([-1, 1.5, 0.5], [1, 0, 0]))
    }

    @Test func theUnionAndItsIdentity() {
      let u = AABB.empty.union(box).union(AABB([2, -1, 0], [3, 0, 0]))
      #expect(u.lo == [0, -1, 0] && u.hi == [3, 1, 1])
      #expect(u.longestAxis == 0)
      #expect(close(u.centroid, [1.5, 0, 0.5]))
      let p = box.padded(by: 0.5)
      #expect(p.lo == [-0.5, -0.5, -0.5] && p.hi == [1.5, 1.5, 1.5])
    }
  }
#endif
