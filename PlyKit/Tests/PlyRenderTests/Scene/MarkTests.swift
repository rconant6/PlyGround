// Marks: the crossings, bobbles and wraps drawn over the stitches, and where each one goes. No GPU here.
// The sizes are looks tuned by eye (to confirm); the expected numbers are worked by hand from them.
#if M10_5_R1
import PlyCore
import Testing

@testable import PlyRender

@Suite("Marks") struct MarkTests {
  private let k = Stitch.knit
  private let p = Stitch.purl

  /// 1 cm cells in a piece 10 rows high.
  private let layout = MarkLayout(stitchSize: SIMD2(1, 1), pieceHeight: 10)

  private func looks(_ marks: [MarkInstance]) -> [MarkLook?] { marks.map { MarkLook(rawValue: $0.look) } }

  // MARK: the GPU's record

  @Test func aMarkIs32Bytes() {
    // Two float2s, a float and three uints in the shader, with no padding between.
    #expect(MemoryLayout<MarkInstance>.stride == 32 && MemoryLayout<MarkInstance>.size == 32)
    #expect(MemoryLayout<MarkInstance>.offset(of: \.bottom) == 0)
    #expect(MemoryLayout<MarkInstance>.offset(of: \.top) == 8)
    #expect(MemoryLayout<MarkInstance>.offset(of: \.width) == 16)
    #expect(MemoryLayout<MarkInstance>.offset(of: \.look) == 20)
    #expect(MemoryLayout<MarkInstance>.offset(of: \.color) == 24)
    #expect(MemoryLayout<MarkInstance>.offset(of: \.count) == 28)
  }

  @Test func looksAreTheShadersConstants() {
    // FabricShaders.metal: kKnitBed = 0, kPurlBed = 1, kStrand = 2, kBobble = 3, kWrap = 4.
    #expect(MarkLook.allCases == [.knitBed, .purlBed, .strand, .bobble, .wrap])
    #expect(MarkLook.allCases.map(\.rawValue) == [0, 1, 2, 3, 4])
  }

  // MARK: a crossing

  @Test func aC4FIsABedAndTwoStrands() {
    // Its left edge at 1 cm, in row 4: the middle is 4.5. It spreads over 4 · 0.7 = 2.8 rows: 3.1 to 5.9.
    let marks = layout.crossing(Cable(over: 2, under: 2, cross: .front), left: 1, row: 4, color: 3)
    #expect(looks(marks) == [.knitBed, .strand, .strand])
    #expect(marks.map(\.count) == [4, 2, 2] && marks.map(\.width) == [4, 2, 2])
    #expect(marks.allSatisfy { $0.color == 3 })
    #expect(marks.allSatisfy { close($0.bottom.y, 3.1) && close($0.top.y, 5.9) })
    // The bed stands still over all 4. The lower pair goes from the left to the right, and the top pair,
    // last so that it covers it, from the right to the left. A pair's middle is 1 or 3 from the left edge.
    #expect(marks.map(\.bottom.x) == [3, 2, 4])
    #expect(marks.map(\.top.x) == [3, 4, 2])
  }

  @Test func aRightCrossLeansTheOtherWay() {
    let marks = layout.crossing(Cable(over: 2, under: 1, cross: .back), left: 0, row: 4, color: 0)
    // The lower 1 goes from cell 2 to cell 0, the top 2 from cells 0–1 to cells 1–2.
    #expect(marks.map(\.bottom.x) == [1.5, 2.5, 1])
    #expect(marks.map(\.top.x) == [1.5, 0.5, 2])
  }

  @Test func purledStitchesAreTheBed() {
    // The purls don't get a strand: the bed shows them.
    let lpc = layout.crossing(Cable(over: 2, under: 1, cross: .front, purled: true), left: 0, row: 4, color: 0)
    #expect(looks(lpc) == [.purlBed, .strand])
    #expect(lpc[1].count == 2)
    // With a middle, only that is purled: both pairs are strands.
    let held = layout.crossing(
      Cable(over: 2, middle: 1, under: 2, cross: .front, purled: true), left: 0, row: 4, color: 0)
    #expect(looks(held) == [.purlBed, .strand, .strand])
    #expect(held.map(\.bottom.x) == [2.5, 1, 4] && held.map(\.top.x) == [2.5, 4, 1])
  }

  @Test func aKnitMiddleIsAStrandToo() {
    let held = layout.crossing(Cable(over: 2, middle: 1, under: 2, cross: .front), left: 0, row: 4, color: 0)
    #expect(looks(held) == [.knitBed, .strand, .strand, .strand])
    #expect(held[2].count == 1 && held[2].bottom.x == 2.5 && held[2].top.x == 2.5)  // it stays where it is
  }

  @Test(arguments: [
    (1, 1, Float(2)),  // 2 · 0.7 = 1.4, held to at least 2
    (2, 1, 2.1), (3, 2, 3.5),  // 3 · 0.7, 5 · 0.7
    (3, 3, 4), (6, 6, 4),  // 4.2 and 8.4, held to at most 4
  ])
  func aWiderCableIsTaller(_ over: Int, _ under: Int, _ rows: Float) {
    let marks = layout.crossing(Cable(over: over, under: under, cross: .front), left: 0, row: 4, color: 0)
    #expect(marks.allSatisfy { close($0.top.y - $0.bottom.y, rows) && close(($0.top.y + $0.bottom.y) / 2, 4.5) })
  }

  @Test func aCrossingStaysInsideThePiece() {
    let c4f = Cable(over: 2, under: 2, cross: .front)
    let first = layout.crossing(c4f, left: 0, row: 0, color: 0)  // 0.5 ± 1.4
    #expect(first.allSatisfy { $0.bottom.y == 0 && close($0.top.y, 1.9) })
    let last = layout.crossing(c4f, left: 0, row: 9, color: 0)  // 9.5 ± 1.4
    #expect(last.allSatisfy { close($0.bottom.y, 8.1) && $0.top.y == 10 })
  }

  @Test func marksTakeTheGaugesSize() {
    // Cells 0.5 cm wide and 0.4 high: a C4F in row 5 is 2 cm wide, 2.8 · 0.4 high, around 5.5 · 0.4.
    let small = MarkLayout(stitchSize: SIMD2(0.5, 0.4), pieceHeight: 4)
    let bed = small.crossing(Cable(over: 2, under: 2, cross: .front), left: 1, row: 5, color: 0)[0]
    #expect(close(bed.width, 2) && close(bed.bottom, SIMD2(2, 1.64)) && close(bed.top, SIMD2(2, 2.76)))
    let ball = small.bobble(Bobble(), left: 1, row: 5, color: 0)
    #expect(close(ball.width, 0.875) && close(ball.top.y - ball.bottom.y, 0.875))  // round, whatever the cell
    let belt = small.wrap(Wrap(), left: 1, row: 5, color: 0)
    #expect(close(belt.width, 1.5) && close(belt.top.y - belt.bottom.y, 0.24))  // 2 · 0.3 · 0.4
  }

  // MARK: a bobble and a wrap

  @Test func aBobbleSitsOnItsStitch() {
    // 0.8 + 0.15 · 5 + 0.1 · 2 = 1.75 stitches across, in the middle of cell 2, row 4.
    let m = layout.bobble(Bobble(), left: 2, row: 4, color: 1)
    #expect(MarkLook(rawValue: m.look) == .bobble && m.color == 1 && m.count == 1)
    #expect(close(m.width, 1.75))
    #expect(close(m.bottom, SIMD2(2.5, 3.625)) && close(m.top, SIMD2(2.5, 5.375)))
  }

  @Test func moreStitchesOrRowsMakeABiggerBobble() {
    func width(_ s: Int, _ r: Int) -> Float {
      layout.bobble(Bobble(stitches: s, rows: r), left: 0, row: 4, color: 0).width
    }
    #expect(width(3, 2) < width(5, 2) && width(5, 2) < width(7, 2) && width(5, 2) < width(5, 4))
  }

  @Test func aWrapGoesAroundItsStitches() {
    // 3 stitches from 2 to 5, two turns of 0.3 of a row each, around the middle of row 4.
    let m = layout.wrap(Wrap(), left: 2, row: 4, color: 1)
    #expect(MarkLook(rawValue: m.look) == .wrap && m.color == 1)
    #expect(m.count == 2)  // its turns, not its stitches
    #expect(close(m.width, 3) && close(m.bottom, SIMD2(3.5, 4.2)) && close(m.top, SIMD2(3.5, 4.8)))
  }

  // MARK: a fabric's marks

  @Test func plainStitchesHaveNone() {
    #expect(FabricGeometry(fabric: fabric([[k, p, .yo, .cdd, .kfb]])).marks.isEmpty)
    #expect(FabricGeometry(fabric: fabric([])).marks.isEmpty)
  }

  @Test func crossingsComeFirst() {
    // They reach into the rows above, so a bobble there has to be drawn after them, whatever row it's in.
    let c = Stitch.c2f
    let rows: [[Stitch]] = [
      [.bobble(Bobble()), k, k, k], [c, c, k, k], [k, .wrap(Wrap()), .wrap(Wrap()), .wrap(Wrap())], [k, k, c, c],
    ]
    let g = FabricGeometry(fabric: fabric(rows))
    #expect(
      looks(g.marks) == [.knitBed, .strand, .strand, .knitBed, .strand, .strand, .bobble, .wrap])
    #expect(g.instances.count == 16)  // the stitches under them are still there
  }

  @Test func marksFollowTheirRow() {
    // Rows of 6 and 4: the short one starts 1 cm in, so its C2F, from its cell 2, starts at 3.
    let c = Stitch.c2f
    let g = FabricGeometry(fabric: fabric([Array(repeating: k, count: 6), [k, k, c, c], Array(repeating: k, count: 6)]))
    #expect(g.marks.count == 3)
    #expect(g.marks[0].bottom.x == 4 && g.marks[0].width == 2)
    // Row 1's middle is 1.5, and 2 rows fit around it: 0.5 to 2.5.
    #expect(close(g.marks[0].bottom.y, 0.5) && close(g.marks[0].top.y, 2.5))
  }

  @Test func eachCableInARunHasItsOwn() {
    let g = FabricGeometry(fabric: fabric([Array(repeating: .c2b, count: 6)]))
    #expect(g.marks.filter { $0.look == MarkLook.knitBed.rawValue }.map(\.bottom.x) == [1, 3, 5])
  }

  @Test func theyTakeTheirStitchesColor() {
    let row = [ColorStitch(k), ColorStitch(.bobble(Bobble()), color: 2), ColorStitch(.bobble(Bobble()), color: 12)]
    // 12 is past the palette, so it's drawn as the last of the 8.
    #expect(FabricGeometry(fabric: fabric(colored: [row])).marks.map(\.color) == [2, 7])
  }

  @Test func aDesignsCablesReachTheScreen() throws {
    // The whole way: a chart of one C4F row, a scarf, its fabric, its marks. 3 marks a cable.
    let chart = try Chart<Stitch>(rows: [Array(repeating: .c4f, count: 4), Array(repeating: p, count: 4)])
    let derived = Design(template: .standard(.scarf), chart: Chart(chart)).derive()
    let fabric = try #require(derived.fabric)
    let cables = (0..<fabric.rows.count).flatMap { fabric.units(inRow: $0) }.filter { $0.stitch == .c4f }
    #expect(cables.count > 10 && cables.allSatisfy { !$0.broken })
    #expect(FabricGeometry(fabric: fabric).marks.count == 3 * cables.count)
  }
}
#endif
