//
//  YarnMath.metal
//  PlyKit
//
//  Created by Randy Conant on 12/18/26.
//

#include <metal_stdlib>
using namespace metal;

/// PCG32 (O'Neill 2014, pcg-random.org): 64 bits of state, 32-bit outputs,
/// independent streams. Seeded per pixel and pass, so a render is the same
/// whatever order the threads run in. Bit-for-bit the same as PCG32.swift.
struct PCG32 {
  ulong state;
  ulong inc; // the stream, always odd

  PCG32(ulong seed, ulong stream) : state(0), inc((stream << 1) | 1) {
    next();
    state += seed;
    next();
  }

  uint next() {
    ulong old = state;
    state = old * 6364136223846793005UL + inc; // unsigned arithmetic wraps
    uint xorshifted = uint(((old >> 18) ^ old) >> 27);
    uint rot = uint(old >> 59);
    return (xorshifted >> rot) |
           (xorshifted << ((-rot) & 31)); // & 31: a shift by 32 is UB
  }

  /// Uniform in [0, 1): the top 24 bits, so every value is exact in a float and
  /// 1 never comes out.
  float next1() { return float(next() >> 8) * (1.0f / 16777216.0f); }

  // C++ leaves argument evaluation order unspecified: draw into locals, in
  // order.
  float2 next2() {
    float a = next1();
    float b = next1();
    return float2(a, b);
  }
  float4 next4() {
    float a = next1();
    float b = next1();
    float c = next1();
    float d = next1();
    return float4(a, b, c, d);
  }
};

/// Ray.swift, with Skip flattened (MSL has no optionals). Field order is the layout the probe checks.
struct Ray {
  float3 origin;
  float3 direction;                // unit length
  /// A ray leaving a fiber ignores segments skipLo...skipHi of fiber skipFiber,
  /// so it can't hit its own ribbon at t ~ 0. Read the three only when hasSkip.
  bool hasSkip;
  uint skipFiber, skipLo, skipHi;

  float3 at(float t) const { return origin + t * direction; }
};

/// A right-handed orthonormal basis. Local coordinates are the components along x, y and z.
struct Frame {
  float3 x, y, z;

  /// pbrt's fiber frame: x along the fiber, z the outgoing direction with its along-fiber part removed
  /// (the ribbon faces it), y = z * x. In it, sin(theta) is a direction's x, and phi is atan2(its z, its y).
  Frame(float3 tangent, float3 wo) {
    x = normalize(tangent);
    float3 p = wo - dot(wo, x) * x;
    if (length_squared(p) < 1e-12f) {
      // wo runs along the fiber: any perpendicular will do
      p = cross(x, abs(x.z) < 0.9f ? float3(0, 0, 1) : float3(1, 0, 0));
    }
    z = normalize(p);
    y = cross(z, x);
  }

  float3 local(float3 v) const { return float3(dot(v, x), dot(v, y), dot(v, z)); }
  float3 world(float3 v) const { return v.x * x + v.y * y + v.z * z; }
};

/// AABB.hit, the slab test. `inverse` is 1 / r.direction, worked out once per ray. A zero direction
/// component gives ±inf there, which min and max handle.
bool hitBox(float3 lo, float3 hi, Ray r, float3 inverse, float tMin, float tMax) {
  float3 t0 = (lo - r.origin) * inverse;
  float3 t1 = (hi - r.origin) * inverse;
  float3 lower = min(t0, t1);
  float3 upper = max(t0, t1);
  float tNear = max(max3(lower.x, lower.y, lower.z), tMin);
  float tFar = min(min3(upper.x, upper.y, upper.z), tMax);
  return tNear <= tFar;
}
