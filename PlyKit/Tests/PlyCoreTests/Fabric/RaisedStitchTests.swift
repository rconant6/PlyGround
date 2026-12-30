// Bobbles and wraps: their numbers, spellings and words, and how a chart counts, writes and checks them.
// The counts are arithmetic. The methods, limits and names are to confirm with the knitter.
#if M10_5_S2
import Foundation
import Testing

@testable import PlyCore

@Suite("Bobbles and wraps") struct RaisedStitchTests {
  private let k = Stitch.knit
  private let p = Stitch.purl
  private let mb5 = Stitch.bobble(Bobble())
  private let w3 = Stitch.wrap(Wrap())

  // MARK: a bobble

  @Test func theUsualBobble() {
    let b = Bobble()
    #expect(b.stitches == 5 && b.rows == 2)
    #expect(b.code == "mb5x2" && b.size == "5" && b.abbreviation == "MB5")
    #expect(b.name == "Bobble, 5 stitches, 2 rows")
  }

  @Test func otherRowsAreInItsName() {
    let b = Bobble(stitches: 3, rows: 4)
    #expect(b.code == "mb3x4" && b.size == "3x4" && b.abbreviation == "MB3x4")
    #expect(b.name == "Bobble, 3 stitches, 4 rows")
    #expect(Bobble(stitches: 7, rows: 0).abbreviation == "MB7x0")
  }

  /// Every bobble the limits allow: 3, 5, 7 stitches; 0, 2, 4, 6 rows.
  static var bobbles: [Bobble] {
    stride(from: 3, through: 7, by: Bobble.step).flatMap { s in
      stride(from: 0, through: 6, by: Bobble.step).map { Bobble(stitches: s, rows: $0) }
    }
  }

  @Test func everyBobbleComesBackFromItsCode() {
    #expect(Self.bobbles.count == 12)  // 3 · 4
    for b in Self.bobbles { #expect(Bobble(code: b.code) == b, "\(b.code)") }
    #expect(Set(Self.bobbles.map(\.abbreviation)).count == 12)
    #expect(Set(Self.bobbles.map(\.size)).count == 12)  // what the chart shows tells them apart
  }

  @Test(arguments: [
    "mb4x2",  // even: "k1, yo, k1, …" can't make 4
    "mb5x3",  // odd rows would leave the work turned the wrong way
    "mb1x2", "mb9x2", "mb5x8",  // outside 3...7 and 0...6
    "mb5", "MB5x2", "mb5x2 ", "xmb5x2", "mbx", "",
    "mb99999999999999999999x2",  // too big for an Int: refused, not a crash
  ])
  func otherBobbleCodesAreRefused(_ code: String) {
    #expect(Bobble(code: code) == nil)
  }

  @Test func itsExtraStitches() {
    #expect(Bobble().extraStitches == 14)  // makes 5, works 5 twice: 15, less the 1 the row counts
    #expect(Bobble(stitches: 3, rows: 0).extraStitches == 2)  // 3 − 1
    #expect(Bobble(stitches: 7, rows: 6).extraStitches == 48)  // 7 · 7 − 1
  }

  @Test func howToMakeABobble() {
    #expect(
      Bobble().howTo(on: .rs)
        == "(k1, yo, k1, yo, k1) into one stitch, turn, p5, turn, k5, then pass the other 4 over the last one worked.")
    // From the WS, k and p swap, so the ball is still smooth on the RS.
    #expect(
      Bobble().howTo(on: .ws)
        == "(p1, yo, p1, yo, p1) into one stitch, turn, k5, turn, p5, then pass the other 4 over the last one worked.")
  }

  @Test func itsRowsAreInTheWords() {
    #expect(
      Bobble(stitches: 3, rows: 0).howTo(on: .rs)
        == "(k1, yo, k1) into one stitch, then pass the other 2 over the last one worked.")
    #expect(
      Bobble(stitches: 3, rows: 4).howTo(on: .rs)
        == "(k1, yo, k1) into one stitch, turn, p3, turn, k3, turn, p3, turn, k3, then pass the other 2 over the "
        + "last one worked.")
  }

  // MARK: a wrap

  @Test func theUsualWrap() {
    let w = Wrap()
    #expect(w.stitches == 3 && w.turns == 2)
    #expect(w.code == "w3x2" && w.abbreviation == "W3x2" && w.name == "3 stitches wrapped, 2 turns")
    #expect(Wrap(stitches: 2, turns: 1).name == "2 stitches wrapped, 1 turn")
  }

  /// Every wrap the limits allow.
  static var wraps: [Wrap] {
    Wrap.okStitches.flatMap { s in Wrap.okTurns.map { Wrap(stitches: s, turns: $0) } }
  }

  @Test func everyWrapComesBackFromItsCode() {
    #expect(Self.wraps.count == 20)  // 2...6 · 1...4
    for w in Self.wraps { #expect(Wrap(code: w.code) == w, "\(w.code)") }
    #expect(Set(Self.wraps.map(\.abbreviation)).count == 20)
  }

  @Test(arguments: [
    "w1x1", "w7x1", "w3x0", "w3x5",  // outside 2...6 and 1...4
    "w3", "W3x2", "w3x2x1", "wx", "", "w3x99999999999999999999",
  ])
  func otherWrapCodesAreRefused(_ code: String) {
    #expect(Wrap(code: code) == nil)
  }

  @Test func theYarnAroundIt() {
    // Across the front and back of 3 stitches, twice: 2 · 3 · 2.
    #expect(Wrap().yarnWidths == 12)
    #expect(Wrap(stitches: 2, turns: 1).yarnWidths == 4)
  }

  @Test func howToWrap() {
    #expect(
      Wrap().howTo(on: .rs)
        == "Slip 3 to a cable needle, wrap the yarn around them 2 times, then k3 from the cable needle.")
    #expect(
      Wrap(stitches: 2, turns: 1).howTo(on: .ws)
        == "Slip 2 to a cable needle, wrap the yarn around them 1 time, then p2 from the cable needle.")
  }

  // MARK: as stitches

  @Test func aBobbleIsOneCell() {
    #expect(mb5.span == 1 && mb5.consumes == 1 && mb5.produces == 1)
    #expect(mb5.lean == nil && mb5.cable == nil && mb5.symbol == "")  // drawn, as a cable is
    #expect(mb5.name == Bobble().name)
    #expect(mb5.abbreviation(on: .rs) == "MB5" && mb5.abbreviation(on: .ws) == "MB5")
    #expect(mb5.howTo(on: .rs) == Bobble().howTo(on: .rs) && mb5.howTo(on: .ws) == Bobble().howTo(on: .ws))
  }

  @Test func aWrapIsItsStitches() {
    for w in Self.wraps { #expect(Stitch.wrap(w).span == w.stitches) }
    #expect(w3.consumes == 1 && w3.produces == 1)  // per cell: over 3 cells it takes 3 and makes 3
    #expect(w3.lean == nil && w3.cable == nil && w3.symbol == "")
    #expect(w3.name == Wrap().name)
    #expect(w3.abbreviation(on: .rs) == "W3x2" && w3.abbreviation(on: .ws) == "W3x2")
    #expect(w3.howTo(on: .rs) == Wrap().howTo(on: .rs) && w3.howTo(on: .ws) == Wrap().howTo(on: .ws))
  }

  @Test func theirGroup() {
    // Two sizes of each, to confirm. The builders make the rest.
    #expect(StitchGroup.raised.name == "Bobbles and wraps")
    #expect(StitchGroup.raised.stitches.map { $0.abbreviation(on: .rs) } == ["MB3", "MB5", "W2x2", "W3x2"])
    #expect(StitchGroup.allCases.last == .raised)
    #expect(!Stitch.simple.contains { StitchGroup.raised.stitches.contains($0) })
  }

  // MARK: in the file

  @Test func theyAreBareStringsToo() throws {
    let row = [mb5, w3, Stitch.c4f, k]
    let data = try JSONEncoder().encode(row)
    #expect(try JSONDecoder().decode([String].self, from: data) == ["mb5x2", "w3x2", "2/2lc", "knit"])
    #expect(try JSONDecoder().decode([Stitch].self, from: data) == row)
  }

  @Test func aDesignKeepsThem() throws {
    let design = Design(chart: Chart(try StitchChart(rows: [[p, mb5, w3, w3, w3], times(5, [k])])))
    #expect(try Design(fileData: design.fileData()) == design)
  }

  @Test func aBadSizeInAFileIsUnreadable() throws {
    let text = String(decoding: try Design().fileData(), as: UTF8.self)
    let odd = text.replacingOccurrences(of: "\"purl\"", with: "\"mb4x2\"")
    #expect(throws: DesignError.unreadable) { try Design(fileData: Data(odd.utf8)) }
  }

  // MARK: in a chart

  @Test func theyKeepARowBalanced() throws {
    let c = try StitchChart(rows: [[p, mb5, w3, w3, w3, p], times(6, [k])])
    #expect(c.consumed(inRow: 0) == 6 && c.produced(inRow: 0) == 6)
    #expect(c.issues(for: .flat).isEmpty && c.issues(for: .round).isEmpty)
  }

  @Test func aBrokenWrapIsFlagged() throws {
    let c = try StitchChart(rows: [[w3, w3, k], [k, k, k]])
    #expect(c.issues(for: .round) == [ChartIssue(row: 0, kind: .brokenCable(cols: [0, 1]), delta: 2)])
  }

  @Test func bobblesSideBySideStaySeparate() throws {
    let c = try StitchChart(rows: [[mb5, mb5, w3, w3, w3]])
    #expect(c.units(inRow: 0).map(\.cols) == [0..<1, 1..<2, 2..<5])
    #expect(c.units(inRow: 0).allSatisfy { !$0.broken })
  }

  @Test func aWrapIsPlacedAndClearedWhole() throws {
    var c = try StitchChart(width: 5, height: 1)
    try c.place(w3, col: 1, row: 0)
    #expect(Array(c.row(0)) == [k, w3, w3, w3, k])
    #expect(throws: DesignError.outOfRange) { try c.place(w3, col: 3, row: 0) }  // 3 + 3 > 5
    try c.place(mb5, col: 2, row: 0)
    #expect(Array(c.row(0)) == [k, k, mb5, k, k])
  }

  @Test func writtenInARow() throws {
    // RS reads right to left. Two bobbles together are one run.
    let c = try StitchChart(rows: [[p, mb5, mb5, w3, w3, w3], [p, mb5, mb5, w3, w3, w3]])
    #expect(
      PatternWriter.row(0, of: c, label: 1, edgeStitches: 0)
        == "Row 1 (RS): *W3x2, [MB5] 2 times, p1; rep from * to end.")
    // On the WS the chart's purl is a knit; theirs is one name on both sides.
    #expect(
      PatternWriter.row(1, of: c, label: 2, edgeStitches: 0)
        == "Row 2 (WS): *k1, [MB5] 2 times, W3x2; rep from * to end.")
  }
}
#endif
