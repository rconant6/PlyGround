// Step G2's tests (M2): Materials, Construction, and the chart checks per construction.
#if M2_G
import Foundation
import Testing
@testable import PlyCore

@Suite("Materials and construction") struct MaterialsTests {
	// MARK: materials

	@Test func standardIsWorstedAtItsTypicalGauge() {
		#expect(Materials.standard.gauge == YarnWeight.worsted.typicalGauge)
		#expect(Materials.standard.yarn == Yarn(weight: .worsted, metersPerSkein: 200))
	}

	@Test func validateChecksGaugeThenYarn() throws {
		try Materials.standard.validate()
		var m = Materials.standard
		m.gauge.rowsPer10cm = -1
		m.yarn.metersPerSkein = 0
		#expect(throws: DesignError.invalidGauge) { try m.validate() } // gauge first
		m.gauge = Materials.standard.gauge
		#expect(throws: DesignError.invalidYarn) { try m.validate() }
	}

	// MARK: construction

	@Test func flatAlternatesSidesFromRS() {
		#expect((0..<4).map { Construction.flat.side(ofRow: $0) } == [.rs, .ws, .rs, .ws])
	}

	@Test func roundIsAlwaysRS() {
		// The work is never turned, so every round faces the knitter.
		#expect((0..<4).map { Construction.round.side(ofRow: $0) } == [.rs, .rs, .rs, .rs])
	}

	@Test func words() {
		#expect(Construction.flat.rowWord == "Row" && Construction.flat.rowsWord == "Rows")
		#expect(Construction.round.rowWord == "Rnd" && Construction.round.rowsWord == "Rnds")
	}

	@Test func savesByName() throws {
		let data = try JSONEncoder().encode([Construction.flat, .round])
		#expect(String(decoding: data, as: UTF8.self) == #"["flat","round"]"#)
	}

	// MARK: chart issues per construction

	@Test func oddHeightIsFlatOnly() throws {
		let c = try Chart(width: 2, height: 3)
		#expect(c.issues(for: .flat) == [ChartIssue(row: 0, kind: .oddHeight, delta: 0)])
		#expect(c.issues(for: .round).isEmpty)
	}

	@Test func roundStillFindsUnbalancedAndMismatchedRows() throws {
		let yo = try Chart(rows: [[.yo, .knit, .knit], [.knit, .knit, .knit]])
		#expect(yo.issues(for: .round) == [ChartIssue(row: 0, kind: .unbalanced, delta: 1)])
		// The repeat stacks in the round too: row 0 sits on the top row.
		let narrow = try Chart(rows: [[.knit, .knit, .knit], [.noStitch, .knit, .knit]])
		#expect(narrow.issues(for: .round) == [
			ChartIssue(row: 0, kind: .mismatch, delta: 1),
			ChartIssue(row: 1, kind: .mismatch, delta: -1),
		])
	}

	@Test func issuesWithoutAConstructionMeansFlat() throws {
		// Kept so M1's code and tests still compile; removed at the end of M2.
		let c = try Chart(width: 2, height: 3)
		#expect(c.issues() == c.issues(for: .flat))
	}
}
#endif
