// Step P6's tests.
import Testing
@testable import PlyCore

#if M2_G
// M2 (G2): gauge and yarn come from Materials. Same numbers as M1.
@Suite("Scarf") struct ScarfTests {
	let body4x4 = try! Chart(width: 4, height: 4)

	@Test func sizingRoundsToWholeRepeats() throws {
		// 20 sts/10 cm × 19 cm = 38; minus 2 × 3 edge = 32; ÷ 4 = 8 repeats.
		let p = try testSpec().plan(body: body4x4, materials: testMaterials())
		#expect(p.repeatsAcross == 8)
		#expect(p.castOn == 38)
	}

	@Test func swappingToBulkyResizes() throws {
		// 13.5 × 1.9 = 25.65; minus 6 = 19.65; ÷ 4 = 4.91 → 5 repeats → 26.
		let p = try testSpec().plan(body: body4x4, materials: testMaterials(gauge: YarnWeight.bulky.typicalGauge))
		#expect(p.repeatsAcross == 5)
		#expect(p.castOn == 26)
	}

	@Test func lengthAndBorders() throws {
		// 28 rows/10 cm × 150 = 420; borders 6 + 6; (420 − 12) ÷ 4 = 102 repeats.
		let p = try testSpec().plan(body: body4x4, materials: testMaterials())
		#expect(p.borderRows == 6)
		#expect(p.chartHeight == 4)
		#expect(p.repeatsUp == 102)
		#expect(p.totalRows == 420)
	}

	@Test func realSizeAndYarn() throws {
		let p = try testSpec().plan(body: body4x4, materials: testMaterials())
		#expect(close(p.widthCm, 19))
		#expect(close(p.lengthCm, 150))
		// 38 × 420 = 15 960 sts × 0.5 cm × 6 ÷ 100 × 1.1 = 526.68 m → 3 skeins of 200 m.
		#expect(p.yarn.stitches == 15_960)
		#expect(close(p.yarn.meters, 526.68, within: 0.5))
		#expect(p.yarn.skeins == 3)
	}

	@Test func rowsMapToBorderOrChartRow() throws {
		let p = try testSpec().plan(body: body4x4, materials: testMaterials())
		#expect(p.row(at: 0) == .border)
		#expect(p.row(at: 5) == .border)
		#expect(p.row(at: 6) == .body(chartRow: 0))
		#expect(p.row(at: 9) == .body(chartRow: 3))
		#expect(p.row(at: 413) == .body(chartRow: 3))
		#expect(p.row(at: 414) == .border)
		#expect(p.row(at: 419) == .border)
	}

	@Test func tooNarrowStillGetsOneRepeat() throws {
		var spec = testSpec()
		spec.widthCm = 5 // 10 sts − 6 = 4, against a 16-wide chart
		let p = try spec.plan(body: Chart(width: 16, height: 2), materials: testMaterials())
		#expect(p.repeatsAcross == 1)
		#expect(p.castOn == 22)
	}

	@Test func noBorders() throws {
		var spec = testSpec()
		spec.edgeStitches = 0
		spec.borderRidges = 0
		let p = try spec.plan(body: body4x4, materials: testMaterials())
		#expect(p.borderRows == 0)
		#expect(p.castOn == 40) // 38 ÷ 4 = 9.5 rounds to 10 repeats, no edges
		#expect(p.row(at: 0) == .body(chartRow: 0))
	}

	@Test func oddChartHeightStillPlans() throws {
		let p = try testSpec().plan(body: Chart(width: 2, height: 3), materials: testMaterials())
		#expect(p.repeatsUp == 136) // (420 − 12) ÷ 3
		#expect(p.totalRows == 420)
	}

	@Test func invalidSpecsThrow() {
		let body = body4x4
		func plan(_ change: (inout ScarfSpec) -> Void) throws(DesignError) {
			var s = testSpec()
			change(&s)
			_ = try s.plan(body: body, materials: testMaterials())
		}
		#expect(throws: DesignError.invalidSize) { try plan { $0.widthCm = 4 } }
		#expect(throws: DesignError.invalidSize) { try plan { $0.lengthCm = 401 } }
		#expect(throws: DesignError.invalidSize) { try plan { $0.edgeStitches = 21 } }
		#expect(throws: DesignError.invalidSize) { try plan { $0.edgeStitches = -1 } }
		#expect(throws: DesignError.invalidSize) { try plan { $0.borderRidges = 51 } }
	}

	@Test func badMaterialsThrowFromPlan() {
		// plan validates the materials it's given, so a bad gauge can't divide by zero.
		var m = testMaterials()
		m.gauge.stitchesPer10cm = 0
		#expect(throws: DesignError.invalidGauge) { try testSpec().plan(body: body4x4, materials: m) }
		m = testMaterials()
		m.yarn.metersPerSkein = 0
		#expect(throws: DesignError.invalidYarn) { try testSpec().plan(body: body4x4, materials: m) }
	}

	@Test func standardIs20By150() {
		let s = ScarfSpec.standard
		#expect(s.widthCm == 20 && s.lengthCm == 150)
		#expect(s.edgeStitches == 3 && s.borderRidges == 3)
		#expect(s.construction == .flat)
	}
}
#else
@Suite("Scarf") struct ScarfTests {
	let body4x4 = try! Chart(width: 4, height: 4)

	@Test func sizingRoundsToWholeRepeats() throws {
		// 20 sts/10 cm × 19 cm = 38; minus 2 × 3 edge = 32; ÷ 4 = 8 repeats.
		let p = try testSpec().plan(body: body4x4)
		#expect(p.repeatsAcross == 8)
		#expect(p.castOn == 38)
	}

	@Test func swappingToBulkyResizes() throws {
		// 13.5 × 1.9 = 25.65; minus 6 = 19.65; ÷ 4 = 4.91 → 5 repeats → 26.
		let p = try testSpec(gauge: YarnWeight.bulky.typicalGauge).plan(body: body4x4)
		#expect(p.repeatsAcross == 5)
		#expect(p.castOn == 26)
	}

	@Test func lengthAndBorders() throws {
		// 28 rows/10 cm × 150 = 420; borders 6 + 6; (420 − 12) ÷ 4 = 102 repeats.
		let p = try testSpec().plan(body: body4x4)
		#expect(p.borderRows == 6)
		#expect(p.chartHeight == 4)
		#expect(p.repeatsUp == 102)
		#expect(p.totalRows == 420)
	}

	@Test func realSizeAndYarn() throws {
		let p = try testSpec().plan(body: body4x4)
		#expect(close(p.widthCm, 19))
		#expect(close(p.lengthCm, 150))
		// 38 × 420 = 15 960 sts × 0.5 cm × 6 ÷ 100 × 1.1 = 526.68 m → 3 skeins of 200 m.
		#expect(close(p.meters, 526.68, within: 0.5))
		#expect(p.skeins == 3)
	}

	@Test func rowsMapToBorderOrChartRow() throws {
		let p = try testSpec().plan(body: body4x4)
		#expect(p.row(at: 0) == .border)
		#expect(p.row(at: 5) == .border)
		#expect(p.row(at: 6) == .body(chartRow: 0))
		#expect(p.row(at: 9) == .body(chartRow: 3))
		#expect(p.row(at: 413) == .body(chartRow: 3))
		#expect(p.row(at: 414) == .border)
		#expect(p.row(at: 419) == .border)
	}

	@Test func tooNarrowStillGetsOneRepeat() throws {
		var spec = testSpec()
		spec.widthCm = 5 // 10 sts − 6 = 4, against a 16-wide chart
		let p = try spec.plan(body: Chart(width: 16, height: 2))
		#expect(p.repeatsAcross == 1)
		#expect(p.castOn == 22)
	}

	@Test func noBorders() throws {
		var spec = testSpec()
		spec.edgeStitches = 0
		spec.borderRidges = 0
		let p = try spec.plan(body: body4x4)
		#expect(p.borderRows == 0)
		#expect(p.castOn == 40) // 38 ÷ 4 = 9.5 rounds to 10 repeats, no edges
		#expect(p.row(at: 0) == .body(chartRow: 0))
	}

	@Test func oddChartHeightStillPlans() throws {
		let p = try testSpec().plan(body: Chart(width: 2, height: 3))
		#expect(p.repeatsUp == 136) // (420 − 12) ÷ 3
		#expect(p.totalRows == 420)
	}

	@Test func invalidSpecsThrow() {
		let body = body4x4
		func plan(_ change: (inout ScarfSpec) -> Void) throws(DesignError) {
			var s = testSpec()
			change(&s)
			_ = try s.plan(body: body)
		}
		#expect(throws: DesignError.invalidSize) { try plan { $0.widthCm = 4 } }
		#expect(throws: DesignError.invalidSize) { try plan { $0.lengthCm = 401 } }
		#expect(throws: DesignError.invalidSize) { try plan { $0.edgeStitches = 21 } }
		#expect(throws: DesignError.invalidSize) { try plan { $0.edgeStitches = -1 } }
		#expect(throws: DesignError.invalidSize) { try plan { $0.borderRidges = 51 } }
		#expect(throws: DesignError.invalidGauge) { try plan { $0.gauge.stitchesPer10cm = 0 } }
		#expect(throws: DesignError.invalidYarn) { try plan { $0.yarn.metersPerSkein = 0 } }
	}

	@Test func standardIsWorstedAt20By150() {
		let s = ScarfSpec.standard
		#expect(s.widthCm == 20 && s.lengthCm == 150)
		#expect(s.edgeStitches == 3 && s.borderRidges == 3)
		#expect(s.gauge == YarnWeight.worsted.typicalGauge)
		#expect(s.yarn == Yarn(weight: .worsted, metersPerSkein: 200))
	}
}
#endif
