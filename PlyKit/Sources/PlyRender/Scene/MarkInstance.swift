//
//  MarkInstance.swift
//  PlyKit
//
//  Created by Randy Conant on 12/30/26.
//

/// What fills a mark. The raw values are the shader's constants.
public enum MarkLook: UInt32, CaseIterable, Sendable {
  case knitBed = 0  // dark gap: hides the plain stitches under a knit crossing
  case purlBed = 1  // purl stitches: the same, for a crossing on a purl background
  case strand = 2  // knit stitches, slanted along the mark
  case bobble = 3  // a ball
  case wrap = 4  // turns of yarn, one above the other
}

/// One mark for the GPU. Same layout as `MarkInstance` in FabricShaders.metal: 32 bytes, no padding.
public struct MarkInstance: Hashable, Sendable {
  public var bottom: SIMD2<Float>  // cm: the middle of its bottom edge
  public var top: SIMD2<Float>  // cm: the middle of its top edge
  public var width: Float  // cm, the same all the way up
  public var look: UInt32  // MarkLook.rawValue
  public var color: UInt32  // index into the Palette
  public var count: UInt32  // stitches across a bed or strand; a wrap's turns
}
