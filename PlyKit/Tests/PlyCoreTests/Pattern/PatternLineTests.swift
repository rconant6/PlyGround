// Pattern lines that know their rows: what knitting mode follows instead of reading the words.
import Testing

@testable import PlyCore

@Suite("Pattern lines") struct PatternLineTests {
  /// Each template's standard pattern, as lines.
  static func lines(_ kind: Template.Kind) -> [PatternLine] {
    Template.standard(kind).derive(chart: sampleChart(for: kind), materials: worsted).lines
  }

  @Test(arguments: Template.Kind.allCases)
  func linesCoverEveryRowOnce(kind: Template.Kind) throws {
    let covered = Self.lines(kind).compactMap(\.rows).flatMap { Array($0) }
    #expect(!covered.isEmpty)
    #expect(covered == Array(1...covered.count), "\(kind)")  // in order, no gap, no overlap
  }

  @Test(arguments: Template.Kind.allCases)
  func notesComeFirstAndLast(kind: Template.Kind) {
    let lines = Self.lines(kind)
    let first = lines.firstIndex { $0.rows != nil }!
    let last = lines.lastIndex { $0.rows != nil }!
    // Between the first and last row, every line covers rows: no note interrupts the counting.
    #expect(lines[first...last].allSatisfy { $0.rows != nil }, "\(kind)")
    #expect(first > 0)  // the cast-on, at least
  }

  @Test(arguments: Template.Kind.allCases)
  func aRepeatLineRepeatsRowsBeforeIt(kind: Template.Kind) {
    for line in Self.lines(kind) {
      guard let repeating = line.repeating, let rows = line.rows else { continue }
      #expect(repeating.upperBound == rows.lowerBound - 1)  // right after the first pass
      #expect(rows.count % repeating.count == 0)  // whole passes
    }
  }

  @Test func theScarfsLines() throws {
    let lines = Self.lines(.scarf)
    let plan = try ScarfSpec.standard.plan(body: StitchChart.seed, materials: worsted)
    let b = plan.borderRows
    #expect(lines.first == .note("Cast on \(plan.castOn) sts."))
    #expect(lines[1].rows == 1...b)  // the bottom border
    // The seed chart's two rows, each its own line, then the repeat line adding the other passes.
    #expect(lines[2].rows == (b + 1)...(b + 1) && lines[2].chartRow == 0)
    #expect(lines[3].rows == (b + 2)...(b + 2) && lines[3].chartRow == 1)
    #expect(lines[4].repeating == (b + 1)...(b + 2))
    #expect(lines[4].rows == (b + 3)...(b + plan.bodyRows))
    #expect(lines[4].chartRow == nil)
    #expect(lines.last?.rows == nil)  // the bind-off
  }

  @Test func setUpAndFinishingRowsAreTheirOwnLines() throws {
    // The banded chart: one set-up round, a two-round box worked 23 times, one finishing round.
    let lines = PatternWriter.chartRounds(try RepeatTemplateTests.banded(), from: 7, repeatsUp: 23)
    #expect(lines.map(\.rows) == [7...7, 8...8, 9...9, 10...53, 54...54])
    #expect(lines.map(\.chartRow) == [0, 1, 2, nil, 3])
    #expect(lines[3].repeating == 8...9)
  }

  @Test func eachCrownRoundIsItsOwnLine() throws {
    let lines = Self.lines(.hat)
    let crown = lines.filter { $0.text.hasPrefix("Rnd ") && $0.rows?.count == 1 }
    #expect(!crown.isEmpty)
    #expect(lines.last?.rows == nil)  // cut the yarn and draw it through
  }
}
