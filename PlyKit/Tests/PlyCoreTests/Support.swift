// Shared helpers for PlyCore's tests.
@testable import PlyCore

/// Doubles within a tolerance: gauge math is floating point.
func close(_ a: Double, _ b: Double, within tol: Double = 0.01) -> Bool { abs(a - b) <= tol }

/// The spec most sizing tests use: gauge 20/28, 19 × 150 cm, 3 edge stitches, 3 ridges, 200 m skeins.
func testSpec(gauge: Gauge = Gauge(stitchesPer10cm: 20, rowsPer10cm: 28)) -> ScarfSpec {
	ScarfSpec(
		widthCm: 19, lengthCm: 150, edgeStitches: 3, borderRidges: 3,
		gauge: gauge, yarn: Yarn(weight: .worsted, metersPerSkein: 200)
	)
}
