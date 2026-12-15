// Shared helpers for PlyYarn's tests. The tests use a short strand with few fibers and tiny images,
// so `test` stays fast in a Debug build.
import PlyCore
import simd

@testable import PlyYarn

/// Two floats within a tolerance: the tracer is Float.
func close(_ a: Float, _ b: Float, within tol: Float = 1e-5) -> Bool { abs(a - b) <= tol }

/// Two vectors within a tolerance, component by component.
func close(_ a: SIMD3<Float>, _ b: SIMD3<Float>, within tol: Float = 1e-5) -> Bool {
  simd_reduce_max(simd_abs(a - b)) <= tol
}

/// A worsted wool's standard build: 3 plies, plied S, 2.82 mm.
let worstedWool = YarnStructure.standard(.worsted)

/// A direction uniform over the sphere, from two uniforms.
func uniformSphere(_ u: SIMD2<Float>) -> SIMD3<Float> {
  let z = 1 - 2 * u.x
  let r = max(0, 1 - z * z).squareRoot()
  let phi = 2 * Float.pi * u.y
  return [r * cos(phi), r * sin(phi), z]
}

#if M45_Y2
  /// The standard look for `fiber`, cut to 20 fibers per ply: enough to test, quick to build.
  func testLook(_ fiber: Fiber = .wool) -> FiberLook {
    var look = FiberLook.standard(fiber)
    look.fibersPerPly = 20
    return look
  }

  /// A 4 mm strand lying on the card, with a gentle S (0.2 mm swing) so its frame still turns.
  func testPath(_ yarn: YarnStructure = worstedWool) -> StrandPath {
    StrandPath(lengthMm: 4, amplitudeMm: 0.2, radiusMm: Float(yarn.diameterMm) / 2)
  }

  /// A straight strand: its frame is the same everywhere (t = +x, n = +y, b = +z), so angles about
  /// the axis read straight off y and z.
  func straightPath(_ yarn: YarnStructure = worstedWool, length: Float = 4) -> StrandPath {
    StrandPath(lengthMm: length, amplitudeMm: 0, radiusMm: Float(yarn.diameterMm) / 2)
  }

  /// The test strand's segments: worsted wool, 20 fibers per ply, 4 mm.
  func testStrand(seed: UInt64 = 7) -> [FiberSegment] {
    YarnGeometry.strand(worstedWool, look: testLook(), path: testPath(), seed: seed)
  }

  /// The s at a core fiber's `i`th point: points are evenly spaced in x along the path.
  func coreS(_ i: UInt32, path: StrandPath, look: FiberLook) -> Float {
    let steps = Int(path.lengthMm / look.segmentMm)
    return path.range.lowerBound + Float(i) * path.lengthMm / Float(steps)
  }
#endif
