// Which chart problems make the pattern wrong, and which only make it awkward.
import Testing

@testable import PlyCore

@Suite("Issue severity") struct IssueSeverityTests {
  @Test func onlyALongFloatIsAWarning() {
    let blocking: [ChartIssue.Kind] = [
      .unbalanced, .mismatch, .oddHeight, .brokenCable(cols: [0]), .growthNotWhole,
    ]
    for kind in blocking { #expect(ChartIssue(row: 0, kind: kind, delta: 1).severity == .blocking) }
    #expect(ChartIssue(row: 0, kind: .longFloat(color: 1, cols: [0]), delta: 6).severity == .warning)
  }

  @Test func aStrayYarnOverBlocks() throws {
    let chart = try StitchChart(rows: [[.knit, .yo], [.knit, .knit]])
    let d = Template.standard(.scarf).derive(chart: chart, materials: worsted)
    #expect(d.blocking == [ChartIssue(row: 0, kind: .unbalanced, delta: 1)])
    #expect(!d.lines.isEmpty)  // the pattern is still written: what's shown with it is the app's part
  }

  @Test func aLongFloatBlocksNothing() throws {
    let row = Array(repeating: ColorStitch(.knit), count: 7) + [ColorStitch(.knit, color: 1)]
    let d = Template.standard(.scarf).derive(chart: try Chart(rows: [row, row]), materials: worsted)
    #expect(d.issues.count == 2 && d.blocking.isEmpty)
  }
}
