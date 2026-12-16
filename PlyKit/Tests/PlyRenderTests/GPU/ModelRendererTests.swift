// Step R1's tests (M6): the model's shaders compile from the terminal, the fabric's texture is the
// piece at 24 px per cm with its mipmaps, and a model frame rendered offscreen shows the piece.
// M3's RendererTests are unchanged: they check FabricRenderer's frames after its encode is split.
// Uses the Mac's own GPU.
import Metal
import PlyCore
import Testing

@testable import PlyRender

#if M6_R1

  @MainActor
  @Suite("Model renderer", .enabled(if: systemDevice() != nil, "needs a Metal device"))
  struct ModelRendererTests {
    private let device = systemDevice()!
    private let red = YarnColor(name: "Red", red: 1, green: 0, blue: 0)
    private let white = YarnColor(name: "White", red: 1, green: 1, blue: 1)

    // MARK: the shaders

    @Test func theModelShadersCompileFromSource() throws {
      let library = try ShaderLibrary.make(device: device, named: "ModelShaders")
      #expect(library.functionNames.contains("modelVertex"))
      #expect(library.functionNames.contains("modelFragment"))
    }

    @Test func aMissingShaderFileSaysSo() {
      #expect(throws: RenderError.noShaderSource) {
        try ShaderLibrary.make(device: device, named: "NoSuchShaders")
      }
    }

    @Test func aRendererBuildsAndItsDrawParamsMatchTheShader() throws {
      let r = try ModelRenderer(device: device, pixelFormat: .bgra8Unorm)
      #expect(r.followsFraming)
      // DrawParams in ModelShaders.metal: float4 tint, uint textured, uint pad[3].
      #expect(MemoryLayout<ModelRenderer.DrawParams>.stride == 32)
    }

    // MARK: the fabric's texture

    @Test func theTextureIsThePieceAt24PixelsACm() throws {
      // 3 × 2 one-cm cells: 72 × 48 px.
      let g = FabricGeometry(fabric: fabric([[.knit, .knit, .knit], [.knit, .knit, .knit]]))
      let s = FabricTexture.size(of: g)
      #expect(s.width == 72 && s.height == 48 && s.pixelsPerCm == 24)
    }

    @Test func aLongPieceIsScaledDownToTheLargestTexture() {
      // 400 rows of one 1 cm stitch: 400 cm at 24 px would be 9600, over the cap.
      let g = FabricGeometry(fabric: fabric(Array(repeating: [.knit], count: 400)))
      let s = FabricTexture.size(of: g)
      #expect(s.height == FabricTexture.largest)
      #expect(close(s.pixelsPerCm, Float(FabricTexture.largest) / 400))
      #expect(s.width >= 1 && s.width <= 21)
    }

    @Test func theTextureIsTheFabricWithItsMipmaps() throws {
      let fabricRenderer = try FabricRenderer(device: device, pixelFormat: .bgra8Unorm)
      let queue = try #require(device.makeCommandQueue())
      let g = FabricGeometry(fabric: fabric([[.knit, .knit], [.knit, .knit]]))  // 2 × 2 cm: 48 × 48
      let t = try FabricTexture.make(
        g,
        palette: Palette(colors: [red]),
        with: fabricRenderer,
        queue: queue,
      )
      #expect(t.width == 48 && t.height == 48)
      #expect(t.mipmapLevelCount == 6)  // 48, 24, 12, 6, 3, 1

      // A one-color red fabric is red, yarn or gap, in its middle and its corner: nothing else shows.
      var bytes = [UInt8](repeating: 0, count: 48 * 48 * 4)
      t.getBytes(&bytes, bytesPerRow: 48 * 4, from: MTLRegionMake2D(0, 0, 48, 48), mipmapLevel: 0)
      for (x, y) in [(24, 24), (12, 36), (0, 0)] {
        let i = (y * 48 + x) * 4  // BGRA
        let (r, g, b) = (Int(bytes[i + 2]), Int(bytes[i + 1]), Int(bytes[i]))
        #expect(r > 60 && g < 30 && b < 30, "(\(x), \(y)): \(r) \(g) \(b)")
      }
    }

    // MARK: an offscreen frame

    /// Renders one 96 × 96 frame with a depth buffer, cleared to blue, and returns its BGRA bytes.
    private func frame(_ r: ModelRenderer, size: Int = 96) throws -> [UInt8] {
      let color = MTLTextureDescriptor.texture2DDescriptor(
        pixelFormat: .bgra8Unorm,
        width: size,
        height: size,
        mipmapped: false,
      )
      color.usage = [.renderTarget]
      color.storageMode = .shared
      let target = try #require(device.makeTexture(descriptor: color))
      let depth = MTLTextureDescriptor.texture2DDescriptor(
        pixelFormat: .depth32Float,
        width: size,
        height: size,
        mipmapped: false,
      )
      depth.usage = [.renderTarget]
      depth.storageMode = .private  // only the GPU reads it
      let depthTarget = try #require(device.makeTexture(descriptor: depth))

      let pass = MTLRenderPassDescriptor()
      pass.colorAttachments[0].texture = target
      pass.colorAttachments[0].loadAction = .clear
      pass.colorAttachments[0].clearColor = MTLClearColor(red: 0, green: 0, blue: 1, alpha: 1)
      pass.colorAttachments[0].storeAction = .store
      pass.depthAttachment.texture = depthTarget
      pass.depthAttachment.loadAction = .clear
      pass.depthAttachment.clearDepth = 1
      pass.depthAttachment.storeAction = .dontCare

      let queue = try #require(device.makeCommandQueue())
      let commands = try #require(queue.makeCommandBuffer())
      r.encode(pass, viewSize: SIMD2(Float(size), Float(size)), into: commands)
      commands.commit()
      commands.waitUntilCompleted()

      var bytes = [UInt8](repeating: 0, count: size * size * 4)
      target.getBytes(
        &bytes,
        bytesPerRow: size * 4,
        from: MTLRegionMake2D(0, 0, size, size),
        mipmapLevel: 0,
      )
      return bytes
    }

    /// Every pixel's (r, g, b).
    private func pixels(_ bytes: [UInt8]) -> [(r: Int, g: Int, b: Int)] {
      stride(from: 0, to: bytes.count, by: 4).map {
        (Int(bytes[$0 + 2]), Int(bytes[$0 + 1]), Int(bytes[$0]))
      }
    }
    private func isRed(_ p: (r: Int, g: Int, b: Int)) -> Bool {
      p.r > 60 && p.r > p.g + 40 && p.r > p.b + 40
    }
    private func isClear(_ p: (r: Int, g: Int, b: Int)) -> Bool {
      p.b > 200 && p.r < 30 && p.g < 30
    }

    @Test func aRendererShownNothingDrawsOnlyTheClearColor() throws {
      let r = try ModelRenderer(device: device, pixelFormat: .bgra8Unorm)
      #expect(pixels(try frame(r)).allSatisfy(isClear))
    }

    @Test func aRedHatShowsRedOnTheFigure() throws {
      let (fabric, plan) = try piece(.standard(.hat))
      let r = try ModelRenderer(device: device, pixelFormat: .bgra8Unorm)
      try r.show(
        ModelScene(fabric: fabric, plan: plan, palette: Palette(colors: [red]), figure: .standard)
      )
      let px = pixels(try frame(r))
      // Framed on the hat: its middle is the hat, and a good part of the view is red.
      #expect(!isClear(px[48 * 96 + 48]))
      #expect(px.filter(isRed).count > 96 * 96 / 10, "\(px.filter(isRed).count) red pixels")

      // The same hat in white: no red anywhere, so the red came from the fabric.
      try r.show(
        ModelScene(
          fabric: fabric,
          plan: plan,
          palette: Palette(colors: [white]),
          figure: .standard,
        )
      )
      #expect(pixels(try frame(r)).filter(isRed).isEmpty)
    }

    // MARK: following the framing

    @Test func orbitingOrZoomingStopsTheFramingAndResetBringsItBack() throws {
      let (fabric, plan) = try piece(.standard(.cowl))
      let r = try ModelRenderer(device: device, pixelFormat: .bgra8Unorm)
      try r.show(
        ModelScene(fabric: fabric, plan: plan, palette: Palette(colors: [red]), figure: .standard)
      )
      _ = try frame(r)
      let framed = r.camera

      r.orbit(byPoints: SIMD2(50, 0))
      #expect(!r.followsFraming)
      _ = try frame(r)
      #expect(r.camera != framed)  // the frame kept the orbit

      r.reset()
      #expect(r.followsFraming)
      r.zoom(by: 2)
      #expect(!r.followsFraming)
      r.reset()
      _ = try frame(r)
      #expect(r.camera == framed)
    }
  }

#endif
