// Shared helpers for PlyCore's tests.
@testable import PlyCore

/// Doubles within a tolerance: gauge math is floating point.
func close(_ a: Double, _ b: Double, within tol: Double = 0.01) -> Bool { abs(a - b) <= tol }

/// The gauge most sizing tests use: 20 sts and 28 rows per 10 cm (round numbers, easy to check by hand).
let testGauge = Gauge(stitchesPer10cm: 20, rowsPer10cm: 28)

/// Materials for the sizing tests: `gauge` (default testGauge) and 200 m worsted skeins.
func testMaterials(gauge: Gauge = testGauge) -> Materials {
  Materials(gauge: gauge, yarn: Yarn(weight: .worsted, metersPerSkein: 200))
}

/// The spec most scarf tests use: 19 × 150 cm, 3 edge stitches, 3 ridges.
func testSpec() -> ScarfSpec {
  ScarfSpec(widthCm: 19, lengthCm: 150, edgeStitches: 3, borderRidges: 3)
}

/// Worsted at its typical gauge (18 sts, 24 rows per 10 cm) with 200 m skeins: the R-step worked examples.
let worsted = Materials.standard

/// `stitches` repeated `n` times end to end: [k, k2tog] × 3 reads like a pattern's "*k1, k2tog; rep".
func times(_ n: Int, _ stitches: [Stitch]) -> [Stitch] {
  Array(repeating: stitches, count: n).flatMap { $0 }
}

// MARK: M4's bridges
// M4 changes the chart's type (C1), the design's cells (C3) and the fabric's stitches (C4). These
// let the same test read correctly before and after each step. After M4, keep the #if branches
// and drop the #else ones.

#if M4_C1
  /// A stitch-only chart: one color, all A. Chart is generic from C1.
  typealias StitchChart = Chart<Stitch>
#else
  typealias StitchChart = Chart
#endif

#if M4_C3
  /// One cell of a design's chart: the stitch in A.
  func cell(_ s: Stitch) -> ColorStitch { ColorStitch(s) }
#else
  func cell(_ s: Stitch) -> Stitch { s }
#endif

#if M4_C4
  /// A fabric row's stitches, without their colors.
  func stitches(_ row: some Sequence<ColorStitch>) -> [Stitch] { row.map(\.stitch) }
  /// Rows of stitches as fabric rows, all in A.
  func mainRows(_ rows: [[Stitch]]) -> [[ColorStitch]] { rows.map(Fabric.inMain) }
#else
  func stitches(_ row: some Sequence<Stitch>) -> [Stitch] { Array(row) }
  func mainRows(_ rows: [[Stitch]]) -> [[Stitch]] { rows }
#endif
