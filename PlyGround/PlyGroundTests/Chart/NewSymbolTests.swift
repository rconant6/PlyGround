// The chart symbols for held middles, twists, bobbles and wraps. How they look is to confirm with the knitter;
// these check where the lines go, and that no two stitches share a drawing.
import PlyCore
import SwiftUI
import Testing

@testable import PlyGround

@MainActor
@Suite("New symbols") struct NewSymbolTests {
  /// 10 points a cell, 20 high; y runs down, so the bottom edge is y = 20.
  private func shape(_ cable: Cable) -> CableShape {
    CableShape(cable: cable, rect: CGRect(x: 0, y: 0, width: 10 * CGFloat(cable.span), height: 20))
  }
  /// Whether a line passes within half a point of (x, y).
  private func passes(_ path: Path, _ x: CGFloat, _ y: CGFloat) -> Bool {
    path.strokedPath(StrokeStyle(lineWidth: 1)).contains(CGPoint(x: x, y: y))
  }

  // MARK: a cable's bands

  @Test func aHeldMiddleIsABandOfItsOwn() {
    // 2/1/2 left: the lower pair 0...20 → 30...50, the middle 20...30 all the way, the top pair 30...50 → 0...20.
    let bands = shape(Cable(over: 2, middle: 1, under: 2, cross: .front)).bands
    #expect(bands.count == 3)
    #expect(bands[0].area.contains(CGPoint(x: 10, y: 19)) && bands[0].area.contains(CGPoint(x: 40, y: 1)))
    #expect(bands[1].area.boundingRect == CGRect(x: 20, y: 0, width: 10, height: 20))
    #expect([2, 10, 18].allSatisfy { passes(bands[1].sides, 20, $0) && passes(bands[1].sides, 30, $0) })
    #expect(bands[2].area.contains(CGPoint(x: 40, y: 19)) && bands[2].area.contains(CGPoint(x: 10, y: 1)))
  }

  @Test func anUnevenMiddleMovesOver() {
    // 3 over 1 with 1 held: the middle goes from cell 1 to cell 3, x 10...20 → 30...40.
    let middle = shape(Cable(over: 3, middle: 1, under: 1, cross: .front)).bands[1]
    #expect(passes(middle.sides, 20, 10) && passes(middle.sides, 30, 10))  // halfway up
    #expect(passes(middle.sides, 15, 15) && !passes(middle.sides, 35, 15))  // a quarter: still to the left
  }

  @Test func theDotsAreOnTheMiddleWhenItsPurled() {
    let held = shape(Cable(over: 2, middle: 1, under: 2, cross: .front, purled: true))
    #expect(held.dots.map(\.x) == [25])
    #expect(held.dots.allSatisfy { abs($0.y - 4) < 0.01 })  // 0.2 of the way down
    let two = shape(Cable(over: 1, middle: 2, under: 1, cross: .back, purled: true))
    #expect(two.dots.map(\.x) == [15, 25])
  }

  @Test func onlyTheKnitStrandsAreTwisted() {
    func twisted(_ c: Cable) -> [Bool] { shape(c).bands.map(\.twisted) }
    #expect(twisted(Cable(over: 1, under: 1, cross: .front)) == [false, false])
    #expect(twisted(Cable(over: 1, under: 1, cross: .front, twisted: true)) == [true, true])
    #expect(twisted(Cable(over: 1, under: 1, cross: .front, purled: true, twisted: true)) == [false, true])
    #expect(
      twisted(Cable(over: 2, middle: 1, under: 2, cross: .back, purled: true, twisted: true)) == [true, false, true])
  }

  // MARK: as drawn

  private static let light = YarnColor(name: "Cream", red: 0.95, green: 0.92, blue: 0.85)
  private static let dark = YarnColor(name: "Navy", red: 0.10, green: 0.12, blue: 0.25)

  /// One row of cells in one yarn, as the chart draws it.
  private func pixels(_ row: [Stitch], in yarn: YarnColor) throws -> Data {
    let chart = Chart<ColorStitch>(try Chart<Stitch>(rows: [row]))
    let drawing = ChartDrawing(chart: chart, colors: [yarn], construction: .flat, cellSize: 24)
    let canvas = Canvas { ctx, _ in drawing.drawCellsOnly(&ctx) }
      .frame(width: drawing.gridSize.width, height: drawing.gridSize.height)
    let image = try #require(ImageRenderer(content: canvas).cgImage)
    return try #require(image.dataProvider?.data) as Data
  }

  /// The first two stitches drawn alike, if any are.
  private func twins(_ stitches: [Stitch], in yarn: YarnColor) throws -> String? {
    var seen: [Data: Stitch] = [:]
    for s in stitches {
      let drawn = try pixels(Array(repeating: s, count: s.span), in: yarn)
      if let other = seen[drawn] { return "\(s.name) looks like \(other.name)" }
      seen[drawn] = s
    }
    return nil
  }

  @Test func everyOfferedStitchLooksDifferent() throws {
    let offered = StitchGroup.allCases.flatMap(\.stitches)
    #expect(try twins(offered, in: Self.light) == nil)
    #expect(try twins(offered, in: Self.dark) == nil)
  }

  @Test func everyBobbleAndWrapLooksDifferent() throws {
    let bobbles = stride(from: 3, through: 7, by: 2).flatMap { s in
      stride(from: 0, through: 6, by: 2).map { Stitch.bobble(Bobble(stitches: s, rows: $0)) }
    }
    let wraps = Wrap.okStitches.flatMap { s in Wrap.okTurns.map { Stitch.wrap(Wrap(stitches: s, turns: $0)) } }
    #expect(try twins(bobbles + wraps, in: Self.light) == nil)
    #expect(try twins(bobbles + wraps, in: Self.dark) == nil)
  }

  @Test func theTwistAndTheMiddleShow() throws {
    // Cables that differ in one thing only.
    let cables: [Cable] = [
      Cable(over: 2, under: 2, cross: .front), Cable(over: 2, under: 2, cross: .front, twisted: true),
      Cable(over: 2, under: 2, cross: .front, purled: true),
      Cable(over: 2, under: 2, cross: .front, purled: true, twisted: true),
      Cable(over: 2, middle: 1, under: 1, cross: .front), Cable(over: 1, middle: 1, under: 2, cross: .front),
      Cable(over: 2, middle: 1, under: 1, cross: .front, purled: true),
      Cable(over: 1, middle: 2, under: 1, cross: .front),
    ]
    #expect(try twins(cables.map(Stitch.cable), in: Self.light) == nil)
    #expect(try twins(cables.map(Stitch.cable), in: Self.dark) == nil)
  }

  @Test func aBrokenWrapHasNoBelt() throws {
    // Two cells of a 3-stitch wrap: blank cells, as leftovers of a cable are. The issue below says why.
    let w = Stitch.wrap(Wrap())
    #expect(try pixels([w, w], in: Self.light) == pixels([.knit, .knit], in: Self.light))
    #expect(try pixels([w, w, w], in: Self.light) != pixels([.knit, .knit, .knit], in: Self.light))
  }
}
