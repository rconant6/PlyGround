//
//  ModelUniforms.swift
//  PlyKit
//
//  Created by Randy Conant on 12/16/26.
//

import simd

/// What the shaders need each frame.
/// Same layout as 'ModelUniforms' in ModelShaders.metal: 96 bytes.
struct ModelUniforms {
  var viewProjection: simd_float4x4  // 64 bytes
  var eye: SIMD3<Float>  // cm: to turn normals toward the camera
  var light: SIMD3<Float>  // unit: toward the key light
}
