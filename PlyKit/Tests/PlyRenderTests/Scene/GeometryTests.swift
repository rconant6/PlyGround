// Step R1's tests (M3): stitch shapes, the GPU record, the palette, and placing a Fabric.
// The worked examples are on the M3 page, R1. M4 adds each stitch's color (C4) and the
// design's palette (R1).
import PlyCore
import Testing

@testable import PlyRender

@Suite("Geometry") struct GeometryTests {
  private let k = Stitch.knit

  // MARK: StitchShape

  @Test func shapesFollowTheStitch() {
    #expect(StitchShape(.knit) == .knit)
    #expect(StitchShape(.purl) == .purl)
    #expect(StitchShape(.yo) == .eyelet)
    #expect(StitchShape(.k2tog) == .leanRight)  // k2tog leans right
    #expect(StitchShape(.ssk) == .leanLeft)  // ssk leans left
    #expect(StitchShape(.noStitch) == nil)
  }

    // M5: the new stitches show as knit Vs until the crossings are drawn in Metal. Before S1 they fell
    // into the default and came out nil, which FabricGeometry force-unwraps: a crash on the first cable.
    @Test(arguments: [Stitch.ktbl, .slip, .c2f, .c2b, .c4f, .c4b])
    func newStitchesDrawAsKnit(_ s: Stitch) {
      #expect(StitchShape(s) == .knit)
    }

  @Test func rawValuesAreTheShadersConstants() {
    // FabricShaders.metal: kKnit = 0, kPurl = 1, kEyelet = 2, kLeanRight = 3, kLeanLeft = 4.
    #if M10_R1  // and kCentered = 5
      #expect(StitchShape.allCases.map(\.rawValue).sorted() == [0, 1, 2, 3, 4, 5])
      #expect(StitchShape.centered.rawValue == 5)
    #else
      #expect(StitchShape.allCases.map(\.rawValue) == [0, 1, 2, 3, 4])
    #endif
  }

  // MARK: StitchInstance

  @Test func anInstanceIs16Bytes() {
    // float2 + uint + uint in the shader, with no padding between.
    #expect(MemoryLayout<StitchInstance>.stride == 16)
    #expect(MemoryLayout<StitchInstance>.offset(of: \.shape) == 8)
    #expect(MemoryLayout<StitchInstance>.offset(of: \.color) == 12)
  }

  // MARK: Palette

  @Test func oneYarnPadsToTheShadersEight() {
    let cream = SIMD4<Float>(0.92, 0.88, 0.80, 1)
    let palette = Palette(yarn: cream)
    #expect(palette.colors == [cream])
    #expect(palette.padded.count == Palette.capacity)
    #expect(palette.padded.allSatisfy { $0 == cream })
  }

  // MARK: FabricGeometry

  @Test func rowsAreCentredOnTheMidline() {
    // A row of 3 and a row of 1, in 1 cm cells: the short row sits over the middle stitch.
    let g = FabricGeometry(fabric: fabric([[k, k, k], [k]]))
    #expect(g.size == SIMD2(3, 2))
    #expect(g.stitchSize == SIMD2(1, 1))
    #expect(
      g.instances.map(\.center) == [
        SIMD2(0.5, 0.5), SIMD2(1.5, 0.5), SIMD2(2.5, 0.5), SIMD2(1.5, 1.5),
      ]
    )
  }

  @Test func anEvenRowCentresBetweenStitches() {
    // 4 then 2: the 2 sit over the middle two.
    let g = FabricGeometry(fabric: fabric([[k, k, k, k], [k, k]]))
    #expect(g.instances.suffix(2).map(\.center) == [SIMD2(1.5, 1.5), SIMD2(2.5, 1.5)])
  }

  @Test func instancesCarryShapeAndTheFirstColor() {
    let g = FabricGeometry(fabric: fabric([[.purl, .yo, .k2tog, .ssk]]))
    #expect(g.instances.map(\.shape) == [1, 2, 3, 4])
    #expect(g.instances.allSatisfy { $0.color == 0 })  // M3 has one yarn
  }

  @Test func cellsTakeTheGaugesSize() {
    // 20 sts and 25 rows per 10 cm: 0.5 × 0.4 cm cells.
    let g = FabricGeometry(
      fabric: fabric(
        [[k, k], [k, k], [k, k]],
        gauge: Gauge(stitchesPer10cm: 20, rowsPer10cm: 25),
      )
    )
    #expect(close(g.stitchSize, SIMD2(0.5, 0.4)))
    #expect(close(g.size, SIMD2(1.0, 1.2)))
    #expect(close(g.instances[0].center, SIMD2(0.25, 0.2)))
    // the next row up is one row's height higher, not 1 cm: rows stack at the gauge's pitch
    #expect(close(g.instances[2].center, SIMD2(0.25, 0.6)))
  }

  @Test func oneInstancePerStitch() {
    let f = fabric([[k, k, k], [k, k], [k]])
    #expect(FabricGeometry(fabric: f).instances.count == f.stitchCount)
  }

  @Test func anEmptyFabricHasNothingToDraw() {
    let g = FabricGeometry(fabric: fabric([]))
    #expect(g.instances.isEmpty)
    #expect(g.size == .zero)
  }

  // MARK: colors (M4, C4)

  @Test func instancesCarryTheirStitchesColor() {
    let g = FabricGeometry(
      fabric: fabric(colored: [
        [ColorStitch(.knit), ColorStitch(.purl, color: 1), ColorStitch(.yo, color: 0)]
      ])
    )
    #expect(g.instances.map(\.color) == [0, 1, 0])
    #expect(g.instances.map(\.shape) == [0, 1, 2])  // the shape still comes from the stitch
  }

  @Test func aColorPastThePaletteIsDrawnAsTheLast() {
    // A valid design never has one; the clamp keeps the shader inside its 8 colors.
    let g = FabricGeometry(fabric: fabric(colored: [[ColorStitch(.knit, color: 12)]]))
    #expect(g.instances[0].color == UInt32(Palette.capacity - 1))
  }

  // MARK: the design's palette (M4, R1)

  @Test func capacityIsPlyCoresLimit() {
    #expect(Palette.capacity == Materials.okColors.upperBound)
    #expect(Palette.capacity == 8)
  }

  @Test func aPaletteFromTheDesignsColors() {
    let navy = YarnColor(name: "Navy", red: 0.15, green: 0.20, blue: 0.38)
    let n = SIMD4<Float>(0.92, 0.88, 0.80, 1)
    let v = SIMD4<Float>(0.15, 0.20, 0.38, 1)
    let p = Palette(colors: [.natural, navy])
    #expect(p.colors == [n, v])
    #expect(p.padded == [n, v, v, v, v, v, v, v])
  }

  @Test func noColorsIsNatural() {
    #expect(Palette(colors: []) == Palette(colors: [.natural]))
  }

  @Test func colorsPastCapacityAreCutOff() {
    let p = Palette(colors: YarnColor.suggested + YarnColor.suggested)
    #expect(p.colors.count == Palette.capacity)
    #expect(p.padded.count == Palette.capacity)
  }
}
