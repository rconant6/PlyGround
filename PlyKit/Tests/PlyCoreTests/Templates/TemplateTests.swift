// Step G3's tests (M2): Template over TemplateSpec, Plan, Derived, and PatternWriter's flat row.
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
    let derived = Template.standard(.scarf).derive(chart: StitchChart.seed, materials: .standard)
    let plan = try derived.plan.get()
    guard case .scarf(let p) = plan else {
      Issue.record("expected a scarf plan")
      return
    }
    #expect(p.castOn == 36 && p.totalRows == 360)
    #expect(plan.castOn == 36)  // the shared summary agrees
    #if !M4_C4  // M4 moves the yarn from the plans to Derived
      #expect(plan.yarn == p.yarn)  // the shared summary agrees
    #endif
    #expect(
      derived.pattern == PatternWriter.scarf(spec: .standard, plan: p, chart: StitchChart.seed)
    )
  }

  @Test func aBadSpecDerivesAFailureAndNoPattern() {
    let derived = Template.scarf(spec: ScarfSpec(widthCm: 1)).derive(
      chart: StitchChart.seed,
      materials: .standard,
    )
    #expect(derived.plan == .failure(.invalidSize))
    #expect(derived.pattern.isEmpty)
  }

  @Test func aFlatTemplateFlagsAnOddHeight() throws {
    let threeRows = try StitchChart(width: 2, height: 3)
    let flat = Template.standard(.scarf).derive(chart: threeRows, materials: .standard)
    #expect(flat.issues == [ChartIssue(row: 0, kind: .oddHeight, delta: 0)])
  }

  @Test(arguments: Template.Kind.allCases)
  func everyStandardPlans(kind: Template.Kind) throws {
    // Each standard, at worsted with the seed chart, must give a knittable plan and a pattern.
    // This grows by itself as R2 and R3 add kinds.
    let derived = Template.standard(kind).derive(chart: StitchChart.seed, materials: .standard)
    let plan = try derived.plan.get()
    #expect(plan.castOn > 0)
    #if M4_C4
      let yarn = try #require(derived.yarn.first)
    #else
      let yarn = plan.yarn
    #endif
    #expect(yarn.stitches > 0)
    #expect(yarn.meters > 0)
    #expect(yarn.skeins >= 1)
    #expect(!derived.pattern.isEmpty)
  }

  // MARK: PatternWriter's row, flat by default

  @Test func rowDefaultsToFlat() throws {
    let rib = try StitchChart(rows: [[.knit, .purl]])
    #expect(
      PatternWriter.row(0, of: rib, label: 1, edgeStitches: 0)
        == PatternWriter.row(0, of: rib, label: 1, edgeStitches: 0, construction: .flat)
    )
  }
}
