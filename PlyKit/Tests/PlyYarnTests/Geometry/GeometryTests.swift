// Step Y2's tests (M4.5): the strand's fibers, and the ribbon intersection.
// On a short strand (Support: worsted wool, 4 mm, 20 fibers per ply) so it builds in a blink.
import PlyCore
import Testing
import simd

@testable import PlyYarn

#if M45_Y2
  @Suite("Geometry") struct GeometryTests {
    private let look = testLook()
    private let path = testPath()

    /// Ply 0's angle about the axis at s, from n toward b, on a straight path (n = +y, b = +z).
    private func plyAngle(_ yarn: YarnStructure, at s: Float, path: StrandPath) -> Float {
      let c = YarnGeometry.plyCenter(0, at: s, yarn: yarn, path: path) - path.point(at: s)
      return atan2(c.z, c.y)
    }

    // MARK: the same seed

    @Test func theSameSeedGivesTheSameStrand() {
      let a = testStrand(seed: 7)
      let b = testStrand(seed: 7)
      #expect(a.count == b.count)
      #expect(
        zip(a, b).allSatisfy {
          $0.a == $1.a && $0.b == $1.b && $0.fiber == $1.fiber && $0.index == $1.index
        }
      )
    }

    @Test func anotherSeedDoesnt() {
      let a = testStrand(seed: 7)
      let b = testStrand(seed: 8)
      #expect(!zip(a, b).allSatisfy { $0.a == $1.a && $0.b == $1.b })
    }

    // MARK: counts and order

    @Test func coreFibersThenFlyaways() {
      let segs = testStrand()
      let steps = Int(path.lengthMm / look.segmentMm)  // 26
      let core = worstedWool.plies * look.fibersPerPly  // 60 fibers
      let flyaways = Int((look.flyawaysPerMm * path.lengthMm).rounded())  // 6
      #expect(segs.count == core * steps + flyaways * 8)
      // Fiber ids count up from 0, each fiber's segments in order from 0.
      for f in 0..<core {
        let mine = segs[(f * steps)..<((f + 1) * steps)]
        #expect(mine.allSatisfy { $0.fiber == UInt32(f) })
        #expect(mine.map(\.index) == (0..<UInt32(steps)).map { $0 })
      }
      for k in 0..<flyaways {
        let mine = segs[(core * steps + k * 8)..<(core * steps + (k + 1) * 8)]
        #expect(mine.allSatisfy { $0.fiber == UInt32(core + k) })
        #expect(mine.map(\.index) == Array(0..<8))
      }
    }

    @Test func eachFiberIsJoinedEndToEnd() {
      let segs = testStrand()
      for (s, next) in zip(segs, segs.dropFirst()) where s.fiber == next.fiber {
        #expect(s.b == next.a)
      }
    }

    @Test func everySegmentHasTheFiberRadius() {
      let rf = YarnGeometry.fiberRadius(worstedWool, look: look)
      // plyRadius × √(0.6 / 20)
      #expect(close(rf, YarnGeometry.plyRadius(worstedWool) * (0.6 / 20 as Float).squareRoot()))
      #expect(testStrand().allSatisfy { $0.radius == rf })
    }

    // MARK: inside the yarn

    @Test func coreFibersStayInsideTheirPlyAndTheYarn() {
      let segs = testStrand()
      let core = UInt32(worstedWool.plies * look.fibersPerPly)
      let yarnRadius = Float(worstedWool.diameterMm) / 2
      let rp = YarnGeometry.plyRadius(worstedWool)
      for seg in segs where seg.fiber < core {
        let ply = Int(seg.fiber) / look.fibersPerPly
        for (p, i) in [(seg.a, seg.index), (seg.b, seg.index + 1)] {
          let s = coreS(i, path: path, look: look)
          let axis = path.point(at: s)
          let center = YarnGeometry.plyCenter(ply, at: s, yarn: worstedWool, path: path)
          #expect(simd_distance(p, axis) <= yarnRadius + 1e-4)
          #expect(simd_distance(p, center) <= rp + 1e-4)
        }
      }
    }

    @Test func nothingGoesThroughTheCard() {
      let segs = testStrand()
      let core = UInt32(worstedWool.plies * look.fibersPerPly)
      let rf = YarnGeometry.fiberRadius(worstedWool, look: look)
      for seg in segs {
        if seg.fiber < core {
          #expect(seg.a.z > -1e-4 && seg.b.z > -1e-4)
        } else {
          // A flyaway starts on its ply's surface; every step after is held at least a fiber radius up.
          #expect(seg.a.z > -1e-4)
          #expect(seg.b.z >= rf)
        }
      }
    }

    // MARK: plies

    @Test func plyRadiusPacksThePlies() {
      let yarnRadius = Float(worstedWool.diameterMm) / 2
      var y = worstedWool
      y.plies = 1
      #expect(close(YarnGeometry.plyRadius(y), yarnRadius))
      y.plies = 2
      #expect(close(YarnGeometry.plyRadius(y), yarnRadius / 2))
      y.plies = 3
      #expect(close(YarnGeometry.plyRadius(y), 0.4641 * yarnRadius, within: 1e-4))
    }

    @Test func threePliesAre120DegreesApart() {
      let p = straightPath()
      let c = (0..<3).map {
        simd_normalize(
          YarnGeometry.plyCenter($0, at: 0.7, yarn: worstedWool, path: p) - p.point(at: 0.7)
        )
      }
      for (a, b) in [(c[0], c[1]), (c[1], c[2]), (c[2], c[0])] {
        #expect(close(simd_dot(a, b), -0.5, within: 1e-4))  // cos 120°
      }
    }

    @Test func aSinglePlySitsOnTheAxis() {
      var y = worstedWool
      y.plies = 1
      let p = straightPath(y)
      #expect(close(YarnGeometry.plyCenter(0, at: 1, yarn: y, path: p), p.point(at: 1)))
    }

    // MARK: twist

    @Test func zPlyingTurnsFromNTowardB() {
      var y = worstedWool
      y.plyTwist = .z
      let p = straightPath(y, length: 60)
      let turnsPerMm = Float(y.twistPerCm) / 10
      // A quarter turn along: +90°.
      let quarter = 1 / (4 * turnsPerMm)
      #expect(close(plyAngle(y, at: 0, path: p), 0, within: 1e-4))
      #expect(close(plyAngle(y, at: quarter, path: p), .pi / 2, within: 1e-3))
      // One whole turn in 1 / turnsPerMm mm.
      #expect(close(plyAngle(y, at: 4 * quarter, path: p), 0, within: 1e-3))
    }

    @Test func sPlyingTurnsTheOtherWay() {
      let p = straightPath(worstedWool, length: 60)  // the standard build is plied S
      let quarter = 1 / (4 * Float(worstedWool.twistPerCm) / 10)
      #expect(close(plyAngle(worstedWool, at: quarter, path: p), -.pi / 2, within: 1e-3))
    }

    @Test(arguments: [Twist.s, .z])
    func theSinglesTurnAgainstThePlies(_ plied: Twist) {
      var y = worstedWool
      y.plyTwist = plied
      let p = straightPath(y)
      let segs = YarnGeometry.strand(y, look: look, path: p, seed: 3)
      // Ply 0's fiber farthest from the ply's center, so its angle about the center is well defined.
      let firstPoints = (0..<look.fibersPerPly).map { f in segs.first { $0.fiber == UInt32(f) }! }
      let fiber = firstPoints.max {
        let c = YarnGeometry.plyCenter(0, at: coreS(0, path: p, look: look), yarn: y, path: p)
        return simd_distance($0.a, c) < simd_distance($1.a, c)
      }!.fiber
      // Each step's angle about the ply's center moves the singles' way.
      for seg in segs where seg.fiber == fiber {
        let s0 = coreS(seg.index, path: p, look: look)
        let s1 = coreS(seg.index + 1, path: p, look: look)
        let a = seg.a - YarnGeometry.plyCenter(0, at: s0, yarn: y, path: p)
        let b = seg.b - YarnGeometry.plyCenter(0, at: s1, yarn: y, path: p)
        let turn = simd_cross(SIMD3(0, a.y, a.z), SIMD3(0, b.y, b.z)).x  // + is from n toward b
        #expect(turn * Float(y.singlesTwist.sign) > 0)
      }
    }

    // MARK: the path

    @Test func thePathLiesOnTheCardAtTheYarnsRadius() {
      for s in stride(from: path.range.lowerBound, through: path.range.upperBound, by: 0.5) {
        #expect(path.point(at: s).z == path.radiusMm)
        let (t, n, b) = path.frame(at: s)
        #expect(b == [0, 0, 1])
        #expect(close(simd_cross(t, n), b))  // right-handed
        #expect(close(simd_dot(t, n), 0))
      }
      #expect(path.range == -2...2)
    }

    // MARK: the ribbon

    /// One fiber from (0, 0, 0) to (1, 0, 0), radius 0.1.
    private let segment = FiberSegment(
      a: [0, 0, 0],
      b: [1, 0, 0],
      radius: 0.1,
      fiber: 0,
      index: 0,
    )

    private func down(atX x: Float, y: Float) -> Ray {
      Ray(origin: [x, y, 5], direction: [0, 0, -1])
    }

    @Test func aRayDownThroughTheAxisHitsDeadCenter() throws {
      let hit = try #require(segment.intersect(down(atX: 0.5, y: 0), tMin: 0, tMax: 100))
      #expect(close(hit.t, 5))
      #expect(close(hit.h, 0))
    }

    @Test func halfARadiusAcrossIsHalfwayToTheEdge() throws {
      // Seen from above, the frame's y is +y: h is + on that side, − on the other.
      let plus = try #require(segment.intersect(down(atX: 0.5, y: 0.05), tMin: 0, tMax: 100))
      let minus = try #require(segment.intersect(down(atX: 0.5, y: -0.05), tMin: 0, tMax: 100))
      #expect(close(plus.h, 0.5, within: 1e-4))
      #expect(close(minus.h, -0.5, within: 1e-4))
    }

    @Test func outsideTheRadiusOrPastTheEndMisses() {
      #expect(segment.intersect(down(atX: 0.5, y: 0.11), tMin: 0, tMax: 100) == nil)
      #expect(segment.intersect(down(atX: 1.2, y: 0), tMin: 0, tMax: 100) == nil)
    }

    @Test func behindTMinOrPastTMaxMisses() {
      #expect(segment.intersect(down(atX: 0.5, y: 0), tMin: 6, tMax: 100) == nil)
      #expect(segment.intersect(down(atX: 0.5, y: 0), tMin: 0, tMax: 4) == nil)
    }

    @Test func aRayAlongTheFiberHitsOnlyWithinTheRadius() {
      let inside = Ray(origin: [-1, 0.05, 0], direction: [1, 0, 0])
      let outside = Ray(origin: [-1, 0.2, 0], direction: [1, 0, 0])
      #expect(segment.intersect(inside, tMin: 0, tMax: 100) != nil)
      #expect(segment.intersect(outside, tMin: 0, tMax: 100) == nil)
    }

    @Test func boundsHoldTheRibbon() {
      let b = segment.bounds
      #expect(close(b.lo, [-0.1, -0.1, -0.1]) && close(b.hi, [1.1, 0.1, 0.1]))
      #expect(close(segment.tangent, [1, 0, 0]))
    }
  }
#endif
