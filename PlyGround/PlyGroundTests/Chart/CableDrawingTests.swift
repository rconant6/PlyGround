// A cable's marks from its numbers, and every stitch as the chart draws it.
import PlyCore
import SwiftUI
import Testing

@testable import PlyGround

@MainActor
@Suite("Cable drawing") struct CableDrawingTests {
  /// 10 points a cell, 20 high; y runs down, so the bottom edge is y = 20.
  private func shape(_ cable: Cable) -> CableShape {
    CableShape(cable: cable, rect: CGRect(x: 0, y: 0, width: 10 * CGFloat(cable.span), height: 20))
  }
  /// Whether a line passes within half a point of (x, y).
  private func passes(_ path: Path, _ x: CGFloat, _ y: CGFloat) -> Bool {
    path.strokedPath(StrokeStyle(lineWidth: 1)).contains(CGPoint(x: x, y: y))
  }

  // The top strand's area, and both strands' long edges.
  #if M10_5_A1
  private func over(_ s: CableShape) -> Path { s.bands.last!.area }
  private func overSides(_ s: CableShape) -> Path { s.bands.last!.sides }
  private func underSides(_ s: CableShape) -> Path { s.bands.first!.sides }
  private static let offered = StitchGroup.allCases.flatMap(\.stitches)
  #else
  private func over(_ s: CableShape) -> Path { s.overBand }
  private func overSides(_ s: CableShape) -> Path { s.overSides }
  private func underSides(_ s: CableShape) -> Path { s.underSides }
  // By name: what M10_5_S2 adds to the groups isn't drawn until A1.
  private static let offered: [Stitch] =
    Stitch.simple + [.c2f, .c2b, .c4f, .c4b] + [
      Cable(over: 3, under: 3, cross: .front), Cable(over: 3, under: 3, cross: .back),
      Cable(over: 2, under: 1, cross: .front, purled: true), Cable(over: 2, under: 1, cross: .back, purled: true),
      Cable(over: 2, under: 2, cross: .front, purled: true), Cable(over: 2, under: 2, cross: .back, purled: true),
    ].map(Stitch.cable)
  #endif

  @Test func aLeftCrossRisesToTheLeft() {
    // 2/1 left: the top pair goes from cells 1–2 at the bottom (x 10...30) to cells 0–1 at the top (0...20).
    let s = shape(Cable(over: 2, under: 1, cross: .front))
    #expect(over(s).contains(CGPoint(x: 2, y: 1)) && over(s).contains(CGPoint(x: 28, y: 19)))
    #expect(!over(s).contains(CGPoint(x: 28, y: 1)) && !over(s).contains(CGPoint(x: 2, y: 19)))
    // Its sides at half height: (10 + 0) / 2 and (30 + 20) / 2.
    #expect(passes(overSides(s), 5, 10) && passes(overSides(s), 25, 10))
    // The lower strand goes from cell 0 to cell 2: (0 + 20) / 2 and (10 + 30) / 2.
    #expect(passes(underSides(s), 10, 10) && passes(underSides(s), 20, 10))
    // A quarter of the way up they're still on their own side: 0 + 5 and 10 + 5. Half height can't tell which
    // way a strand runs.
    #expect(passes(underSides(s), 5, 15) && passes(underSides(s), 15, 15) && !passes(underSides(s), 25, 15))
  }

  @Test func aRightCrossIsTheMirror() {
    let s = shape(Cable(over: 2, under: 1, cross: .back))
    #expect(over(s).contains(CGPoint(x: 28, y: 1)) && over(s).contains(CGPoint(x: 2, y: 19)))
    #expect(!over(s).contains(CGPoint(x: 2, y: 1)) && !over(s).contains(CGPoint(x: 28, y: 19)))
    #expect(passes(overSides(s), 5, 10) && passes(overSides(s), 25, 10))
    #expect(passes(underSides(s), 10, 10) && passes(underSides(s), 20, 10))
    #expect(passes(underSides(s), 25, 15) && passes(underSides(s), 15, 15) && !passes(underSides(s), 5, 15))
  }

  @Test func theSidesHaveNoEnds() {
    // Stroking the ends would draw along the cells' edges, with spikes at the corners.
    let s = shape(Cable(over: 2, under: 2, cross: .front))
    #expect(!passes(overSides(s), 10, 0) && !passes(overSides(s), 30, 20))
    #expect(!passes(underSides(s), 30, 0) && !passes(underSides(s), 10, 20))
  }

  @Test func dotsMarkThePurledStitches() {
    // Where the lower stitches end up: the right of a left cross, the left of a right cross.
    let left = shape(Cable(over: 2, under: 1, cross: .front, purled: true))
    #expect(left.dots.map(\.x) == [25])
    let right = shape(Cable(over: 2, under: 2, cross: .back, purled: true))
    #expect(right.dots.map(\.x) == [5, 15])
    #expect(right.dots.allSatisfy { $0.y > 0 && $0.y < 10 })  // near the top, where they end
    #expect(shape(Cable(over: 2, under: 1, cross: .front)).dots.isEmpty)
  }

  @Test func theRectsOriginCounts() {
    let s = CableShape(
      cable: Cable(over: 1, under: 1, cross: .front, purled: true), rect: CGRect(x: 100, y: 50, width: 20, height: 20))
    #expect(over(s).boundingRect == CGRect(x: 100, y: 50, width: 20, height: 20))
    #expect(s.dots.allSatisfy { $0.x == 115 && $0.y > 50 && $0.y < 60 })
  }

  @Test func noTwoStitchesLookAlike() throws {
    // Every stitch the app offers, plus two built cables that differ only in their sides or their dots.
    let built: [Stitch] = [
      .cable(Cable(over: 3, under: 1, cross: .front)), .cable(Cable(over: 1, under: 3, cross: .front)),
      .cable(Cable(over: 3, under: 1, cross: .front, purled: true)),
    ]
    var seen: [Data: Stitch] = [:]
    for stitch in Self.offered + built {
      let image = try #require(ImageRenderer(content: StitchSample(stitch: stitch)).cgImage)
      #expect(image.width == 24 * stitch.span && image.height == 24, "\(stitch)")  // 24 points a cell
      let pixels = try #require(image.dataProvider?.data) as Data
      #expect(seen[pixels] == nil, "\(stitch) looks like \(seen[pixels].map { "\($0)" } ?? "")")
      seen[pixels] = stitch
    }
  }
}
