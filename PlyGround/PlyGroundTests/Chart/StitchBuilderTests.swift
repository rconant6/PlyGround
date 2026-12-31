// The builders' shared result, and painting what they make. Turning the steppers is checked by hand.
import PlyCore
import SwiftUI
import Testing

@testable import PlyGround

@MainActor
@Suite("Stitch builders") struct StitchBuilderTests {
  /// The picker is 420 points wide, less its padding of 16 on each side.
  private let inside: CGFloat = 388

  private func size(_ view: some View, width: CGFloat? = nil) throws -> CGSize {
    let renderer = ImageRenderer(content: view)
    renderer.proposedSize = ProposedViewSize(width: width ?? inside, height: nil)
    let image = try #require(renderer.cgImage)
    return CGSize(width: image.width, height: image.height)
  }
  private func built(_ s: Stitch) -> some View {
    VStack(alignment: .leading, spacing: 8) { BuiltStitch(stitch: s, brush: .constant(.color(0))) }
  }

  @Test func theWidestCableLeavesRoomForItsName() throws {
    // 6/3/6 is 15 cells: 360 points at the chart's size, which would squeeze its name onto several lines.
    let widest = Stitch.cable(Cable(over: 6, middle: 3, under: 6, cross: .front, purled: true, twisted: true))
    #expect(widest.span == 15)
    // Offered 1 point, the view takes the least it can: the sample, Use, and a sliver of the name.
    // "6/3/6 LPT" is 9 monospaced characters, under 100 points.
    #expect(try size(built(widest), width: 1).width <= inside - 100)
  }

  @Test func theHowToIsUnderIt() throws {
    // A knit has none; the rest of the view is the same.
    let plain = try size(built(.knit)).height
    #expect(try size(built(.bobble(Bobble()))).height > plain)
    #expect(try size(built(.wrap(Wrap()))).height > plain)
    #expect(try size(built(.c4f)).height > plain)
  }

  @Test func theBuildersFitThePicker() throws {
    let brush = Binding<ChartBrush>.constant(.stitch(.knit))
    #expect(try size(CableBuilder(brush: brush)).width <= inside)
    #expect(try size(BobbleBuilder(brush: brush)).width <= inside)
    #expect(try size(WrapBuilder(brush: brush)).width <= inside)
  }

  @Test(arguments: [
    Stitch.bobble(Bobble(stitches: 5, rows: 4)), .wrap(Wrap(stitches: 4, turns: 2)),
    .cable(Cable(over: 2, middle: 1, under: 2, cross: .front, purled: true)),
  ])
  func aBuiltStitchPaintsWholeAndUndoesInOneStep(_ s: Stitch) throws {
    // What the chart editor does with a stroke: place on a copy, then one edit.
    let doc = KnitDocument(design: Design(chart: try Chart(width: 6, height: 2)))
    let before = doc.design
    var painted = doc.design.chart
    try painted.place(s, col: 1, row: 0)
    let undo = TestUndo()
    undo.action { try? doc.edit("Paint", undo: undo.manager) { $0.chart = painted } }
    #expect(doc.design.chart.units(inRow: 0).filter { $0.stitch == s }.map(\.cols) == [1..<(1 + s.span)])
    #expect(doc.derived == doc.design.derive())
    undo.manager.undo()
    #expect(doc.design == before)
  }
}
