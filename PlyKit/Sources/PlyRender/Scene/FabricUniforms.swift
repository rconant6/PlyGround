//
//  FabricUniforms.swift
//  PlyKit
//
//  Created by Randy Conant on 12/14/26.
//
import simd

/// What the vertex shader needs each frame. Same layout as 'FabricUniforms' in FabricShaders.metal: 80 bytes.
struct FabricUniforms {
  var viewProjection: simd_float4x4                // 64 bytes
  var stitchSize: SIMD2<Float>                     // cm, one cell
  var padding: SIMD2<Float> = .zero                // keeps the struct a multiple of 16, as Metal's is
}
