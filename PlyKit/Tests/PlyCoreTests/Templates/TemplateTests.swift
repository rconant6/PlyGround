// Step G3's tests (M2): Template over TemplateSpec, Plan, Derived, and PatternWriter's flat row.
#if M2_G
import Testing
@testable import PlyCore

@Suite("Template") struct TemplateTests {
	// MARK: kinds

	@Test(arguments: Template.Kind.allCases)
	func standardHasItsKind(kind: Template.Kind) {
		#expect(Template.standard(kind).kind == kind)
	}

	// G3 has only the scarf; R2 adds .cowl and R3 adds .hat, each with its own checks here.
	@Test func scarfIsTheFirstKind() {
		#expect(Template.Kind.allCases.first == .scarf)
		#expect(Template.Kind.scarf.name == "Scarf")
		#expect(Template.standard(.scarf) == .scarf(spec: .standard))
		#expect(Template.standard(.scarf).construction == .flat)
	}

	@Test func validateForwardsToTheSpec() {
		#expect(throws: DesignError.invalidSize) {
			try Template.scarf(spec: ScarfSpec(widthCm: 1)).validate()
		}
	}

	// MARK: derive

	@Test func aScarfDerivesTheSameAsM1() throws {
		let derived = Template.standard(.scarf).derive(chart: .seed, materials: .standard)
		let plan = try derived.plan.get()
		guard case .scarf(let p) = plan else {
			Issue.record("expected a scarf plan")
			return
		}
		#expect(p.castOn == 36 && p.totalRows == 360)
		#expect(plan.castOn == 36) // the shared summary agrees
		#expect(plan.yarn == p.yarn) // the shared summary agrees
		#expect(derived.pattern == PatternWriter.scarf(spec: .standard, plan: p, chart: .seed))
	}

	@Test func aBadSpecDerivesAFailureAndNoPattern() {
		let derived = Template.scarf(spec: ScarfSpec(widthCm: 1)).derive(chart: .seed, materials: .standard)
		#expect(derived.plan == .failure(.invalidSize))
		#expect(derived.pattern.isEmpty)
	}

	@Test func aFlatTemplateFlagsAnOddHeight() throws {
		let threeRows = try Chart(width: 2, height: 3)
		let flat = Template.standard(.scarf).derive(chart: threeRows, materials: .standard)
		#expect(flat.issues == [ChartIssue(row: 0, kind: .oddHeight, delta: 0)])
	}

	@Test(arguments: Template.Kind.allCases)
	func everyStandardPlans(kind: Template.Kind) throws {
		// Each standard, at worsted with the seed chart, must give a knittable plan and a pattern.
		// This grows by itself as R2 and R3 add kinds.
		let derived = Template.standard(kind).derive(chart: .seed, materials: .standard)
		let plan = try derived.plan.get()
		#expect(plan.castOn > 0)
		#expect(plan.yarn.stitches > 0)
		#expect(plan.yarn.meters > 0)
		#expect(plan.yarn.skeins >= 1)
		#if M2_R4
		#expect(!derived.pattern.isEmpty)
		#else
		if kind == .scarf { #expect(!derived.pattern.isEmpty) } // the round templates write nothing until R4
		#endif
	}

	// MARK: PatternWriter's row, flat by default

	@Test func rowDefaultsToFlat() throws {
		let rib = try Chart(rows: [[.knit, .purl]])
		#expect(PatternWriter.row(0, of: rib, label: 1, edgeStitches: 0)
			== PatternWriter.row(0, of: rib, label: 1, edgeStitches: 0, construction: .flat))
	}
}
#endif
