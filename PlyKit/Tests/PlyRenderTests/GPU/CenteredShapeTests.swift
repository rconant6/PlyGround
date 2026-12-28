#if M10_R1
// The shader's centered decrease, before any stitch uses it: the instance is made by hand from the raw value,
// through a pipeline of the test's own.
import Metal
import PlyCore
import Testing
import simd

@testable import PlyRender

@MainActor
@Suite("Centered shape", .enabled(if: systemDevice() != nil, "needs a Metal device"))
struct CenteredShapeTests {
  private let device = systemDevice()!
  private let size = 64

  /// One stitch of this shape in red yarn, filling a 64 × 64 frame. Returns the red byte at (u, v), v up.
  private func red(_ shape: StitchShape) throws -> (Float, Float) -> Int {
    let library = try FabricRenderer.makeLibrary(device: device)
    let pipeline = MTLRenderPipelineDescriptor()
    pipeline.vertexFunction = library.makeFunction(name: "stitchVertex")
    pipeline.fragmentFunction = library.makeFunction(name: "stitchFragment")
    pipeline.colorAttachments[0].pixelFormat = .bgra8Unorm
    let state = try device.makeRenderPipelineState(descriptor: pipeline)

    let desc = MTLTextureDescriptor.texture2DDescriptor(
      pixelFormat: .bgra8Unorm, width: size, height: size, mipmapped: false)
    desc.usage = [.renderTarget]
    desc.storageMode = .shared
    let texture = try #require(device.makeTexture(descriptor: desc))
    let pass = MTLRenderPassDescriptor()
    pass.colorAttachments[0].texture = texture
    pass.colorAttachments[0].loadAction = .clear
    pass.colorAttachments[0].storeAction = .store

    // A 2 × 2 cell at the origin covers clip space, −1...1, so no camera is needed.
    var stitch = StitchInstance(center: .zero, shape: shape.rawValue, color: 0)
    var uniforms = FabricUniforms(viewProjection: matrix_identity_float4x4, stitchSize: SIMD2(2, 2))
    let palette = Palette(yarn: SIMD4(1, 0, 0, 1)).padded

    let commands = try #require(device.makeCommandQueue()?.makeCommandBuffer())
    let enc = try #require(commands.makeRenderCommandEncoder(descriptor: pass))
    enc.setRenderPipelineState(state)
    enc.setVertexBytes(&stitch, length: MemoryLayout<StitchInstance>.stride, index: 0)
    enc.setVertexBytes(&uniforms, length: MemoryLayout<FabricUniforms>.stride, index: 1)
    enc.setFragmentBytes(palette, length: MemoryLayout<SIMD4<Float>>.stride * palette.count, index: 0)
    enc.drawPrimitives(type: .triangleStrip, vertexStart: 0, vertexCount: 4, instanceCount: 1)
    enc.endEncoding()
    commands.commit()
    commands.waitUntilCompleted()

    var bytes = [UInt8](repeating: 0, count: size * size * 4)
    texture.getBytes(
      &bytes, bytesPerRow: size * 4, from: MTLRegionMake2D(0, 0, size, size), mipmapLevel: 0)
    let side = size
    return { u, v in
      let x = Int(u * Float(side)), y = side - 1 - Int(v * Float(side))  // row 0 is the top
      return Int(bytes[(y * side + x) * 4 + 2])  // BGRA
    }
  }

  @Test func aStrandStandsInTheMiddle() throws {
    let centered = try red(.centered), knit = try red(.knit)
    // Between a plain V's legs near the top is the gap: yarn in shadow, 0.45 of its red.
    #expect(knit(0.5, 0.85) < 160)
    #expect(centered(0.5, 0.85) > 200)
  }

  @Test func theVIsStillBehindIt() throws {
    let centered = try red(.centered)
    // Three quarters of the way up each leg of V(): x = 0.50 ∓ 0.36 · 0.75, y = 0.10 + 0.82 · 0.75.
    #expect(centered(0.23, 0.715) > 200)
    #expect(centered(0.77, 0.715) > 200)
    // Below the legs, near the bottom corners, it's the gap.
    #expect(centered(0.05, 0.1) < 160)
  }
}
#endif
