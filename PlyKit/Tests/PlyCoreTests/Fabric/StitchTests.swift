// Step P4's tests.
import Testing

@testable import PlyCore

@Suite("Stitch") struct StitchTests {
  struct Expected: Sendable {
    let stitch: Stitch, consumes: Int, produces: Int, rs: String, ws: String
  }

  static let table: [Expected] = [
    .init(stitch: .knit, consumes: 1, produces: 1, rs: "k", ws: "p"),
    .init(stitch: .purl, consumes: 1, produces: 1, rs: "p", ws: "k"),
    .init(stitch: .yo, consumes: 0, produces: 1, rs: "yo", ws: "yo"),
    .init(stitch: .k2tog, consumes: 2, produces: 1, rs: "k2tog", ws: "p2tog"),
    .init(stitch: .ssk, consumes: 2, produces: 1, rs: "ssk", ws: "ssp"),
    .init(stitch: .noStitch, consumes: 0, produces: 0, rs: "", ws: ""),
  ]

  @Test(arguments: table)
  func theTable(_ e: Expected) {
    #expect(e.stitch.consumes == e.consumes)
    #expect(e.stitch.produces == e.produces)
    #expect(e.stitch.abbreviation(on: .rs) == e.rs)
    #expect(e.stitch.abbreviation(on: .ws) == e.ws)
  }

  @Test func tableCoversEveryStitch() {
    #expect(Set(Self.table.map(\.stitch)) == Set(Stitch.allCases))
  }

  @Test func yoThenK2togNetsZero() {
    let pair: [Stitch] = [.yo, .k2tog]
    #expect(pair.map(\.consumes).reduce(0, +) == 2)
    #expect(pair.map(\.produces).reduce(0, +) == 2)
  }

  @Test(arguments: Stitch.allCases)
  func wrongSideDiffersExceptYoAndNoStitch(_ s: Stitch) {
    let same = s.abbreviation(on: .rs) == s.abbreviation(on: .ws)
    #expect(same == (s == .yo || s == .noStitch))
  }

  @Test func symbolsFollowTheChartConvention() {
    // CYC symbols; to confirm with the knitter.
    #expect(Stitch.knit.symbol == "")
    #expect(Stitch.purl.symbol == "•")
    #expect(Stitch.yo.symbol == "○")
    #expect(Stitch.k2tog.symbol == "⟋")
    #expect(Stitch.ssk.symbol == "⟍")
    #expect(Stitch.noStitch.symbol == "")
  }

  @Test func sideStartsOnRSAndAlternates() {
    #expect(Side(row: 0) == .rs)
    #expect(Side(row: 1) == .ws)
    #expect(Side(row: 2) == .rs)
    #expect(Side(row: 101) == .ws)
    #expect(Side(row: 420) == .rs)
    #expect(Side.rs.label == "RS")
    #expect(Side.ws.label == "WS")
  }
}
