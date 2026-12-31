//
//  FabricShaders.metal
//  PlyKit
//
//  Created by Randy Conant on 12/14/26.
//
//  Copied into the bundle as text and compiled at runtime
//  (ShaderLibrary), so `swift build` and `swift test` cover it.
//  Two instanced draws, each four vertices an instance, as a triangle strip.
//  First the stitches, one per cell; then the marks (crossings, bobbles and
//  wraps), blended over them. The fragment shaders draw the shapes as signed
//  distance fields (negative inside the yarn, positive outside).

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

/// MarkInstance.swift: 32 bytes, no padding.
struct MarkInstance {
  float2 bottom; // cm: the middle of its bottom edge
  float2 top;    // cm: the middle of its top edge
  float width;   // cm, the same all the way up
  uint look;     // one of the mark constants below
  uint color;    // index into the palette
  uint count;    // stitches across a bed or strand; a wrap's turns
};

/// StitchShape.swift's raw values.
constant uint kKnit = 0;
constant uint kPurl = 1;
constant uint kEyelet = 2;
constant uint kLeanRight = 3;
constant uint kLeanLeft = 4;
constant uint kCentered = 5;

/// MarkLook's raw values, in MarkInstance.swift.
constant uint kKnitBed = 0;
constant uint kPurlBed = 1;
constant uint kStrand = 2;
constant uint kBobble = 3;
constant uint kWrap = 4;

/// Vertex -> fragment. Shape and color are flat: the same across the whole
/// cell.
struct Varyings {
  float4 position [[position]];
  float2 uv; // 0...1 across the cell, y up
  uint shape [[flat]];
  uint color [[flat]];
};

/// The same for a mark.
struct MarkVaryings {
  float4 position [[position]];
  float2 p;               // where we are in the mark; markVertex has the units
  float2 extent [[flat]]; // how far p runs in x (and in y, for a wrap)
  uint look [[flat]];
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

/// One corner of one mark: a parallelogram with a flat bottom and top. The
/// corners go in stitchVertex's order.
vertex MarkVaryings markVertex(uint vid [[vertex_id]],
                               uint iid [[instance_id]],
                               const device MarkInstance *marks [[buffer(0)]],
                               constant FabricUniforms &u [[buffer(1)]]) {
  MarkInstance m = marks[iid];
  float2 corner = float2(vid & 1, vid >> 1);
  float2 world = mix(m.bottom, m.top, corner.y);
  world.x += (corner.x - 0.5) * m.width;

  MarkVaryings out;
  out.position = u.viewProjection * float4(world, 0, 1);
  out.look = m.look;
  out.color = m.color;
  if (m.look == kBobble) {
    // -1...1 both ways: the ball is the unit circle
    out.extent = float2(1, 1);
    out.p = corner * 2 - 1;
  } else if (m.look == kWrap) {
    // one unit is one turn's height, both ways
    float turn = (m.top.y - m.bottom.y) / float(m.count);
    out.extent = float2(m.width / turn, m.count);
    out.p = corner * out.extent;
  } else {
    // A bed or a strand: x in stitches across it, y in rows from the piece's
    // bottom, so its Vs sit level with the rows beside it.
    out.extent = float2(m.count, 0);
    out.p = float2(corner.x * float(m.count), world.y / u.stitchSize.y);
  }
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

/// Distance to a purl stitch: a loop lying across the cell.
static float purlLoop(float2 p) {
  return capsule(p, float2(0.14, 0.50), float2(0.86, 0.50), 0.22);
}

// MARK: - The look

/// The fabric's back in shadow between loops, as a share of the yarn's color (a
/// look, to confirm).
constant half kGap = 0.45h;

/// The yarn's shading at a signed distance d from its edge, over `back`. aa is
/// one pixel in d's units: sharp at any zoom.
static half4 shade(float d, float aa, half4 yarn, half4 back) {
  float coverage = 1 - smoothstep(-aa, aa, d); // 1 on the yarn, 0 off it
  float roundness =
      sqrt(saturate(-d / 0.17)); // 0 at a strand's edge, 1 along its middle
  half4 lit =
      yarn * half(mix(0.72, 1.12, roundness)); // a tube catches light along its
                                               // middle (look, to confirm)
  return half4(mix(back, lit, half(coverage)).rgb, 1);
}

/// THE SEAM: one stitch's color at uv (0...1 across its cell, y up). Everything
/// about how a stitch looks is in here; the yarn renderer replaces this body
/// and nothing else.
half4 stitchLook(uint shape, float2 uv, half4 yarn) {
  float d;           // signed distance to the yarn: < 0 inside
  bool hole = false; // an eyelet's centre, which you see through

  if (shape == kPurl) {
    d = purlLoop(uv);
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

  half4 back = yarn * (hole ? 0.25h : kGap); // a hole is darker than a gap
  return shade(d, fwidth(d), yarn, back);
}

/// One mark's color at p (its units are in markVertex). Alpha is 0 where the
/// fabric shows through. The numbers are looks, as above.
half4 markLook(uint look, float2 p, float2 extent, half4 yarn) {
  // One pixel in p's units. Taken from p, which is smooth: fract jumps at every
  // stitch, and fwidth of anything made from it draws a line there.
  float aa = max(fwidth(p.x), fwidth(p.y));

  if (look == kBobble) {
    // a ball, lit in the middle and falling away to its edge
    float r = length(p);
    float height = sqrt(saturate(1 - r * r));
    float alpha = 1 - smoothstep(1 - 2 * aa, 1.0, r);
    return half4(yarn.rgb * half(mix(0.55, 1.15, height)), half(alpha));
  }

  float2 cell = fract(p); // the place inside one stitch, or one turn

  if (look == kWrap) {
    // each turn is one strand all the way across, with round ends
    float d = capsule(float2(p.x, cell.y), float2(0.5, 0.5),
                      float2(extent.x - 0.5, 0.5), 0.46);
    float roundness = sqrt(saturate(-d / 0.46));
    float alpha = 1 - smoothstep(-aa, aa, d);
    return half4(yarn.rgb * half(mix(0.6, 1.12, roundness)), half(alpha));
  }

  half4 gap = yarn * kGap;
  if (look == kKnitBed) {
    return half4(gap.rgb, 1);
  }
  if (look == kPurlBed) {
    return shade(purlLoop(cell), aa, yarn, gap);
  }

  // kStrand: columns of knit, darker toward the strand's two edges so that it
  // stands off what it crosses
  half4 knit = shade(V(cell), aa, yarn, gap);
  float side = min(p.x, extent.x - p.x);
  float edge = mix(0.55, 1.0, smoothstep(0.0, 0.2, side));
  return half4(knit.rgb * half(edge), half(saturate(side / aa)));
}

// MARK: - Fragment

/// The stitch's look at this pixel, in its palette color.
fragment half4 stitchFragment(Varyings in [[stage_in]],
                              constant float4 *palette
                              [[buffer(0)]] // Palette.padded: always 8 colors
) {
  return stitchLook(in.shape, in.uv, half4(palette[in.color]));
}

/// The mark's look at this pixel, in its palette color, blended over what's
/// already drawn.
fragment half4 markFragment(MarkVaryings in [[stage_in]],
                            constant float4 *palette
                            [[buffer(0)]] // Palette.padded: always 8 colors
) {
  return markLook(in.look, in.p, in.extent, half4(palette[in.color]));
}
