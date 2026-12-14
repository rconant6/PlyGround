// Step R3's tests (M3): the shaders compile from the terminal, and a frame rendered offscreen
// draws the yarn where the stitch is and the gap where it isn't. Uses the Mac's own GPU.
// M4 (R1): a two-color fabric draws each stitch in its own yarn.
import Metal
import PlyCore
import Testing

@testable import PlyRender

@MainActor
@Suite("Renderer", .enabled(if: systemDevice() != nil, "needs a Metal device"))
struct RendererTests {
  private let device = systemDevice()!
  private let red = SIMD4<Float>(1, 0, 0, 1)

  // MARK: the shaders

  @Test func theShadersCompileFromSource() throws {
    let library = try FabricRenderer.makeLibrary(device: device)
    #expect(library.functionNames.contains("stitchVertex"))
    #expect(library.functionNames.contains("stitchFragment"))
  }

  @Test func aRendererBuilds() throws {
    let r = try FabricRenderer(device: device, pixelFormat: .bgra8Unorm)
    #expect(r.followsFit)
    #expect(r.pieceSize == .zero)
  }

  // MARK: an offscreen frame

  /// Renders one frame into a size × size texture cleared to blue, and returns its BGRA bytes,
  /// top row first (a texture's row 0 is its top).
  private func frame(_ r: FabricRenderer, size: Int = 64) throws -> [UInt8] {
    let desc = MTLTextureDescriptor.texture2DDescriptor(
      pixelFormat: .bgra8Unorm,
      width: size,
      height: size,
      mipmapped: false,
    )
    desc.usage = [.renderTarget]
    desc.storageMode = .shared  // Apple silicon: the CPU can read it back directly
    let texture = try #require(device.makeTexture(descriptor: desc))

    let pass = MTLRenderPassDescriptor()
    pass.colorAttachments[0].texture = texture
    pass.colorAttachments[0].loadAction = .clear
    pass.colorAttachments[0].clearColor = MTLClearColor(red: 0, green: 0, blue: 1, alpha: 1)
    pass.colorAttachments[0].storeAction = .store

    let queue = try #require(device.makeCommandQueue())
    let commands = try #require(queue.makeCommandBuffer())
    r.encode(pass, viewSize: SIMD2(Float(size), Float(size)), into: commands)
    commands.commit()
    commands.waitUntilCompleted()

    var bytes = [UInt8](repeating: 0, count: size * size * 4)
    texture.getBytes(
      &bytes,
      bytesPerRow: size * 4,
      from: MTLRegionMake2D(0, 0, size, size),
      mipmapLevel: 0,
    )
    return bytes
  }

  /// (r, g, b) of the pixel at column x and row y, y counted from the top.
  private func rgb(_ bytes: [UInt8], x: Int, y: Int, size: Int = 64) -> (r: Int, g: Int, b: Int) {
    let i = (y * size + x) * 4  // BGRA
    return (Int(bytes[i + 2]), Int(bytes[i + 1]), Int(bytes[i]))
  }

  /// The pixel at a cell's (u, v), v up, for one 1 × 1 fabric fitted into 64 × 64.
  /// Fitting leaves 5% around the piece, so the cell spans 64 / 1.05 pixels, centred.
  private func pixel(u: Float, v: Float) -> (x: Int, y: Int) {
    let side: Float = 64 / FabricCamera.margin
    let start: Float = (64 - side) / 2
    return (Int(start + u * side), Int(64 - (start + v * side)))
  }

  @Test func aKnitStitchDrawsTheYarnOnItsLegs() throws {
    let r = try FabricRenderer(device: device, pixelFormat: .bgra8Unorm)
    r.palette = Palette(yarn: red)
    r.show(FabricGeometry(fabric: fabric([[.knit]])))
    let bytes = try frame(r)

    // Halfway up the left leg of the V: the yarn, lit along the leg's middle.
    let leg = pixel(u: 0.32, v: 0.51)
    let onLeg = rgb(bytes, x: leg.x, y: leg.y)
    #expect(onLeg.r > 200 && onLeg.g < 30 && onLeg.b < 30, "leg \(onLeg)")

    // Between the legs at the top: the gap, the same yarn in shadow.
    let gap = pixel(u: 0.5, v: 0.9)
    let inGap = rgb(bytes, x: gap.x, y: gap.y)
    #expect(inGap.r > 60 && inGap.r < 160 && inGap.b < 30, "gap \(inGap)")

    // The corner is outside the piece: the clear color.
    let corner = rgb(bytes, x: 0, y: 0)
    #expect(corner.b > 200 && corner.r < 30, "corner \(corner)")
  }

  @Test func anEmptyFabricDrawsOnlyTheClearColor() throws {
    let r = try FabricRenderer(device: device, pixelFormat: .bgra8Unorm)
    r.show(FabricGeometry(fabric: fabric([])))
    let bytes = try frame(r)
    let middle = rgb(bytes, x: 32, y: 32)
    #expect(middle.b > 200 && middle.r < 30 && middle.g < 30)
  }

  // MARK: following the fit

  @Test func panningStopsFollowingTheFit() throws {
    let r = try FabricRenderer(device: device, pixelFormat: .bgra8Unorm)
    r.show(FabricGeometry(fabric: fabric([[.knit, .knit]])))
    r.pan(byPoints: SIMD2(5, 0))
    #expect(!r.followsFit)

    // Painting a cell gives a new fabric of the same size: the camera stays put.
    r.show(FabricGeometry(fabric: fabric([[.purl, .knit]])))
    #expect(!r.followsFit)

    // A different size (a template switch, a resize) follows the fit again.
    r.show(FabricGeometry(fabric: fabric([[.knit, .knit, .knit]])))
    #expect(r.followsFit)
  }

  @Test func zoomingStopsFollowingAndFitResumes() throws {
    let r = try FabricRenderer(device: device, pixelFormat: .bgra8Unorm)
    r.show(FabricGeometry(fabric: fabric([[.knit]])))
    r.zoom(by: 2, around: SIMD2(32, 32), viewSize: SIMD2(64, 64))
    #expect(!r.followsFit)
    r.fit()
    #expect(r.followsFit)
  }

  #if M4_R1
    // MARK: two colors (M4, R1)

    @Test func eachStitchIsDrawnInItsOwnYarn() throws {
      // Two knits side by side, A green and B red: a 2 × 1 cm piece fitted into 64 × 64.
      let green = YarnColor(name: "Green", red: 0, green: 1, blue: 0)
      let red = YarnColor(name: "Red", red: 1, green: 0, blue: 0)
      let r = try FabricRenderer(device: device, pixelFormat: .bgra8Unorm)
      r.palette = Palette(colors: [green, red])
      r.show(
        FabricGeometry(
          fabric: fabric(colored: [[ColorStitch(.knit), ColorStitch(.knit, color: 1)]])
        )
      )
      let bytes = try frame(r)

      // cm → pixel: the piece's centre (1, 0.5) is the view's centre, at 2.1 cm per 64 points.
      let cmPerPoint: Float = 2 * FabricCamera.margin / 64
      func at(_ x: Float, _ y: Float) -> (r: Int, g: Int, b: Int) {
        let px = Int(32 + (x - 1) / cmPerPoint)
        let py = Int(32 + (y - 0.5) / cmPerPoint)  // up from the bottom
        return rgb(bytes, x: px, y: 64 - py)
      }

      // Halfway up each V's left leg, as in the one-color test.
      let a = at(0.32, 0.51)
      let b = at(1.32, 0.51)
      #expect(a.g > 200 && a.r < 30 && a.b < 30, "A's leg \(a)")
      #expect(b.r > 200 && b.g < 30 && b.b < 30, "B's leg \(b)")
    }
  #endif
}
