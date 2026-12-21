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

// MARK: stitch-only shorthands
// Since M4 a chart is generic, a design's cells carry a color, and so do a fabric's stitches. These
// let a test that's only about stitches say so without spelling out the colors.

/// A stitch-only chart: one color, all A.
typealias StitchChart = Chart<Stitch>

/// One cell of a design's chart: the stitch in A.
func cell(_ s: Stitch) -> ColorStitch { ColorStitch(s) }

/// A fabric row's stitches, without their colors.
func stitches(_ row: some Sequence<ColorStitch>) -> [Stitch] { row.map(\.stitch) }
/// Rows of stitches as fabric rows, all in A.
func mainRows(_ rows: [[Stitch]]) -> [[ColorStitch]] { rows.map(Fabric.inMain) }

// MARK: M5

/// The chart each template's standard plans with: the seed, except the shawl (M5), whose chart has to
/// grow, so it takes the library's wedge. The every-template loops use this.
func sampleChart(for kind: Template.Kind) -> StitchChart {
  #if M5_T1
    if kind == .shawl { return shawlWedge }
  #endif
  return .seed
}

/// The templates whose repeat is fixed: every one but the shawl (M5), which needs a growing chart
/// and has no model yet. Loops that size an arbitrary chart, or drape the piece, use this.
var fixedKinds: [Template.Kind] {
  #if M5_T1
    Template.Kind.allCases.filter { $0 != .shawl }
  #else
    Template.Kind.allCases
  #endif
}

#if M5_T1
  /// One half of a top-down triangle shawl in stockinette (the library's wedge, to confirm): row 0
  /// "yo k k yo" adds a stitch at each end of the half, row 1 knits back. The box is the middle two
  /// columns, so each pass of the two rows adds one 2-stitch repeat.
  let shawlWedge = try! StitchChart(
    width: 4, height: 2,
    cells: [.yo, .knit, .knit, .yo] + times(4, [.knit]),
    box: RepeatBox(cols: 1..<3, rows: 0..<2),
  )
#endif
