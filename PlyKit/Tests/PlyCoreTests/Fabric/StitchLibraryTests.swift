// Step L1's tests (M5): the bundled stitch library. Every entry is to confirm with the knitter.
#if M5_L1
import Testing

@testable import PlyCore

@Suite("Stitch library") struct StitchLibraryTests {
  private let k = Stitch.knit
  private let p = Stitch.purl

  private func entry(_ name: String) throws -> StitchLibrary.Entry {
    try #require(StitchLibrary.entries.first { $0.name == name })
  }

  @Test func everyEntryLoadsInOrder() {
    // Empty means the JSON is missing from the bundle or doesn't decode.
    #expect(
      StitchLibrary.entries.map(\.name) == [
        "1×1 rib", "2×2 rib", "Seed stitch", "Moss stitch", "Basketweave", "Cable rib (C4F)", "Eyelets",
        "Triangle shawl wedge",
      ]
    )
    #expect(Set(StitchLibrary.entries.map(\.id)).count == StitchLibrary.entries.count)
    #expect(StitchLibrary.entries.allSatisfy { !$0.notes.isEmpty })
  }

  @Test(arguments: StitchLibrary.entries)
  func everyEntryIsCleanForItsGrowth(_ e: StitchLibrary.Entry) throws {
    try e.chart.validate()
    #expect(e.chart.issues(for: .flat, growth: e.growth).isEmpty, "\(e.name) flat")
    if e.growth == .fixed {
      #expect(e.chart.issues(for: .round).isEmpty, "\(e.name) in the round")
    }
  }

  @Test func onlyTheWedgeGrows() {
    #expect(StitchLibrary.entries.filter { $0.growth == .growing }.map(\.name) == ["Triangle shawl wedge"])
  }

  @Test func theChartsAreTheTable() throws {
    // Rows bottom first, left to right as the RS shows them: the stage page's L1 table.
    #expect(try entry("1×1 rib").chart == StitchChart(rows: [[k, p], [k, p]]))
    #expect(try entry("2×2 rib").chart == StitchChart(rows: [[k, k, p, p], [k, k, p, p]]))
    #expect(try entry("Seed stitch").chart == StitchChart.seed)
    #expect(try entry("Moss stitch").chart == StitchChart(rows: [[k, p], [k, p], [p, k], [p, k]]))
    let basket = try entry("Basketweave").chart
    #expect(basket.width == 8 && basket.height == 8)
    #expect(Array(basket.row(0)) == [k, k, k, k, p, p, p, p])
    #expect(Array(basket.row(4)) == [p, p, p, p, k, k, k, k])
    let cable = try entry("Cable rib (C4F)").chart
    #expect(Array(cable.row(2)) == [p, p, .c4f, .c4f, .c4f, .c4f, p, p])
    #expect(try entry("Eyelets").chart.row(2).elementsEqual([k, .k2tog, .yo, k]))
    #expect(try entry("Triangle shawl wedge").chart == shawlWedge)
  }

  @Test func theCabledCowl() throws {
    // The stage's done test, as text: the cable rib in the standard cowl crosses on its third chart round.
    let cable = Chart<ColorStitch>(try entry("Cable rib (C4F)").chart)
    let d = Template.standard(.cowl).derive(chart: cable, materials: worsted)
    #expect(d.issues.isEmpty)
    #expect(d.pattern.contains("Rnd 9: *p2, C4F, p2; rep from * around."))
  }

  @Test func theTriangleShawl() throws {
    let wedge = Chart<ColorStitch>(try entry("Triangle shawl wedge").chart)
    let d = Template.standard(.shawl).derive(chart: wedge, materials: worsted)
    #expect(d.issues.isEmpty)
    #expect(try d.plan.get().castOn == 9)
  }
}
#endif
