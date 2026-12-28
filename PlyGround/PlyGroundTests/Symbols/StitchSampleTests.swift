// The symbol key's samples: each stitch at its own width, and no two alike.
import PlyCore
import SwiftUI
import Testing

@testable import PlyGround

@MainActor
@Suite("Stitch samples") struct StitchSampleTests {
  /// M5's twelve, by name, so this compiles before and after Stitch loses allCases. M10's CableDrawingTests
  /// covers every stitch the app offers.
  nonisolated static let stitches: [Stitch] = [
    .knit, .purl, .yo, .k2tog, .ssk, .noStitch, .ktbl, .slip, .c2f, .c2b, .c4f, .c4b,
  ]

  @Test func theGridIsTheCellsAlone() throws {
    let chart = Chart<ColorStitch>(try Chart<Stitch>(rows: [[.knit, .purl, .knit], [.purl, .knit, .purl]]))
    let drawing = ChartDrawing(chart: chart, colors: [.natural], construction: .flat, cellSize: 10)
    #expect(drawing.gridSize == CGSize(width: 30, height: 20))
  }

  @Test(arguments: stitches)
  func aSampleIsAsWideAsItsStitch(_ stitch: Stitch) throws {
    // 24 points a cell; a cable covers 2 or 4.
    let image = try #require(ImageRenderer(content: StitchSample(stitch: stitch)).cgImage)
    #expect(image.width == 24 * stitch.span && image.height == 24)
  }

  @Test func noTwoStitchesLookAlike() throws {
    // Knit is a blank cell and no-stitch a grey one; a front cross is a back cross mirrored.
    var seen: [Data: Stitch] = [:]
    for stitch in Self.stitches {
      let image = try #require(ImageRenderer(content: StitchSample(stitch: stitch)).cgImage)
      let pixels = try #require(image.dataProvider?.data) as Data
      #expect(seen[pixels] == nil, "\(stitch) looks like \(seen[pixels].map { "\($0)" } ?? "")")
      seen[pixels] = stitch
    }
  }
}
