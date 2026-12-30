// Cables with a middle, with a twist, and worked from either side. The places are arithmetic, worked by hand;
// the names and the wording are common US usage, to confirm with the knitter.
#if M10_5_S1
import Foundation
import Testing

@testable import PlyCore

@Suite("Crossings") struct CrossingTests {
  private let k = Stitch.knit
  private let p = Stitch.purl

  // MARK: numbers and spellings

  struct Expected: Sendable {
    let cable: Cable, span: Int, code: String, abbreviation: String, name: String
  }

  static let table: [Expected] = [
    // A middle goes between the two sides. With one, P means the middle is purled.
    .init(
      cable: Cable(over: 2, middle: 1, under: 2, cross: .back, purled: true), span: 5, code: "2/1/2rpc",
      abbreviation: "2/1/2 RPC", name: "2/1/2 right purl cross"),
    // Equal sides, nothing purled, but a middle: not a C5F.
    .init(
      cable: Cable(over: 2, middle: 1, under: 2, cross: .front), span: 5, code: "2/1/2lc", abbreviation: "2/1/2 LC",
      name: "2/1/2 left cross"),
    .init(
      cable: Cable(over: 3, middle: 2, under: 1, cross: .front), span: 6, code: "3/2/1lc", abbreviation: "3/2/1 LC",
      name: "3/2/1 left cross"),
    // T in place of C: the knit stitches are twisted. Not a C2F, which wouldn't be.
    .init(
      cable: Cable(over: 1, under: 1, cross: .front, twisted: true), span: 2, code: "1/1lt", abbreviation: "1/1 LT",
      name: "1/1 left twist"),
    .init(
      cable: Cable(over: 1, under: 1, cross: .back, purled: true, twisted: true), span: 2, code: "1/1rpt",
      abbreviation: "1/1 RPT", name: "1/1 right purl twist"),
  ]

  @Test(arguments: table)
  func theTable(_ e: Expected) {
    #expect(e.cable.span == e.span)
    #expect(e.cable.code == e.code)
    #expect(e.cable.abbreviation == e.abbreviation)
    #expect(e.cable.name == e.name)
  }

  /// Every cable okSide and okMiddle allow, both ways, purled or not, twisted or not.
  static var all: [Cable] {
    var all: [Cable] = []
    for over in Cable.okSide {
      for middle in Cable.okMiddle {
        for under in Cable.okSide {
          for cross in [Cable.Cross.front, .back] {
            for purled in [false, true] {
              for twisted in [false, true] {
                all.append(
                  Cable(over: over, middle: middle, under: under, cross: cross, purled: purled, twisted: twisted))
              }
            }
          }
        }
      }
    }
    return all
  }

  @Test func everyCableComesBackFromItsOwnCode() {
    let all = Self.all
    #expect(all.count == 1152)  // 6 sizes · 4 middles · 6 sizes · 2 ways · 2 · 2
    let lost = all.filter { Cable(code: $0.code) != $0 }.map(\.code)
    #expect(lost.isEmpty, "\(lost.prefix(5))")
    #expect(Set(all.map(\.code)).count == 1152)  // no two share one
    #expect(Set(all.map(\.abbreviation)).count == 1152)
    #expect(Set(all.map(\.name)).count == 1152)
  }

  @Test(arguments: [
    "2/4/2lc",  // a middle outside 0...3
    "2//2lc", "2/1/lc", "/1/2lc",  // a number missing
    "7/1/2lc", "2/1/0lc",  // a side outside 1...6
    "2/1/2/1lc",  // four numbers
    "1/1ltc", "1/1ltp", "1/1t",  // letters out of order, or missing
    "2/99999999999999999999/2lc",  // too big for an Int: refused, not a crash
  ])
  func otherCodesAreRefused(_ code: String) {
    #expect(Cable(code: code) == nil)
  }

  @Test func aPlainCableHasOneCodeAndAShortName() {
    // A file writes every cable the same way. Only the pattern shortens a plain one to its total.
    let plain: [(cable: Cable, code: String, abbreviation: String)] = [
      (Cable(over: 1, under: 1, cross: .front), "1/1lc", "C2F"),
      (Cable(over: 2, under: 2, cross: .back), "2/2rc", "C4B"),
      (Cable(over: 3, under: 3, cross: .front), "3/3lc", "C6F"),
    ]
    for e in plain {
      #expect(e.cable.code == e.code && e.cable.abbreviation == e.abbreviation)
      #expect(Cable(code: e.code) == e.cable)
      #expect(Cable(code: e.abbreviation.lowercased()) == nil)  // "c2f" isn't a code
    }
  }

  @Test func aDesignKeepsTheNewOnes() throws {
    let held = Stitch.cable(Cable(over: 2, middle: 1, under: 2, cross: .back, purled: true))
    let twist = Stitch.cable(Cable(over: 1, under: 1, cross: .front, twisted: true))
    let design = Design(chart: Chart(try StitchChart(rows: [times(5, [held]) + times(2, [twist]), times(7, [k])])))
    #expect(try Design(fileData: design.fileData()) == design)
  }

  // MARK: where each strand goes

  /// "from → to", and p when purled.
  private func places(_ cable: Cable) -> [String] {
    cable.strands.map { "\($0.from) → \($0.to)\($0.purled ? " p" : "")" }
  }

  @Test func aLeftCross() {
    // 3 over 2, 1 held between: cells u u m o o o become o o o m u u.
    let c = Cable(over: 3, middle: 1, under: 2, cross: .front)
    #expect(places(c) == ["0..<2 → 4..<6", "2..<3 → 3..<4", "3..<6 → 0..<3"])
  }

  @Test func aRightCross() {
    // The mirror: o o o m u u become u u m o o o.
    let c = Cable(over: 3, middle: 1, under: 2, cross: .back)
    #expect(places(c) == ["4..<6 → 0..<2", "3..<4 → 2..<3", "0..<3 → 3..<6"])
  }

  @Test func withoutAMiddleThereAreTwo() {
    #expect(places(Cable(over: 2, under: 1, cross: .front)) == ["0..<1 → 2..<3", "1..<3 → 0..<2"])
    #expect(places(Cable(over: 2, under: 1, cross: .back)) == ["2..<3 → 0..<1", "0..<2 → 1..<3"])
  }

  @Test func equalSidesLeaveTheMiddleWhereItIs() {
    let c = Cable(over: 2, middle: 1, under: 2, cross: .front)
    #expect(c.strands[1].from == 2..<3 && c.strands[1].to == 2..<3)
  }

  @Test func purledMeansTheMiddleWhenThereIsOne() {
    // As in a book's 2/1/2 RPC: both pairs are knit, and only the stitch between them is purled.
    for cross in [Cable.Cross.front, .back] {
      let held = Cable(over: 2, middle: 1, under: 2, cross: cross, purled: true)
      #expect(held.strands.map(\.purled) == [false, true, false], "\(cross)")
      let plain = Cable(over: 2, under: 1, cross: cross, purled: true)
      #expect(plain.strands.map(\.purled) == [true, false], "\(cross)")
    }
  }

  @Test func everyPlaceIsLeftOnceAndFilledOnce() {
    for c in Self.all {
      let places = Array(0..<c.span)
      #expect(c.strands.flatMap(\.from).sorted() == places, "\(c.code) from")
      #expect(c.strands.flatMap(\.to).sorted() == places, "\(c.code) to")
      #expect(c.strands.allSatisfy { $0.from.count == $0.to.count && !$0.from.isEmpty }, "\(c.code)")
      #expect(c.strands.last?.from.count == c.over, "\(c.code): the top strand comes last")
    }
  }

  @Test func aRightCrossMirrorsALeftOne() {
    func flipped(_ r: Range<Int>, _ span: Int) -> Range<Int> { (span - r.upperBound)..<(span - r.lowerBound) }
    for left in Self.all where left.cross == .front {
      var right = left
      right.cross = .back
      #expect(right.strands.map(\.from) == left.strands.map { flipped($0.from, left.span) }, "\(left.code)")
      #expect(right.strands.map(\.to) == left.strands.map { flipped($0.to, left.span) }, "\(left.code)")
    }
  }

  // MARK: how to work it, from both sides (the WS wording is to confirm)

  @Test func aPlainCableFromTheWS() {
    // What the RS shows as a knit is a purl from the WS, and the lower strand is reached first there.
    // Held toward the knitter, it's behind as the RS sees it, so "in front" is right on both sides.
    let c4f = Cable(over: 2, under: 2, cross: .front)
    #expect(c4f.howTo(on: .rs) == "Slip 2 to a cable needle, hold in front, k2, then k2 from the cable needle.")
    #expect(c4f.howTo(on: .ws) == "Slip 2 to a cable needle, hold in front, p2, then p2 from the cable needle.")
  }

  @Test func theOtherStrandWaitsOnTheWS() {
    // Unequal sides tell the strands apart: 2 over 1 purled.
    let left = Cable(over: 2, under: 1, cross: .front, purled: true)
    #expect(left.howTo(on: .ws) == "Slip 1 to a cable needle, hold in front, p2, then k1 from the cable needle.")
    let right = Cable(over: 2, under: 1, cross: .back, purled: true)
    #expect(right.howTo(on: .ws) == "Slip 2 to a cable needle, hold in back, k1, then p2 from the cable needle.")
  }

  @Test func aHeldMiddleComesBackToTheLeftNeedle() {
    let c = Cable(over: 2, middle: 1, under: 2, cross: .back, purled: true)
    #expect(
      c.howTo(on: .rs)
        == "Slip 3 to a cable needle, hold in back, k2, slip the last 1 from the cable needle back to the left "
        + "needle, p1, then k2 from the cable needle.")
    #expect(
      c.howTo(on: .ws)
        == "Slip 3 to a cable needle, hold in back, p2, slip the last 1 from the cable needle back to the left "
        + "needle, k1, then p2 from the cable needle.")
  }

  @Test func theWaitingSideAndTheMiddleAreSlippedTogether() {
    // 3 over 1 with 2 held. On the RS the top 3 wait with the middle: 5. On the WS the lower 1 does: 3.
    let c = Cable(over: 3, middle: 2, under: 1, cross: .front)
    #expect(
      c.howTo(on: .rs)
        == "Slip 5 to a cable needle, hold in front, k1, slip the last 2 from the cable needle back to the left "
        + "needle, k2, then k3 from the cable needle.")
    #expect(
      c.howTo(on: .ws)
        == "Slip 3 to a cable needle, hold in front, p3, slip the last 2 from the cable needle back to the left "
        + "needle, p2, then p1 from the cable needle.")
  }

  @Test func aTwistWorksTheKnitsThroughTheBackLoop() {
    // Only the stitches that show as knits are twisted; the purled background isn't.
    let lt = Cable(over: 1, under: 1, cross: .front, twisted: true)
    #expect(
      lt.howTo(on: .rs) == "Slip 1 to a cable needle, hold in front, k1 tbl, then k1 tbl from the cable needle.")
    let lpt = Cable(over: 1, under: 1, cross: .front, purled: true, twisted: true)
    #expect(lpt.howTo(on: .rs) == "Slip 1 to a cable needle, hold in front, p1, then k1 tbl from the cable needle.")
    #expect(lpt.howTo(on: .ws) == "Slip 1 to a cable needle, hold in front, p1 tbl, then k1 from the cable needle.")
  }

  @Test func aStitchPassesItsCablesWordsOn() {
    for side in [Side.rs, .ws] {
      #expect(Stitch.c4b.howTo(on: side) == Cable(over: 2, under: 2, cross: .back).howTo(on: side))
      for s in Stitch.simple { #expect(s.howTo(on: side) == nil, "\(s)") }  // the name says it
    }
  }

  // MARK: in a chart

  @Test func aCableMayBeOnAWSRow() throws {
    let held = Stitch.cable(Cable(over: 2, middle: 1, under: 2, cross: .front, purled: true))
    let c = try StitchChart(rows: [times(5, [k]), times(5, [held])])
    #expect(c.issues(for: .flat).isEmpty)
    #expect(c.issues(for: .round).isEmpty)
    #expect(PatternWriter.row(1, of: c, label: 2, edgeStitches: 0) == "Row 2 (WS): *2/1/2 LPC; rep from * to end.")
  }

  @Test func aBrokenOneOnAWSRowIsStillFlagged() throws {
    let held = Stitch.cable(Cable(over: 2, middle: 1, under: 2, cross: .front))
    let c = try StitchChart(rows: [times(4, [k]), times(4, [held])])  // 4 cells of the 5 it needs
    #expect(c.issues(for: .flat) == [ChartIssue(row: 1, kind: .brokenCable(cols: [0, 1, 2, 3]), delta: 4)])
  }
}
#endif
