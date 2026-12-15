// Step Y3's tests (M4.5): the BVH finds exactly what a loop over every segment finds.
import Testing
import simd

@testable import PlyYarn

#if M45_Y3
  @Suite("BVH") struct BVHTests {
    /// The nearest hit by checking every segment: what the BVH must agree with.
    private func bruteForce(_ ray: Ray, _ segments: [FiberSegment], tMin: Float, tMax: Float)
      -> (segment: UInt32, t: Float, h: Float)?
    {
      var best: (segment: UInt32, t: Float, h: Float)? = nil
      var far = tMax
      for (k, seg) in segments.enumerated() {
        if let skip = ray.skip, seg.fiber == skip.fiber, skip.segments.contains(seg.index) {
          continue
        }
        if let (t, h) = seg.intersect(ray, tMin: tMin, tMax: far) {
          best = (UInt32(k), t, h)
          far = t
        }
      }
      return best
    }

    /// A straight fiber of 20 segments, each 1 mm along x, radius 0.1.
    private let rod: [FiberSegment] = (0..<20).map {
      FiberSegment(
        a: [Float($0), 0, 0],
        b: [Float($0 + 1), 0, 0],
        radius: 0.1,
        fiber: 4,
        index: UInt32($0),
      )
    }

    @Test func theBVHAgreesWithBruteForce() {
      let segs = testStrand()
      let bvh = BVH(segs)
      let box = segs.reduce(AABB.empty) { $0.union($1.bounds) }
      var rng = PCG32(seed: 11, stream: 3)
      var hits = 0
      for _ in 0..<500 {
        // From a point above and around the strand, toward a point inside its box.
        let from =
          box.centroid + SIMD3(rng.float() * 8 - 4, rng.float() * 8 - 4, 3 + rng.float() * 3)
        let to = box.lo + (box.hi - box.lo) * SIMD3(rng.float(), rng.float(), rng.float())
        let ray = Ray(origin: from, direction: simd_normalize(to - from))
        let fast = bvh.intersect(ray, segs, tMin: 1e-4, tMax: .infinity)
        let slow = bruteForce(ray, segs, tMin: 1e-4, tMax: .infinity)
        #expect(fast?.t == slow?.t)
        if let f = fast, let s = slow, f.segment != s.segment {
          // A tie: a ray through the joint of two segments of one fiber meets both at the same t,
          // and the BVH and the loop try them in different orders. Either is right.
          let (a, b) = (segs[Int(f.segment)], segs[Int(s.segment)])
          #expect(a.fiber == b.fiber && (a.index == b.index + 1 || b.index == a.index + 1))
        } else {
          #expect(fast?.segment == slow?.segment)
          #expect(fast?.h == slow?.h)
        }
        if fast != nil { hits += 1 }
      }
      #expect(hits > 100)  // the rays really do meet the strand
    }

    @Test func everySegmentIsInExactlyOneSmallLeaf() {
      let segs = testStrand()
      let bvh = BVH(segs)
      var seen: [UInt32] = []
      for node in bvh.nodes where node.count > 0 {
        #expect(node.count <= UInt32(BVH.leafSize))
        seen += bvh.order[Int(node.start)..<Int(node.start + node.count)]
      }
      #expect(seen.sorted() == (0..<UInt32(segs.count)).map { $0 })
    }

    @Test func everyBoxHoldsWhatsUnderIt() {
      let segs = testStrand()
      let bvh = BVH(segs)
      func holds(_ outer: AABB, _ inner: AABB) -> Bool {
        all(outer.lo .<= inner.lo) && all(outer.hi .>= inner.hi)
      }
      for (i, node) in bvh.nodes.enumerated() {
        if node.count > 0 {
          for k in bvh.order[Int(node.start)..<Int(node.start + node.count)] {
            #expect(holds(node.box, segs[Int(k)].bounds))
          }
        } else {
          #expect(holds(node.box, bvh.nodes[i + 1].box))  // the left child is the next node
          #expect(holds(node.box, bvh.nodes[Int(node.right)].box))
        }
      }
    }

    @Test func aSkippedRunIsNeverHit() throws {
      let bvh = BVH(rod)
      let skip = Ray.Skip(fiber: 4, segments: 3...7)
      // Straight down onto segment 5's middle: skipped, and nothing else is under it.
      let onFive = Ray(origin: [5.5, 0, 5], direction: [0, 0, -1], skip: skip)
      #expect(bvh.intersect(onFive, rod, tMin: 1e-4, tMax: .infinity) == nil)
      // Along the rod from inside segment 5: 3…7 are skipped, so the first hit is 8.
      let along = Ray(origin: [5.5, 0.02, 0], direction: [1, 0, 0], skip: skip)
      #expect(try #require(bvh.intersect(along, rod, tMin: 1e-4, tMax: .infinity)).segment == 8)
      // Segment 10 is still there.
      let onTen = Ray(origin: [10.5, 0, 5], direction: [0, 0, -1], skip: skip)
      #expect(try #require(bvh.intersect(onTen, rod, tMin: 1e-4, tMax: .infinity)).segment == 10)
    }

    @Test func anotherFibersSkipChangesNothing() throws {
      let bvh = BVH(rod)
      let ray = Ray(
        origin: [5.5, 0, 5],
        direction: [0, 0, -1],
        skip: .init(fiber: 9, segments: 0...19),
      )
      #expect(try #require(bvh.intersect(ray, rod, tMin: 1e-4, tMax: .infinity)).segment == 5)
    }

    @Test func anEmptyBVHNeverHits() {
      let bvh = BVH([])
      let ray = Ray(origin: [0, 0, 5], direction: [0, 0, -1])
      #expect(bvh.intersect(ray, [], tMin: 0, tMax: .infinity) == nil)
    }
  }
#endif
