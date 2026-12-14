// Step R1's tests (M3): stitch shapes, the GPU record, the palette, and placing a Fabric.
// The worked examples are on the M3 page, R1.
#if M3_R1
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

    @Test func rawValuesAreTheShadersConstants() {
      // FabricShaders.metal: kKnit = 0, kPurl = 1, kEyelet = 2, kLeanRight = 3, kLeanLeft = 4.
      #expect(StitchShape.allCases.map(\.rawValue) == [0, 1, 2, 3, 4])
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
  }
#endif
