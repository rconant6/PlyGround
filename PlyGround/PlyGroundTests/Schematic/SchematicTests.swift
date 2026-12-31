// The schematics' numbers: extents and summary lines, checked without drawing.
import CoreGraphics
import PlyCore
import Testing

@testable import PlyGround

@MainActor
@Suite("Schematics") struct SchematicTests {
  let pen = SchematicPen(units: .metric)

  @Test func aScarfLiesLengthwise() throws {
    let spec = ScarfSpec.standard
    let d = ScarfSchematic(spec: spec, plan: try spec.plan(body: Chart<Stitch>.seed, materials: .standard))
    #expect(d.extentCm.width == d.plan.lengthCm && d.extentCm.height == d.plan.widthCm)
    #expect(d.lines(pen: pen).map(\.label) == ["Rows", "Repeats"])
  }

  @Test func aTubeLiesFlatAtHalfItsCircumference() throws {
    let spec = CowlSpec.standard
    let d = CowlSchematic(spec: spec, plan: try spec.plan(body: Chart<Stitch>.seed, materials: .standard))
    #expect(abs(d.extentCm.width - d.plan.circumferenceCm / 2) < 0.001)
    #expect(d.lines(pen: pen).contains(SummaryLine(label: "Rounds", value: "60")))
  }

  @Test func theStandardHatShowsItsCrown() throws {
    let spec = HatSpec.standard
    let d = HatSchematic(spec: spec, plan: try spec.plan(body: Chart<Stitch>.seed, materials: .standard))
    let lines = d.lines(pen: pen)
    #expect(lines.contains(SummaryLine(label: "Setup", value: "92 → 88 sts")))
    #expect(lines.first { $0.label == "Crown" }?.value.hasPrefix("8 sections, 20 rnds") == true)
  }

  @Test func fitKeepsTheProportions() {
    let r = pen.fit(CGSize(width: 400, height: 300), extentCm: CGSize(width: 30, height: 20))
    #expect(abs(r.width / r.height - 1.5) < 0.001)
  }

  @Test func lengthsFollowTheUnits() {
    #expect(SchematicPen(units: .metric).length(25.4) == "25.4 cm")
    #expect(SchematicPen(units: .imperial).length(25.4) == "10 in")
  }

  // MARK: sizes that miss

  @Test func aWideRepeatSaysTheSizeAndWhatWouldFit() throws {
    var materials = Design().materials
    materials.gauge = YarnWeight.worsted.typicalGauge
    let d = Template.standard(.hat).derive(
      chart: try Chart<Stitch>(width: 31, height: 2),
      materials: materials,
    )
    #expect(
      d.misses.first?.message(units: .metric)
        == "Comes out 68.9 cm around, not 50.4 cm (37% too big). A repeat of 23 or 44 stitches would fit."
    )
    #expect(d.misses.first?.message(units: .imperial).hasPrefix("Comes out 27.1 in around, not 19.8 in") == true)
  }

  @Test func aRepeatTheRibCantMeetNamesBoth() {
    let error = DesignError.repeatTooWide(stitches: 63, rib: .k2p2, castOn: 252, fitting: [48, 88])
    #expect(
      error.errorDescription
        == "The 63-stitch repeat and the k2, p2 brim only meet at 252 stitches: too many for this size. "
        + "A repeat of 48 or 88 stitches would fit."
    )
  }
}
