//
//  PCG32.swift
//  PlyKit
//
//  Created by Randy Conant on 12/15/26.
//

/// PCG32 (O'Neill 2014, pcg-random.org): 64 bits of state, 32-bit outputs, independent streams.
/// Seeded per pixel and pass, so a render is the same whatever order the threads run in.
struct PCG32 {
  private var state: UInt64
  private let inc: UInt64  // the stream, always odd

  init(seed: UInt64, stream: UInt64) {
    self.state = 0
    self.inc = (stream << 1) | 1
    _ = next()
    state &+= seed
    _ = next()
  }

  /// The next 32 random bits.
  mutating func next() -> UInt32 {
    let old = state
    state = old &* 6_364_136_223_846_793_005 &+ inc
    let xorshifted = UInt32(truncatingIfNeeded: ((old >> 18) ^ old) >> 27)
    let rot = UInt32(old >> 59)

    return (xorshifted >> rot) | (xorshifted << ((~rot &+ 1) & 31))
  }

  /// Uniform in [0, 1): the top 24 bits, so every value is exact in a Float and 1 never comes out.
  mutating func float() -> Float { Float(next() >> 8) * 0x1p-24 }
  /// Two, then four, uniforms in [0, 1), drawn in order: the GPU draws them the same way.
  mutating func float2() -> SIMD2<Float> {
    SIMD2(float(), float())
  }
  mutating func float4() -> SIMD4<Float> {
    SIMD4(float(), float(), float(), float())
  }
}
