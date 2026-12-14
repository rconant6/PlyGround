//
//  StitchInstance.swift
//  PlyKit
//
//  Created by Randy Conant on 12/13/26.
//

/// One stitch for the GPU. Same layout as 'StitchInstance' in FabricShaders.metal: 16 bytes, no padding
public struct StitchInstance: Hashable, Sendable {
	public var center: SIMD2<Float> // cm, in piece's space (origin bottom left, y up)
	public var shape: UInt32 // StitchShape.rawValue
	public var color: UInt32 // index into the Palette; 0 for now
}
