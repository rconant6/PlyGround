// Step G1's tests (M6): the shared structs match the shader's sizes, the grid builder makes the
// right shape with outward normals, and the orbit camera's matrices put things where Metal expects.
import Testing
import simd

@testable import PlyRender

#if M6_G1

  @Suite("Model math")
  struct ModelMathTests {
    // MARK: the shared structs

    @Test func theSharedStructsMatchTheShaders() {
      // ModelShaders.metal: float3, float3, float2 (each float3 takes 16), padded to 16.
      #expect(MemoryLayout<ModelVertex>.stride == 48)
      // float4x4 then two float3s.
      #expect(MemoryLayout<ModelUniforms>.stride == 96)
    }

    // MARK: the grid

    /// A flat 3 × 4 grid in the x-z plane, 1 cm cells: rows go toward +z, columns toward +x.
    private func flat() -> Mesh {
      Mesh.grid(rows: 3, columns: 4, wraps: false) { i, j in
        (SIMD3(Float(j), 0, Float(i)), SIMD2(Float(j) / 4, Float(i) / 3))
      }
    }

    /// A tube of radius 2, 4 high, built as the drapes build theirs: θ from the back, counterclockwise
    /// from above, rows going up.
    private func tube(columns: Int = 16) -> Mesh {
      Mesh.grid(rows: 4, columns: columns, wraps: true) { i, j in
        let th = 2 * Float.pi * Float(j) / Float(columns)
        return (SIMD3(2 * sin(th), Float(i), -2 * cos(th)), SIMD2(Float(j) / Float(columns), 0))
      }
    }

    @Test func aGridHasEveryPointAndTwoTrianglesACell() {
      let m = flat()
      #expect(m.vertices.count == 4 * 5)  // (rows + 1) × (columns + 1)
      #expect(m.indices.count == 6 * 3 * 4)
      #expect(m.indices.allSatisfy { Int($0) < m.vertices.count })
      // Vertex (i, j) is index i × (columns + 1) + j: row 2's column 3 is at (3, 0, 2).
      #expect(close(m.vertices[2 * 5 + 3].position, SIMD3(3, 0, 2)))
    }

    @Test func everyTriangleIsARealTriangle() {
      // No two corners of a triangle the same vertex: the index pattern doesn't fold a cell.
      let m = flat()
      for t in stride(from: 0, to: m.indices.count, by: 3) {
        let a = m.indices[t]
        let b = m.indices[t + 1]
        let c = m.indices[t + 2]
        #expect(a != b && b != c && a != c)
      }
    }

    @Test func appendShiftsTheSecondMeshsIndices() {
      var m = flat()
      let first = m.vertices.count
      let other = flat()
      m.append(other)
      #expect(m.vertices.count == 2 * first)
      #expect(m.indices.count == 2 * other.indices.count)
      // The appended triangles name the appended vertices, not the first mesh's.
      #expect(
        Array(m.indices.suffix(other.indices.count)) == other.indices.map { $0 + UInt32(first) }
      )
    }

    @Test func aFlatGridsNormalsAreUnitAndStraightUp() {
      // cross(rows' direction +z, columns' direction +x) = +y.
      for v in flat().vertices {
        #expect(close(length(v.normal), 1))
        #expect(close(v.normal, SIMD3(0, 1, 0)), "\(v.normal)")
      }
    }

    @Test func aTubesNormalsPointOutward() {
      for v in tube().vertices {
        let out = normalize(SIMD3(v.position.x, 0, v.position.z))
        #expect(dot(v.normal, out) > 0.99, "at \(v.position): \(v.normal)")
      }
    }

    @Test func theSeamsTwoVerticesShareANormal() {
      // Column 16 is column 0 again: its own vertex (the uv differs), the same normal.
      let m = tube()
      for i in 0...4 {
        let a = m.vertices[i * 17]
        let b = m.vertices[i * 17 + 16]
        #expect(close(a.position, b.position, within: 1e-5))
        #expect(close(a.normal, b.normal, within: 1e-5))
        #expect(a.uv.x == 0 && b.uv.x == 1)
      }
    }

    @Test func boundsHoldEveryVertex() {
      let m = tube()
      let (lo, hi) = m.bounds
      #expect(close(lo, SIMD3(-2, 0, -2), within: 1e-5))
      #expect(close(hi, SIMD3(2, 4, 2), within: 1e-5))
      #expect(Mesh().bounds.lo == .zero && Mesh().bounds.hi == .zero)
    }

    // MARK: the camera

    private let camera = OrbitCamera(target: SIMD3(1, 2, 3), yaw: 0.4, pitch: 0.2, distance: 80)

    /// A point through the camera into clip space, after the divide: x and y in −1…1, depth 0…1.
    private func clip(_ p: SIMD3<Float>, _ c: OrbitCamera, aspect: Float = 1.5) -> SIMD3<Float> {
      let q = c.viewProjection(aspect: aspect) * SIMD4(p, 1)
      return SIMD3(q.x, q.y, q.z) / q.w
    }

    @Test func theEyeIsDistanceFromTheTarget() {
      #expect(close(simd_distance(camera.eye, camera.target), 80, within: 1e-3))
      // yaw 0, pitch 0 is straight in front: +z from the target.
      let front = OrbitCamera(target: .zero, yaw: 0, pitch: 0, distance: 10)
      #expect(close(front.eye, SIMD3(0, 0, 10)))
    }

    @Test func theTargetIsInTheMiddleOfTheView() {
      let c = clip(camera.target, camera)
      #expect(close(c.x, 0, within: 1e-4) && close(c.y, 0, within: 1e-4))
      #expect(c.z > 0 && c.z < 1)
    }

    @Test func nearIsDepthZeroAndFarIsDepthOne() {
      // Metal's clip space: depth runs 0…1 (OpenGL's −1…1 would put near at −1).
      let forward = normalize(camera.target - camera.eye)
      let atNear = clip(camera.eye + OrbitCamera.near * forward, camera)
      let atFar = clip(camera.eye + OrbitCamera.far * forward, camera)
      #expect(close(atNear.z, 0, within: 1e-4), "near \(atNear.z)")
      #expect(close(atFar.z, 1, within: 1e-4), "far \(atFar.z)")
    }

    @Test func theViewIsRightHandedWithYUp() {
      // From the front (yaw 0), a point to +x is right of center and one to +y is above.
      let front = OrbitCamera(target: .zero, yaw: 0, pitch: 0, distance: 50)
      #expect(clip(SIMD3(5, 0, 0), front).x > 0)
      #expect(clip(SIMD3(0, 5, 0), front).y > 0)
    }

    @Test(arguments: [Float(2), 0.5])
    func framingKeepsTheWholeBoxInView(aspect: Float) {
      let lo = SIMD3<Float>(-20, -50, -11)
      let hi = SIMD3<Float>(20, 34, 14)
      let c = OrbitCamera.framing(lo: lo, hi: hi, aspect: aspect)
      #expect(close(c.target, (lo + hi) / 2))
      for corner in 0..<8 {
        let p = SIMD3(
          corner & 1 == 0 ? lo.x : hi.x,
          corner & 2 == 0 ? lo.y : hi.y,
          corner & 4 == 0 ? lo.z : hi.z,
        )
        let q = clip(p, c, aspect: aspect)
        #expect(abs(q.x) < 1 && abs(q.y) < 1 && q.z > 0 && q.z < 1, "corner \(p) → \(q)")
      }
    }

    @Test func framingLooksFromAThreeQuarterAngleSlightlyAbove() {
      // The sphere fits from any side, so the test above can't see the angles: pin them here.
      // 25° round and 12° up, in radians: a degree count passed as radians fails both.
      let c = OrbitCamera.framing(lo: SIMD3(-20, -50, -11), hi: SIMD3(20, 34, 14), aspect: 1.5)
      #expect(close(c.yaw, 25 * .pi / 180))
      #expect(close(c.pitch, 12 * .pi / 180))
      #expect(abs(c.pitch) < OrbitCamera.pitchLimit)
      // So the eye is in front (+z), off to the right (+x) and above (+y) the target.
      let toEye = c.eye - c.target
      #expect(toEye.z > 0 && toEye.x > 0 && toEye.y > 0, "eye offset \(toEye)")
    }

    @Test func orbitingStopsShortOfStraightUpOrDown() {
      var c = camera
      c.orbit(byPoints: SIMD2(0, -10_000))
      #expect(close(c.pitch, OrbitCamera.pitchLimit))
      c.orbit(byPoints: SIMD2(0, 10_000))
      #expect(close(c.pitch, -OrbitCamera.pitchLimit))
      // Sideways turns freely: 100 points is 1 radian.
      let before = c.yaw
      c.orbit(byPoints: SIMD2(100, 0))
      #expect(close(c.yaw, before - 1))
    }

    @Test func zoomingStopsAtClosestAndFarthest() {
      var c = camera
      c.zoom(by: 1000, farthest: 300)
      #expect(c.distance == OrbitCamera.closest)
      c.zoom(by: 0.001, farthest: 300)
      #expect(c.distance == 300)
      c.zoom(by: 2, farthest: 300)
      #expect(close(c.distance, 150))
    }
  }

#endif
