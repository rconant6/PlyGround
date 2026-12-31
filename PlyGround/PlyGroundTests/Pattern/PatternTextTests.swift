// PatternText: the one text that Copy, Share and Export all send.
import CoreTransferable
import Foundation
import PlyCore
import Testing
import UniformTypeIdentifiers

@testable import PlyGround

@MainActor
@Suite("Pattern text") struct PatternTextTests {
  @Test func oneLinePerPatternLine() {
    let text = PatternText(lines: ["Cast on 36 sts.", "Rows 1–6: knit."]).text
    #expect(text == "Cast on 36 sts.\nRows 1–6: knit.")
    #expect(PatternText(lines: []).text.isEmpty)
  }

  @Test func theExportedFileIsTheSameTextInUTF8() async throws {
    // A real pattern: its en dashes and × are what a wrong encoding would spoil.
    let pattern = PatternText(lines: Design().derive().pattern)
    #expect(!pattern.text.isEmpty)
    let data = try await pattern.exported(as: .plainText)
    #expect(String(data: data, encoding: .utf8) == pattern.text)
  }

  @Test func aStrayYarnOverIsSaidAboveThePattern() throws {
    var design = Design()
    try design.chart.place(.yo, col: 0, row: 1)
    let derived = design.derive()
    let text = PatternText(derived).text
    #expect(text.hasPrefix(PatternText.warning))
    #expect(text.contains("Chart row 2 makes more or fewer stitches than it uses."))
    #expect(text.hasSuffix(derived.pattern.joined(separator: "\n")))  // the pattern itself is all there
  }

  @Test func noPatternMeansNoWarningEither() {
    #expect(PatternText(lines: [], problems: ["Chart row 2 …"]).text.isEmpty)
  }

  @Test func messagesNameTheRowsOncePerKind() {
    let issues = [
      ChartIssue(row: 6, kind: .longFloat(color: 1, cols: [0]), delta: 6),
      ChartIssue(row: 2, kind: .longFloat(color: 0, cols: [1]), delta: 7),
      ChartIssue(row: 0, kind: .unbalanced, delta: 1),
    ]
    #expect(
      ChartIssue.messages(issues) == [
        "Chart row 1 makes more or fewer stitches than it uses.",
        "Chart rows 3, 7: long floats (over 5 sts). Catch them or change the chart.",
      ]
    )
    #expect(ChartIssue.messages([]).isEmpty)
  }
}
