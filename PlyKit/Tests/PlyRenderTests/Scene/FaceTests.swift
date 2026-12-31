// The plain stitches a cable, a bobble or a wrap is drawn on: one instance per place, each with its own face.
#if M10_5_S3
import PlyCore
import Testing

@testable import PlyRender

@Suite("Faces") struct FaceTests {
  private let k = Stitch.knit

  private func shapes(_ row: [Stitch]) -> [StitchShape?] {
    FabricGeometry(fabric: fabric([row])).instances.map { StitchShape(rawValue: $0.shape) }
  }

  @Test func aPurledCableShowsItsPurls() {
    let lpc = Stitch.cable(Cable(over: 2, under: 1, cross: .front, purled: true))
    let held = Stitch.cable(Cable(over: 2, middle: 1, under: 2, cross: .back, purled: true))
    #expect(shapes([lpc, lpc, lpc]) == [.knit, .knit, .purl])
    #expect(shapes(Array(repeating: held, count: 5)) == [.knit, .knit, .purl, .knit, .knit])
  }

  @Test func aStitchReadBackIsPlacedOnce() {
    // A raw kfb is one place in a row, whatever it makes from a chart.
    #expect(shapes([.kfb, .yo, .purl]).count == 3)
    #expect(shapes([.bobble(Bobble()), .wrap(Wrap()), k]) == [.knit, .knit, .knit])
  }

  @Test func theirPlacesAreTheRows() {
    // A 1-stitch row over 5, in 1 cm cells: cables don't move anything off its place.
    let c = Stitch.c4f
    let g = FabricGeometry(fabric: fabric([[k, c, c, c, c], [k]]))
    #expect(g.instances.map(\.center.x) == [0.5, 1.5, 2.5, 3.5, 4.5, 2.5])
    #expect(g.instances.map(\.center.y) == [0.5, 0.5, 0.5, 0.5, 0.5, 1.5])
  }

  @Test func aCableIsDrawnInItsFirstCellsColor() {
    let row = [ColorStitch(.c2f, color: 1), ColorStitch(.c2f, color: 2), ColorStitch(.c2f, color: 12), ColorStitch(.c2f)]
    let g = FabricGeometry(fabric: fabric(colored: [row]))
    // 12 is past the palette, so it's drawn as the last of the 8.
    #expect(g.instances.map(\.color) == [1, 1, 7, 7])
  }
}
#endif
