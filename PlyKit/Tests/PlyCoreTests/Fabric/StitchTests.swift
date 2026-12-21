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
  ] + m5
  #if M5_S1
    // M5's stitches: their own suite (CableStitchTests) checks them in full.
    static let m5: [Expected] = [
      .init(stitch: .ktbl, consumes: 1, produces: 1, rs: "k1tbl", ws: "p1tbl"),
      .init(stitch: .slip, consumes: 1, produces: 1, rs: "sl1 wyib", ws: "sl1 wyif"),
      .init(stitch: .c2f, consumes: 1, produces: 1, rs: "C2F", ws: "C2F"),
      .init(stitch: .c2b, consumes: 1, produces: 1, rs: "C2B", ws: "C2B"),
      .init(stitch: .c4f, consumes: 1, produces: 1, rs: "C4F", ws: "C4F"),
      .init(stitch: .c4b, consumes: 1, produces: 1, rs: "C4B", ws: "C4B"),
    ]
  #else
    static let m5: [Expected] = []
  #endif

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
    #if M5_S1
      // A cable is written the same on either side (it's worked on RS rows).
      #expect(same == (s == .yo || s == .noStitch || s.span > 1))
    #else
      #expect(same == (s == .yo || s == .noStitch))
    #endif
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
