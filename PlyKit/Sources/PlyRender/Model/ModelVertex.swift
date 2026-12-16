//
//  ModelVertex.swift
//  PlyKit
//
//  Created by Randy Conant on 12/15/26.
//

/// One vertex of a model mesh. Same layout as 'ModelVertex' in ModelShaders.metal: 48 bytes
/// (each SIMD3 takes 16, as a Metal float3 does; the struct pads to 16).
public struct ModelVertex: Hashable, Sendable {
  public var position: SIMD3<Float>  // cm, model space
  public var normal: SIMD3<Float>  // unit length
  public var uv: SIMD2<Float>  // into the fabric texture: 0…1, v down (a texture's row 0 is its top)
}
