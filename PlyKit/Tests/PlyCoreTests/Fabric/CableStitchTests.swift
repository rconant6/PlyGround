// Step S1's tests (M5): the new stitches, cell by cell.
// Abbreviations and symbols are the stage page's (CYC-style), all to confirm with the knitter.
import Testing

@testable import PlyCore

@Suite("New stitches") struct CableStitchTests {
  #if M10_S1
    typealias Cross = Cable.Cross
  #else
    typealias Cross = Stitch.Cross
  #endif
  struct Expected: Sendable {
    let stitch: Stitch, span: Int, cross: Cross?, rs: String, ws: String, symbol: String
  }

  static let table: [Expected] = [
    // A twisted knit shows twisted on the RS; from the WS it's purled through the back loop.
    .init(stitch: .ktbl, span: 1, cross: nil, rs: "k1tbl", ws: "p1tbl", symbol: "Q"),
    // Slipped purlwise with the yarn on the WS both times, so the strand stays out of sight.
    .init(stitch: .slip, span: 1, cross: nil, rs: "sl1 wyib", ws: "sl1 wyif", symbol: "V"),
    // Cables: "front" holds the first stitches in front (a left cross), "back" behind (a right cross).
    // The symbol is empty: the editor draws the crossing over the cells.
    .init(stitch: .c2f, span: 2, cross: .front, rs: "C2F", ws: "C2F", symbol: ""),
    .init(stitch: .c2b, span: 2, cross: .back, rs: "C2B", ws: "C2B", symbol: ""),
    .init(stitch: .c4f, span: 4, cross: .front, rs: "C4F", ws: "C4F", symbol: ""),
    .init(stitch: .c4b, span: 4, cross: .back, rs: "C4B", ws: "C4B", symbol: ""),
  ]

  @Test(arguments: table)
  func theTable(_ e: Expected) {
    #expect(e.stitch.span == e.span)
    #expect(e.stitch.cross == e.cross)
    #expect(e.stitch.abbreviation(on: .rs) == e.rs)
    #expect(e.stitch.abbreviation(on: .ws) == e.ws)
    #expect(e.stitch.symbol == e.symbol)
    #expect(!e.stitch.name.isEmpty)
    #expect(e.stitch.lean == nil)
  }

  @Test(arguments: table)
  func everyNewCellTakesOneAndMakesOne(_ e: Expected) {
    // Counting per cell: a C4F is four cells, so as a whole it takes four and makes four.
    #expect(e.stitch.consumes == 1)
    #expect(e.stitch.produces == 1)
  }

  @Test func theOldStitchesSpanOneCellAndDontCross() {
    for s in [Stitch.knit, .purl, .yo, .k2tog, .ssk, .noStitch] {
      #expect(s.span == 1, "\(s)")
      #expect(s.cross == nil, "\(s)")
    }
  }

  #if !M10_S1  // allCases and raw values go: MoreStitchesTests has the order, CableTests the file names
    @Test func newStitchesAreAppendedInTheBrushOrder() {
      // BrushBar lists allCases in order, and the old six keep their places.
      #expect(
        Stitch.allCases == [.knit, .purl, .yo, .k2tog, .ssk, .noStitch, .ktbl, .slip, .c2f, .c2b, .c4f, .c4b]
      )
    }

    @Test func rawValuesAreTheFileNames() {
      // Written once into v4 files, so never renamed.
      #expect(Stitch.allCases.suffix(6).map(\.rawValue) == ["ktbl", "slip", "c2f", "c2b", "c4f", "c4b"])
    }
  #endif

  @Test func aCellsStitchCanBeSetKeepingItsColor() {
    var cell = ColorStitch(.knit, color: 2)
    cell.stitch = .c4f
    #expect(cell == ColorStitch(.c4f, color: 2))
    var bare = Stitch.purl
    bare.stitch = .ktbl  // a Stitch is its own cell: setting its stitch replaces it
    #expect(bare == .ktbl)
  }
}
