//
//  GPUParams.swift
//  PlyKit
//
//  Created by Randy Conant on 12/18/26.
//

/// One pass's uniforms. The field order is the layout, matched by YarnTracer.metal's Params: the 16-byte
/// float3s first, then Lobes and the 4-byte scalars, then the 8-byte seed. 240 bytes.
struct GPUParams {
  // the camera, SwatchCamera's four fields
  var origin, corner, across, down: SIMD3<Float>
  // the studio, Studio's fields
  var zenith, horizon, keyDirection, keyRadiance: SIMD3<Float>
  // the scene
  var sigmaA: SIMD3<Float>
  var cardAlbedo: SIMD3<Float>
  var lobes: FiberBSDF.Lobes
  var keyCosRadius: Float
  var width, height: UInt32
  var pass: UInt32  // set before each dispatch
  var nodeCount: UInt32  // 0: no BVH, nothing to hit but the card
  var seed: UInt64

  init(scene: YarnScene, camera: SwatchCamera, width: Int, height: Int, seed: UInt64) {
    // Camera
    self.origin = camera.origin
    self.corner = camera.corner
    self.across = camera.across
    self.down = camera.down
    // Studio
    self.zenith = scene.studio.zenith
    self.horizon = scene.studio.horizon
    self.keyDirection = scene.studio.keyDirection
    self.keyRadiance = scene.studio.keyRadiance
    self.keyCosRadius = scene.studio.keyCosRadius
    // Scene
    self.sigmaA = scene.sigmaA
    self.cardAlbedo = scene.cardAlbedo
    self.lobes = scene.lobes

    self.width = UInt32(width)
    self.height = UInt32(height)

    self.pass = 0
    self.nodeCount = UInt32(scene.bvh.nodes.count)

    self.seed = seed
  }
}
