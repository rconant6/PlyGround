// Step R2's tests (M3): the camera's fit, pan, zoom and projection, and the uniforms' layout.
// The worked examples are on the M3 page, R2. View points are y up, origin bottom-left.
#if M3_R2
  import Testing
  import simd
  @testable import PlyRender

  @Suite("Camera") struct CameraTests {
    private let view = SIMD2<Float>(400, 600)

    // MARK: fit

    @Test func aScarfFitsByItsLength() {
      // 20 × 150 cm in 400 × 600 pt: the length decides, 150 / 600 · 1.05 = 0.2625 cm/pt.
      let c = FabricCamera.fit(SIMD2(20, 150), in: view)
      #expect(close(c.center, SIMD2(10, 75)))
      #expect(close(c.cmPerPoint, 0.2625))
    }

    @Test func aWidePieceFitsByItsWidth() {
      // 100 × 10 cm in 400 × 600 pt: 100 / 400 · 1.05.
      let c = FabricCamera.fit(SIMD2(100, 10), in: view)
      #expect(close(c.cmPerPoint, 0.2625))
    }

    @Test func aZeroViewFitsToOneCmPerPoint() {
      let c = FabricCamera.fit(SIMD2(20, 150), in: .zero)
      #expect(c.cmPerPoint == 1)
      #expect(close(c.center, SIMD2(10, 75)))
    }

    // MARK: pan

    @Test func thePieceFollowsThePointer() {
      // Dragging right moves the piece right, so the view's centre moves left on the piece.
      var c = FabricCamera(center: SIMD2(10, 10), cmPerPoint: 0.5)
      c.pan(byPoints: SIMD2(10, 0))
      #expect(close(c.center, SIMD2(5, 10)))
      c.pan(byPoints: SIMD2(0, -4))
      #expect(close(c.center, SIMD2(5, 12)))
    }

    // MARK: zoom

    @Test(arguments: [SIMD2<Float>(200, 300), SIMD2(0, 0), SIMD2(380, 50)])
    func zoomKeepsThePointUnderThePointer(point: SIMD2<Float>) {
      var c = FabricCamera(center: SIMD2(10, 75), cmPerPoint: 0.25)
      let before = c.world(atPoint: point, viewSize: view)
      c.zoom(by: 2, around: point, viewSize: view, farthest: 1)
      #expect(close(c.cmPerPoint, 0.125))
      #expect(close(c.world(atPoint: point, viewSize: view), before))
    }

    @Test func zoomStopsAtTheClosest() {
      var c = FabricCamera(center: .zero, cmPerPoint: 0.01)
      c.zoom(by: 1000, around: view / 2, viewSize: view, farthest: 1)
      #expect(c.cmPerPoint == FabricCamera.closest)
    }

    @Test func zoomStopsAtTheFarthest() {
      var c = FabricCamera(center: .zero, cmPerPoint: 0.25)
      c.zoom(by: 0.001, around: view / 2, viewSize: view, farthest: 0.5)
      #expect(c.cmPerPoint == 0.5)
    }

    @Test func worldAtTheViewsCentreIsTheCentre() {
      let c = FabricCamera(center: SIMD2(3, 4), cmPerPoint: 0.1)
      #expect(close(c.world(atPoint: view / 2, viewSize: view), SIMD2(3, 4)))
      #expect(close(c.world(atPoint: .zero, viewSize: view), SIMD2(3 - 20, 4 - 30)))
    }

    // MARK: viewProjection

    @Test func theCentreIsTheMiddleOfClipSpace() {
      let c = FabricCamera(center: SIMD2(10, 75), cmPerPoint: 0.25)
      let m = c.viewProjection(viewSize: view)
      let clip = m * SIMD4<Float>(10, 75, 0, 1)
      #expect(close(SIMD2(clip.x, clip.y), .zero))
      #expect(clip.w == 1)
    }

    @Test func theViewsEdgesAreClipsEdges() {
      // Half the view is 200 pt across and 300 pt up: at 0.25 cm/pt, 50 cm and 75 cm.
      let c = FabricCamera(center: SIMD2(10, 75), cmPerPoint: 0.25)
      let m = c.viewProjection(viewSize: view)
      let right = m * SIMD4<Float>(10 + 50, 75, 0, 1)
      let top = m * SIMD4<Float>(10, 75 + 75, 0, 1)
      #expect(close(SIMD2(right.x, right.y), SIMD2(1, 0)))
      #expect(close(SIMD2(top.x, top.y), SIMD2(0, 1)))
    }

    // MARK: FabricUniforms

    @Test func uniformsAre80Bytes() {
      // float4x4 + float2 + float2 in the shader.
      #expect(MemoryLayout<FabricUniforms>.stride == 80)
      #expect(MemoryLayout<FabricUniforms>.offset(of: \.stitchSize) == 64)
    }
  }
#endif
