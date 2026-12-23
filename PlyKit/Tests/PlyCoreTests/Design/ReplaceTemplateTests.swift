// Switching a design's template, and what happens to its chart.
import Testing

@testable import PlyCore

@Suite("Replace template") struct ReplaceTemplateTests {
  @Test func aNewDesignSwitchedToAShawlCanBeSized() throws {
    var d = Design()
    d.replaceTemplate(with: .standard(.shawl))
    #expect(d.chart == Chart(shawlWedge))
    let derived = d.derive()
    #expect(derived.issues.isEmpty)
    #expect(try derived.plan.get().castOn == 9)
  }

  @Test func switchingBackBringsAChartThatFits() {
    var d = Design()
    d.replaceTemplate(with: .standard(.shawl))
    d.replaceTemplate(with: .standard(.hat))
    #expect(d.chart == .seed)
    #expect(d.derive().issues.isEmpty)
  }

  @Test func aDrawnOrColoredChartIsKept() throws {
    let drawn = Chart<ColorStitch>(try StitchChart(rows: [[.knit, .purl, .purl], [.knit, .knit, .purl]]))
    let seed = Chart<ColorStitch>.seed
    var cells = seed.cells
    cells[0].color = 1
    let colored = try Chart(width: seed.width, height: seed.height, cells: cells)
    for chart in [drawn, colored] {
      var d = Design(chart: chart)
      d.replaceTemplate(with: .standard(.shawl))
      #expect(d.chart == chart)
    }
  }

  @Test func theFixedTemplatesShareAChart() throws {
    let cable = try #require(StitchLibrary.entries.first { $0.name == "Cable rib (C4F)" }).chart
    var d = Design(chart: Chart(cable))
    d.replaceTemplate(with: .standard(.cowl))
    #expect(d.chart == Chart(cable))
  }
}
