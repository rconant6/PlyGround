// Shared helpers for PlyCore's tests.
@testable import PlyCore

/// Doubles within a tolerance: gauge math is floating point.
func close(_ a: Double, _ b: Double, within tol: Double = 0.01) -> Bool { abs(a - b) <= tol }

#if M2_G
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
#else
/// The spec most sizing tests use: gauge 20/28, 19 × 150 cm, 3 edge stitches, 3 ridges, 200 m skeins.
func testSpec(gauge: Gauge = Gauge(stitchesPer10cm: 20, rowsPer10cm: 28)) -> ScarfSpec {
	ScarfSpec(
		widthCm: 19, lengthCm: 150, edgeStitches: 3, borderRidges: 3,
		gauge: gauge, yarn: Yarn(weight: .worsted, metersPerSkein: 200)
	)
}
#endif
