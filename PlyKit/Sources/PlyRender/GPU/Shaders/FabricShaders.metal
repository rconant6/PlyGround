//
//  FabricShaders.metal
//  PlyKit
//
//  Created by Randy Conant on 12/14/26.
//
//  Copied into the bundle as text and compiled at runtime
//  (ShaderLibrary), so `swift build` and `swift test` cover it.
//  One instanced draw: four vertices per stitch, a triangle strip over its
//  cell, and the fragment shader draws the stitch's shape as a signed distance
//  field (negative inside the yarn, positive outside).

#include <metal_stdlib>
using namespace metal;

// MARK: - Mirrors the Swift structs, byte for byte

/// StitchInstance.swift: 16 bytes, no padding.
struct StitchInstance {
  float2 center; // cm, in the piece's space (origin bottom-left, y up)
  uint shape;    // one of the k* constants below
  uint color;    // index into the palette
};

/// FabricUniforms.swift: 80 bytes.
struct FabricUniforms {
  float4x4 viewProjection; // piece cm -> clip space
  float2 stitchSize;       // cm, one cell
  float2 padding;          // keeps the struct a multiple of 16
};

/// StitchShape.swift's raw values.
constant uint kKnit = 0;
constant uint kPurl = 1;
constant uint kEyelet = 2;
constant uint kLeanRight = 3;
constant uint kLeanLeft = 4;
constant uint kCentered = 5;

/// Vertex -> fragment. Shape and color are flat: the same across the whole
/// cell.
struct Varyings {
  float4 position [[position]];
  float2 uv; // 0...1 across the cell, y up
  uint shape [[flat]];
  uint color [[flat]];
};

// MARK: - Vertex

/// One corner of one stitch's cell. vid 0...3 walks the cell as a triangle
/// strip: 0 (0,0), 1 (1,0), 2 (0,1), 3 (1,1).
vertex Varyings stitchVertex(uint vid [[vertex_id]], uint iid [[instance_id]],
                             const device StitchInstance *stitches
                             [[buffer(0)]],
                             constant FabricUniforms &u [[buffer(1)]]) {
  StitchInstance s = stitches[iid];
  float2 corner = float2(vid & 1, vid >> 1);
  float2 world = s.center + (corner - 0.5) * u.stitchSize;

  Varyings out;
  out.position = u.viewProjection * float4(world, 0, 1);
  out.uv = corner;
  out.shape = s.shape;
  out.color = s.color;
  return out;
}

// MARK: - Shapes, in the cell's 0...1 space
// Distances are in uv units, so a cell that isn't square stretches the shapes a
// little. Every number here is a look, not a knitting value: tune them by eye
// with the knitter.

/// Distance to a segment from a to b with rounded ends, r thick: one strand of
/// yarn.
static float capsule(float2 p, float2 a, float2 b, float r) {
  float2 pa = p - a;
  float2 ba = b - a;
  float along = clamp(dot(pa, ba) / dot(ba, ba), 0.0,
                      1.0); // nearest point on the segment
  return length(pa - along * ba) - r;
}

/// Distance to a knit stitch's V: two legs rising from a point near the cell's
/// bottom.
static float V(float2 p) {
  float left = capsule(p, float2(0.50, 0.10), float2(0.14, 0.92), 0.17);
  float right = capsule(p, float2(0.50, 0.10), float2(0.86, 0.92), 0.17);
  return min(left, right);
}

// MARK: - The look

/// THE SEAM: one stitch's color at uv (0...1 across its cell, y up). Everything
/// about how a stitch looks is in here; the yarn renderer replaces this body
/// and nothing else.
half4 stitchLook(uint shape, float2 uv, half4 yarn) {
  float d;           // signed distance to the yarn: < 0 inside
  bool hole = false; // an eyelet's centre, which you see through

  if (shape == kPurl) {
    // a loop lying across the cell
    d = capsule(uv, float2(0.14, 0.50), float2(0.86, 0.50), 0.22);
  } else if (shape == kEyelet) {
    // a ring of yarn around a hole
    float r = length(uv - 0.5);
    d = abs(r - 0.30) - 0.08;
    hole = r < 0.22;
  } else if (shape == kLeanRight || shape == kLeanLeft) {
    // a V tipped right as it rises, its right leg on top and thicker; ssk is
    // the mirror
    float2 p = uv;
    if (shape == kLeanLeft) {
      p.x = 1 - p.x;
    }
    p.x -= 0.22 * (p.y - 0.10);
    d = min(V(p), capsule(p, float2(0.50, 0.10), float2(0.86, 0.92), 0.21));
  } else if (shape == kCentered) {
    // a V with an upright strand on top, as thick as the leaning decreases' top
    // strand
    d = min(V(uv), capsule(uv, float2(0.50, 0.10), float2(0.50, 0.92), 0.21));
  } else {
    // kKnit, and anything unknown
    d = V(uv);
  }

  float aa = fwidth(d); // one pixel's worth of distance: sharp at any zoom
  float coverage = 1 - smoothstep(-aa, aa, d); // 1 on the yarn, 0 off it
  float roundness =
      sqrt(saturate(-d / 0.17)); // 0 at a strand's edge, 1 along its middle
  half4 lit =
      yarn * half(mix(0.72, 1.12, roundness)); // a tube catches light along its
                                               // middle (look, to confirm)
  half4 gap =
      yarn * 0.45h; // the fabric's back in shadow between loops (to confirm)
  half4 back = hole ? yarn * 0.25h : gap; // a hole is darker than a gap
  return half4(mix(back, lit, half(coverage)).rgb, 1);
}

// MARK: - Fragment

/// The stitch's look at this pixel, in its palette color.
fragment half4 stitchFragment(Varyings in [[stage_in]],
                              constant float4 *palette
                              [[buffer(0)]] // Palette.padded: always 8 colors
) {
  return stitchLook(in.shape, in.uv, half4(palette[in.color]));
}
