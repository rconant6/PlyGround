// One row as what she works: how many it takes and makes, the order on each side, what it shows, and the
// moves. A row is written in the order an RS row is worked, right to left. Counts are worked by hand.
#if M10_6_P1
import Testing

@testable import PlyCore

@Suite("Row") struct RowTests {
  private let k = Stitch.knit
  private let p = Stitch.purl

  /// k2, then *yo, k2tog, k1* 3 times, then p1: takes 2 + 9 + 1, makes the same.
  private let lace = Row([
    .plain(2), .group([.stitch(.yo), .stitch(.k2tog), .stitch(.knit)], .toFill(3)), .stitch(.purl),
  ])

  // MARK: counts

  @Test func aRowTakesAndMakesItsParts() {
    #expect(lace.takes() == 12 && lace.makes() == 12)
    #expect(Row([]).takes() == 0 && Row([]).makes() == 0)
    // 88 → 80, the hat's first decrease round: *k9, k2tog* 8 times.
    let crown = Row([.group([.plain(9), .stitch(.k2tog)], .toFill(8))])
    #expect(crown.takes() == 88 && crown.makes() == 80)
  }

  @Test func aStitchCountsEveryPlaceItCovers() {
    #expect(Work.stitch(.c4f).takes(pass: 0) == 4 && Work.stitch(.c4f).makes(pass: 0) == 4)
    #expect(Work.stitch(.c4f, count: 3).takes(pass: 0) == 12)
    #expect(Work.stitch(.cdd).takes(pass: 0) == 3 && Work.stitch(.cdd).makes(pass: 0) == 1)
    #expect(Work.stitch(.kfb).takes(pass: 0) == 1 && Work.stitch(.kfb).makes(pass: 0) == 2)
    #expect(Work.stitch(.yo).takes(pass: 0) == 0 && Work.stitch(.yo).makes(pass: 0) == 1)
    #expect(Work.marker.takes(pass: 0) == 0 && Work.marker.makes(pass: 0) == 0)
  }

  @Test func aGrowingRepeatIsWorkedMoreOnLaterPasses() {
    let times = Work.Times.toFill(1, gains: 2)
    #expect((0..<4).map { times.count(pass: $0) } == [1, 3, 5, 7])
    #expect(Work.Times.exactly(4).count(pass: 9) == 4)
    let row = Row([.stitch(.yo), .group([.plain(2)], times), .stitch(.yo)])
    #expect(row.takes() == 2 && row.takes(pass: 3) == 14)
    #expect(row.makes() == 4 && row.makes(pass: 3) == 16)
    #expect(row.gains == 2 && lace.gains == 0)
  }

  @Test func aRowGainsWhatItsLargestPartDoes() {
    // The shawl grows by the same box in each half: the row's gain is one half's, not both added up.
    let half = Work.group([.plain(2)], .toFill(1, gains: 2))
    #expect(Row([half, .stitch(.knit), half]).gains == 2)
    #expect(Row([half, .group([.plain(1)], .toFill(1, gains: 3))]).gains == 3)
    #expect(Row([]).gains == 0)
  }

  @Test func noPlainStitchesIsNothing() {
    // A template with no garter edge still says `.plain(edge)`.
    #expect(Row([.plain(0), .stitch(.knit), .plain(0)]) == Row([.stitch(.knit)]))
  }

  // MARK: which way it's worked

  @Test func aWSRowIsWorkedFromTheOtherEnd() {
    #expect(lace.worked(on: .rs) == lace.work)
    #expect(
      lace.worked(on: .ws) == [
        .stitch(.purl), .group([.stitch(.knit), .stitch(.k2tog), .stitch(.yo)], .toFill(3)), .plain(2),
      ])
  }

  // MARK: what it shows

  @Test func itShowsLeftToRight() {
    #expect(stitches(lace.seen(on: .rs)) == [p] + times(3, [k, .k2tog, .yo]) + [k, k])
  }

  @Test func garterAndChartStitchesDifferOnTheWS() {
    // `.plain` is knit whichever side she's on, so on the WS it shows a bump. A chart's stitch is drawn as
    // the RS sees it, so it shows itself on both.
    let row = Row([.plain(2), .stitch(.knit, count: 3)])
    #expect(stitches(row.seen(on: .rs)) == [k, k, k, k, k])
    #expect(stitches(row.seen(on: .ws)) == [k, k, k, p, p])
  }

  @Test func colorsStayWithTheirStitches() {
    let row = Row([.plain(1), .stitch(.c2f, color: 2), .stitch(.kfb, color: 1)])
    #expect(row.seen(on: .rs).map(\.color) == [1, 1, 2, 2, 0])  // plain stitches are always A
    #expect(row.isColored && !lace.isColored)
    #expect(Row([.group([.stitch(.knit, color: 1)], .toFill(2))]).isColored)
  }

  @Test(arguments: [Side.rs, .ws], [0, 2])
  func itShowsAsManyAsItMakes(side: Side, pass: Int) {
    let row = Row([.plain(3), .group([.stitch(.kfb), .stitch(.c4b), .marker], .toFill(2, gains: 1)), .stitch(.cdd)])
    #expect(row.seen(on: side, pass: pass).count == row.makes(pass: pass))
  }

  // MARK: its moves

  @Test func garterIsKnitOnBothSides() {
    // A move's stitch is named for the RS, so knitting on the WS is `.purl`.
    let row = Row([.plain(4)])
    #expect(row.moves(on: .rs) == [.work(.knit, count: 4)])
    #expect(row.moves(on: .ws) == [.work(.purl, count: 4)])
    #expect(row.moves(on: .rs)[0].words(on: .rs) == "k4")
    #expect(row.moves(on: .ws)[0].words(on: .ws) == "k4")
  }

  @Test func aChartsKnitIsPurledOnTheWS() {
    let row = Row([.stitch(.knit, count: 4)])
    #expect(row.moves(on: .rs)[0].words(on: .rs) == "k4")
    #expect(row.moves(on: .ws)[0].words(on: .ws) == "p4")
  }

  @Test func aRepeatGivesItsMovesEachTime() {
    let row = Row([.marker, .group([.stitch(.yo), .stitch(.k2tog, color: 1)], .toFill(1, gains: 1))])
    let once: [Move] = [.work(.yo), .work(.k2tog, color: 1)]
    #expect(row.moves(on: .rs) == [.slipMarker] + once)
    #expect(row.moves(on: .rs, pass: 2) == [.slipMarker] + once + once + once)
    #expect(row.moves(on: .ws) == [.work(.k2tog, color: 1), .work(.yo), .slipMarker])
  }

  @Test(arguments: [Side.rs, .ws])
  func workingItShowsWhatItSays(side: Side) throws {
    // The two readings of one row, its picture and its moves, checked against each other through the hands.
    let row = Row([.plain(2), .group([.stitch(.yo), .stitch(.k2tog), .stitch(.kfb, color: 1)], .toFill(3)), .stitch(.purl)])
    let n = row.takes()
    var h = Hands(castOn: n)
    if side == .ws { try h.apply([.slip(n, from: .left, to: .right), .turn]) }
    try h.apply(row.moves(on: side))
    #expect(h.left.isEmpty)
    if side == .ws { try h.apply(.turn) }
    let loops = side == .rs ? h.right : h.left
    #expect(loops.map { ColorStitch($0.stitch, color: $0.color) } == row.seen(on: side))
  }
}
#endif
