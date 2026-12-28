//
//  FabricTexture.swift
//  PlyKit
//
//  Created by Randy Conant on 12/16/26.
//

import Metal

/// The fabric drawn by FabricRenderer into a texture the size of the piece, for wrapping on the model.
enum FabricTexture {
  // a 0.5 cm stitch is 12 px: crisp at a normal distance (look)
  static let pixelsPerCm: Float = 24

  // px: every Apple-silicon Mac takes 16384; half leaves room
  static let largest = 8192

  /// The texture's size in pixels, and the scale that fits it under `largest`.
  static func size(of geometry: FabricGeometry) -> (
    width: Int, height: Int,
    pixelsPerCm: Float,
  ) {
    let ppcm = min(pixelsPerCm, Float(largest) / max(geometry.size.x, geometry.size.y, 1))
    return (
      max(1, Int((geometry.size.x * ppcm).rounded(.up))),
      max(1, Int((geometry.size.y * ppcm).rounded(.up))),
      ppcm,
    )
  }

  /// Draws the piece into a new mipmapped texture, and waits for the GPU to finish. Changes what `renderer`
  /// shows, so it must be one kept for this.
  @MainActor static func make(
    _ geometry: FabricGeometry,
    palette: Palette,
    with renderer: FabricRenderer,
    queue: MTLCommandQueue,
  ) throws(RenderError) -> MTLTexture {
    let (w, h, ppcm) = size(of: geometry)
    renderer.show(geometry)
    renderer.palette = palette
    let desc: MTLTextureDescriptor = .texture2DDescriptor(
      pixelFormat: .bgra8Unorm,
      width: w,
      height: h,
      mipmapped: true,
    )
    desc.usage = [.renderTarget, .shaderRead]
    desc.storageMode = .shared  // Apple silicon: the tests can read it back

    guard let texture = renderer.device.makeTexture(descriptor: desc) else { throw .noTexture }

    // Cleared to the gap color, the main yarn darkened, so the mipmaps don't fringe the piece's edge.
    let gap = palette.colors[0] * 0.45
    let pass = MTLRenderPassDescriptor()
    pass.colorAttachments[0].texture = texture
    pass.colorAttachments[0].loadAction = .clear
    pass.colorAttachments[0].clearColor = MTLClearColor(
      red: Double(gap.x),
      green: Double(gap.y),
      blue: Double(gap.z),
      alpha: 1,
    )
    pass.colorAttachments[0].storeAction = .store

    // One pixel per point: the piece fills the texture exactly.
    let camera = FabricCamera(center: geometry.size / 2, cmPerPoint: 1 / ppcm)
    guard let commands = queue.makeCommandBuffer() else { throw .noQueue }
    renderer.encode(pass, camera: camera, viewSize: [Float(w), Float(h)], into: commands)

    // Each smaller level averages the one above, so the fabric stays smooth seen from far away.
    guard let blit = commands.makeBlitCommandEncoder() else { throw .noTexture }
    blit.generateMipmaps(for: texture)
    blit.endEncoding()

    // Once per design change, not per frame: waiting here costs milliseconds.
    commands.commit()
    commands.waitUntilCompleted()

    return texture
  }
}
