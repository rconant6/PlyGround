// The stitches books use: what each takes and makes, its words on both sides, its place in the file and in the
// groups. The counts are arithmetic; the words, leans and symbols are to confirm with the knitter.
import Foundation
import Testing

@testable import PlyCore

@Suite("More stitches") struct MoreStitchesTests {
  private let k = Stitch.knit
  private let p = Stitch.purl

  struct Expected: Sendable {
    let stitch: Stitch, consumes: Int, produces: Int, lean: Stitch.Lean?, rs: String, ws: String
  }

  static let table: [Expected] = [
    .init(stitch: .p2tog, consumes: 2, produces: 1, lean: .right, rs: "p2tog", ws: "k2tog"),
    .init(stitch: .ssp, consumes: 2, produces: 1, lean: .left, rs: "ssp", ws: "ssk"),
    .init(stitch: .k3tog, consumes: 3, produces: 1, lean: .right, rs: "k3tog", ws: "p3tog"),
    .init(stitch: .sssk, consumes: 3, produces: 1, lean: .left, rs: "sssk", ws: "sssp"),
    .init(stitch: .sk2p, consumes: 3, produces: 1, lean: .left, rs: "sk2p", ws: "sssp"),
    .init(stitch: .cdd, consumes: 3, produces: 1, lean: nil, rs: "s2kp", ws: "s2pp"),
    // Made from the strand between two stitches, so they take none.
    .init(stitch: .m1L, consumes: 0, produces: 1, lean: nil, rs: "m1L", ws: "m1Lp"),
    .init(stitch: .m1R, consumes: 0, produces: 1, lean: nil, rs: "m1R", ws: "m1Rp"),
    .init(stitch: .kfb, consumes: 1, produces: 2, lean: nil, rs: "kfb", ws: "pfb"),
  ]

  @Test(arguments: table)
  func theTable(_ e: Expected) {
    #expect(e.stitch.consumes == e.consumes)
    #expect(e.stitch.produces == e.produces)
    #expect(e.stitch.lean == e.lean)
    #expect(e.stitch.abbreviation(on: .rs) == e.rs)
    #expect(e.stitch.abbreviation(on: .ws) == e.ws)
    #expect(e.stitch.span == 1)
    #expect(e.stitch.cable == nil)
    #expect(!e.stitch.symbol.isEmpty)
    #expect(!e.stitch.name.isEmpty)
  }

  @Test func simpleIsEveryStitchButTheCables() {
    #expect(
      Stitch.simple == [
        .knit, .purl, .yo, .k2tog, .ssk, .noStitch, .ktbl, .slip,
        .p2tog, .ssp, .k3tog, .sssk, .sk2p, .cdd, .m1L, .m1R, .kfb,
      ]
    )
    let shown = Stitch.simple.map(\.symbol).filter { !$0.isEmpty }
    #expect(Set(shown).count == shown.count)  // no two share a symbol
  }

  // MARK: cables as a payload

  @Test func aCableAnswersForItsNumbers() {
    let s = Stitch.cable(Cable(over: 2, under: 1, cross: .front, purled: true))
    #expect(s.cable == Cable(over: 2, under: 1, cross: .front, purled: true))
    #expect(s.span == 3 && s.cable?.cross == .front && s.lean == nil)
    #expect(s.consumes == 1 && s.produces == 1)  // per cell, as every cable
    #expect(s.abbreviation(on: .rs) == "2/1 LPC" && s.abbreviation(on: .ws) == "2/1 LPC")
    #expect(s.symbol == "" && s.name == "2/1 left purl cross")
  }

  @Test func theOldNamesAreTheSameCables() {
    #expect(Stitch.c2f == .cable(Cable(over: 1, under: 1, cross: .front)))
    #expect(Stitch.c2b == .cable(Cable(over: 1, under: 1, cross: .back)))
    #expect(Stitch.c4f == .cable(Cable(over: 2, under: 2, cross: .front)))
    #expect(Stitch.c4b == .cable(Cable(over: 2, under: 2, cross: .back)))
  }

  // MARK: groups

  @Test func everySimpleStitchIsInOneGroup() {
    let grouped = StitchGroup.allCases.flatMap(\.stitches)
    let simple = grouped.filter { Stitch.simple.contains($0) }
    #expect(simple.count == Stitch.simple.count)
    #expect(Set(simple) == Set(Stitch.simple))
    #expect(Set(grouped).count == grouped.count)
    #if M10_5_S2
    #expect(
      StitchGroup.allCases.map(\.name) == ["Basic", "Decreases", "Increases", "Cables", "Bobbles and wraps"])
    #else
    #expect(StitchGroup.allCases.map(\.name) == ["Basic", "Decreases", "Increases", "Cables"])
    #endif
  }

  @Test func theCablesOffered() {
    // The usual sizes, each front then back (to confirm).
    var offered = ["C2F", "C2B", "C4F", "C4B", "C6F", "C6B", "2/1 LPC", "2/1 RPC", "2/2 LPC", "2/2 RPC"]
    #if M10_5_S2
    offered += ["2/1/2 LPC", "2/1/2 RPC", "1/1 LT", "1/1 RT", "1/1 LPT", "1/1 RPT"]
    #endif
    #expect(StitchGroup.cables.stitches.map { $0.abbreviation(on: .rs) } == offered)
  }

  // MARK: the file

  @Test func everySimpleStitchComesBackFromItsCode() {
    for s in Stitch.simple { #expect(Stitch(code: s.code) == s, "\(s.code)") }
    // The strings in files and in the stitch library.
    let old: [Stitch] = [
      .knit, .purl, .yo, .k2tog, .ssk, .noStitch, .ktbl, .slip, .c2f, .c2b, .c4f, .c4b,
    ]
    #if M10_5_S1
    let cables = ["1/1lc", "1/1rc", "2/2lc", "2/2rc"]
    #else
    let cables = ["c2f", "c2b", "c4f", "c4b"]
    #endif
    #expect(
      old.map(\.code) == ["knit", "purl", "yo", "k2tog", "ssk", "noStitch", "ktbl", "slip"] + cables
    )
    #expect(Stitch(code: "3/1rc") == .cable(Cable(over: 3, under: 1, cross: .back)))
    #expect(Stitch(code: "K2TOG") == nil && Stitch(code: "") == nil)
  }

  @Test func aStitchIsOneBareString() throws {
    let row: [Stitch] = [.kfb, .c4f, .cable(Cable(over: 3, under: 1, cross: .back))]
    let data = try JSONEncoder().encode(row)
    #if M10_5_S1
    let c4f = "2/2lc"
    #else
    let c4f = "c4f"
    #endif
    #expect(try JSONDecoder().decode([String].self, from: data) == ["kfb", c4f, "3/1rc"])
    #expect(try JSONDecoder().decode([Stitch].self, from: data) == row)
  }

  @Test func aDesignKeepsThem() throws {
    let lpc = Stitch.cable(Cable(over: 2, under: 1, cross: .front, purled: true))
    let chart = try StitchChart(rows: [[.kfb, .cdd, .m1L, lpc, lpc, lpc], times(6, [k])])
    let design = Design(chart: Chart(chart))
    #expect(try Design(fileData: design.fileData()) == design)
  }

  @Test func anUnknownStitchIsUnreadable() throws {
    let text = String(decoding: try Design().fileData(), as: UTF8.self)
    #expect(text.contains("\"purl\""))
    let odd = text.replacingOccurrences(of: "\"purl\"", with: "\"bobble\"")
    #expect(throws: DesignError.unreadable) { try Design(fileData: Data(odd.utf8)) }
  }

  // MARK: in a chart

  private func rows(_ row: [Stitch]) throws -> StitchChart {
    try StitchChart(rows: [row, times(row.count, [k])])
  }

  @Test func aDoubleDecreaseNeedsTwoIncreases() throws {
    // yo, cdd, yo takes 3 and makes 3.
    #expect(try rows([.yo, .cdd, .yo]).issues(for: .round).isEmpty)
    // With one yo it takes 3 and makes 2.
    let short = try rows([.yo, .cdd]).issues(for: .round)
    #expect(short.first == ChartIssue(row: 0, kind: .unbalanced, delta: -1))
  }

  @Test func kfbCountsAsTwo() throws {
    // kfb, k2tog: takes 1 + 2, makes 2 + 1. The next row has 3 stitches to work, not 2.
    let c = try StitchChart(rows: [[.kfb, .k2tog]])
    #expect(c.consumed(inRow: 0) == 3 && c.produced(inRow: 0) == 3)
  }

  @Test func aThreeCellCableIsOneUnit() throws {
    let lpc = Stitch.cable(Cable(over: 2, under: 1, cross: .front, purled: true))
    let rpc = Stitch.cable(Cable(over: 2, under: 1, cross: .back, purled: true))
    var c = try StitchChart(rows: [times(6, [p])])
    try c.place(rpc, col: 0, row: 0)
    try c.place(lpc, col: 3, row: 0)
    // Side by side but different, so they stay two whole cables.
    #expect(c.units(inRow: 0).map(\.cols) == [0..<3, 3..<6])
    #expect(c.units(inRow: 0).allSatisfy { !$0.broken })
    // RS reads right to left.
    #expect(
      PatternWriter.row(0, of: c, label: 1, edgeStitches: 0, construction: .round)
        == "Rnd 1: *2/1 LPC, 2/1 RPC; rep from * around.")
  }

  @Test func writtenOnBothSides() throws {
    let c = try StitchChart(rows: [[.m1L, .cdd, .kfb], [.m1L, .cdd, .kfb]])
    #expect(PatternWriter.row(0, of: c, label: 1, edgeStitches: 0) == "Row 1 (RS): *kfb, s2kp, m1L; rep from * to end.")
    #expect(PatternWriter.row(1, of: c, label: 2, edgeStitches: 0) == "Row 2 (WS): *m1Lp, s2pp, pfb; rep from * to end.")
  }
}
