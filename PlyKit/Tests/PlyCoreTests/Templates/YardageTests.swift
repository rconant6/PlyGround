// Step C4's tests (M4): the fabric in color, and the yarn for each color counted from it.
// The worked examples are on the M4 page, C4. The plan suites' yarn numbers moved here unchanged.
#if M4_C4
  import Testing

  @testable import PlyCore

  @Suite("Yardage") struct YardageTests {
    private let navy = YarnColor(name: "Navy", red: 0.15, green: 0.20, blue: 0.38)
    private let a = ColorStitch(.knit)
    private let b = ColorStitch(.knit, color: 1)

    /// `materials` with A and B (and more, if asked).
    private func twoColors(_ m: Materials = worsted, extra: [YarnColor] = []) -> Materials {
      var m = m
      m.colors = [.natural, navy] + extra
      return m
    }

    /// A 2 × 2 checkerboard in A and B.
    private var checks: Chart<ColorStitch> { try! Chart(rows: [[a, b], [b, a]]) }

    // MARK: one color: M3's numbers

    @Test func theScarfsNumbersAreUnchanged() throws {
      // 38 × 420 = 15 960 sts × 0.5 cm × 6 ÷ 100 × 1.1 = 526.68 m → 3 skeins of 200 m.
      let body = try Chart<Stitch>(width: 4, height: 4)
      let d = Template.scarf(spec: testSpec()).derive(chart: body, materials: testMaterials())
      #expect(d.yarn.count == 1)
      #expect(d.yarn[0].stitches == 15_960)
      #expect(d.yarn[0].carried == 0)
      #expect(close(d.yarn[0].meters, 526.68, within: 0.5))
      #expect(d.yarn[0].skeins == 3)
    }

    @Test func theCowlsNumbersAreUnchanged() {
      let d = Template.standard(.cowl).derive(chart: Chart<Stitch>.seed, materials: worsted)
      #expect(d.yarn == [YarnUse(stitches: 108 * 60, materials: worsted)])
    }

    @Test func theHatsNumbersAreUnchanged() {
      // 92 × (12 + 18) + 960 = 3720 sts, the crown counted as it shrinks.
      let d = Template.standard(.hat).derive(chart: Chart<Stitch>.seed, materials: worsted)
      #expect(d.yarn[0].stitches == 3720)
      #expect(close(d.yarn[0].meters, worsted.gauge.meters(forStitches: 3720)))
      #expect(d.yarn[0].skeins == 1)
    }

    @Test(arguments: Template.Kind.allCases)
    func theYarnCountsEveryStitchOfTheFabric(kind: Template.Kind) throws {
      let d = Template.standard(kind).derive(chart: checks, materials: twoColors())
      let f = try #require(d.fabric)
      #expect(d.yarn.count == 2)
      #expect(d.yarn.reduce(0) { $0 + $1.stitches } == f.stitchCount)
    }

    @Test func aFailingPlanHasNoYarn() {
      var s = HatSpec.standard
      s.heightCm = 12  // brim + crown alone are taller: invalidShaping
      #expect(
        Template.hat(spec: s).derive(chart: Chart<Stitch>.seed, materials: worsted).yarn == []
      )
    }

    // MARK: floats

    @Test func aFloatIsOneStitchWidthEach() {
      // 20 sts per 10 cm: 10 stitches are 5 cm, + 10% = 0.055 m.
      #expect(close(testGauge.meters(carrying: 10), 0.055, within: 1e-9))
      #expect(testGauge.meters(carrying: 0) == 0)
    }

    @Test func yarnUseAddsTheFloats() {
      let m = testMaterials()
      let y = YarnUse(stitches: 100, carried: 20, materials: m)
      #expect(y.carried == 20)
      #expect(y.meters == m.gauge.meters(forStitches: 100) + m.gauge.meters(carrying: 20))
      #expect(YarnUse(stitches: 100, materials: m).carried == 0)
    }

    @Test func eachColorIsCarriedAcrossTheOthersInItsRows() {
      // [A A B B] carries each color across 2; [A A A A] carries nothing.
      let m = twoColors(testMaterials())
      let f = Fabric(rows: [[a, a, b, b], [a, a, a, a]], gauge: m.gauge)
      let y = f.yarn(materials: m)
      #expect(y[0].stitches == 6 && y[0].carried == 2)
      #expect(y[1].stitches == 2 && y[1].carried == 2)
      #expect(close(y[0].meters, m.gauge.meters(forStitches: 6) + m.gauge.meters(carrying: 2)))
    }

    @Test func anUnusedColorTakesNothing() {
      let m = twoColors(testMaterials(), extra: [.natural])
      let y = Fabric(rows: [[a, b]], gauge: m.gauge).yarn(materials: m)
      #expect(y.count == 3)
      #expect(y[2] == YarnUse(stitches: 0, materials: m))
      #expect(y[2].meters == 0 && y[2].skeins == 0)
    }

    @Test func aColorworkHatCarriesBothColors() throws {
      let d = Template.standard(.hat).derive(chart: checks, materials: twoColors())
      #expect(d.yarn[0].carried > 0 && d.yarn[1].carried > 0)
      // The checks are half B only in the body; A has the brim and crown too.
      #expect(d.yarn[0].stitches > d.yarn[1].stitches)
    }

    // MARK: the fabric in color

    @Test func chartRowsKeepTheirColors() throws {
      let c = try Chart(rows: [[a, b, ColorStitch(.noStitch, color: 1)]])
      #expect(Fabric.chartRow(0, of: c, repeats: 2) == [a, b, a, b])
    }

    @Test func inMainIsColorA() {
      #expect(Fabric.inMain([.knit, .purl]) == [ColorStitch(.knit), ColorStitch(.purl)])
    }

    @Test func everythingOutsideTheChartIsA() throws {
      // Standard hat at worsted: 12 brim rounds, 18 body rounds, 20 crown rounds.
      let d = Template.standard(.hat).derive(chart: checks, materials: twoColors())
      let f = try #require(d.fabric)
      let colors = f.rows.map { Set($0.map(\.color)) }
      #expect(colors.prefix(12).allSatisfy { $0 == [0] })  // brim
      #expect(colors.dropFirst(12).prefix(18).allSatisfy { $0 == [0, 1] })  // body
      #expect(colors.suffix(20).allSatisfy { $0 == [0] })  // crown
    }

    @Test func scarfBordersAndEdgesAreA() throws {
      let s = ScarfSpec.standard
      let plan = try s.plan(body: checks, materials: twoColors())
      let f = s.fabric(plan: plan, chart: checks, gauge: worsted.gauge)
      let e = s.edgeStitches
      #expect(f.rows[0].allSatisfy { $0.color == 0 })  // border
      let body = f.rows[plan.borderRows]
      #expect(body.prefix(e).allSatisfy { $0.color == 0 })
      #expect(body.suffix(e).allSatisfy { $0.color == 0 })
      #expect(body.dropFirst(e).dropLast(e).contains { $0.color == 1 })
    }

    @Test func cowlBordersAreA() throws {
      let s = CowlSpec.standard
      let plan = try s.plan(body: checks, materials: twoColors())
      let f = s.fabric(plan: plan, chart: checks, gauge: worsted.gauge)
      #expect(f.rows.prefix(plan.borderRounds).joined().allSatisfy { $0.color == 0 })
      #expect(f.rows.suffix(plan.borderRounds).joined().allSatisfy { $0.color == 0 })
      #expect(f.rows[plan.borderRounds].contains { $0.color == 1 })
    }
  }
#endif
