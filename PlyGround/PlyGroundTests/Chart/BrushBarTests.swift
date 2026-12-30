// What the brush bar holds, and that a long cable can't stretch it.
import PlyCore
import SwiftUI
import Testing

@testable import PlyGround

@MainActor
@Suite("Brush bar") struct BrushBarTests {
  private let longest = Stitch.cable(Cable(over: 6, under: 6, cross: .front))  // 12 cells

  private func width(_ view: some View) throws -> Int {
    try #require(ImageRenderer(content: view).cgImage).width
  }

  @Test func theEverydaySix() {
    #expect(BrushBar.everyday == [.knit, .purl, .yo, .k2tog, .ssk, .noStitch])
    #expect(BrushBar.tiles(brush: .stitch(.knit), recent: nil) == BrushBar.everyday)
    #expect(BrushBar.tiles(brush: .color(1), recent: nil) == BrushBar.everyday)
  }

  @Test func thePickedStitchJoinsThem() {
    // Before `recent` has caught up, and in place of the last one.
    #expect(BrushBar.tiles(brush: .stitch(.cdd), recent: nil) == BrushBar.everyday + [.cdd])
    #expect(BrushBar.tiles(brush: .stitch(.cdd), recent: .c4f) == BrushBar.everyday + [.cdd])
  }

  @Test func itStaysWhilePaintingKnitsAndColors() {
    #expect(BrushBar.tiles(brush: .stitch(.knit), recent: .cdd) == BrushBar.everyday + [.cdd])
    #expect(BrushBar.tiles(brush: .color(0), recent: .cdd) == BrushBar.everyday + [.cdd])
  }

  @Test func aSampleTakesACellSize() throws {
    #expect(try width(StitchSample(stitch: .c4f, cellSize: 12)) == 48)  // 4 cells
    #expect(try width(StitchSample(stitch: .c4f)) == 96)  // 24 points a cell, as in the chart
  }

  @Test func aLongCableTakesNoMoreRoomThanC4F() throws {
    func bar(_ s: Stitch) -> BrushBar { BrushBar(brush: .constant(.stitch(s)), colors: [.natural]) }
    #expect(try width(bar(longest)) == width(bar(.c4f)))
  }

  @Test func thePickerShowsItFullSize() throws {
    // No limit given: 12 cells of 24 points, and at most the tile's padding around them.
    let tile = try width(StitchTile(stitch: longest, brush: .constant(.color(0))))
    #expect(tile >= 288 && tile <= 304)
  }
}
