//
//  YarnTracer.metal
//  PlyKit
//
//  Created by Randy Conant on 12/18/26.
//

// The path tracer over the hand-built BVH, translated from PathTracer.swift, YarnScene.swift and
// SwatchRenderer.sample. Needs YarnMath, YarnGeometry and FiberBSDF above it: the files are joined in order.

/// GPUParams, field for field: 240 bytes. Everything one pass needs that isn't a buffer.
struct Params {
  // the camera, SwatchCamera's four fields
  float3 origin, corner, across, down;
  // the studio
  float3 zenith, horizon, keyDirection, keyRadiance;
  // the scene
  float3 sigmaA;
  float3 cardAlbedo;
  Lobes lobes;
  float keyCosRadius;
  uint width, height;
  uint pass;       // set before each dispatch
  uint nodeCount;  // 0: no BVH, nothing to hit but the card
  ulong seed;
};

/// YarnScene.Hit with its Surface flattened. kind: 0 nothing (the ray escapes), 1 the card, 2 a fiber.
/// segment and h mean something only for a fiber.
struct Hit {
  int kind;
  float t;
  float3 point;
  uint segment;
  float h;
};

/// Studio.radiance: a dome from a dim horizon to a bright zenith, plus one round softbox.
float3 studioRadiance(constant Params& p, float3 d) {
  // Below the horizon (the card's side) gets the horizon's light; straight up gets the zenith's.
  float3 base = mix(p.horizon, p.zenith, float3(max(d.z, 0.0f)));
  return dot(d, p.keyDirection) >= p.keyCosRadius ? base + p.keyRadiance : base;
}

/// Where the ray meets the card (z = 0): infinity when it doesn't head down.
float cardDistance(Ray r) {
  return r.direction.z < 0 ? -r.origin.z / r.direction.z : INFINITY;
}

/// YarnScene.intersect over the hand BVH: the nearest fiber before the card, else the card, else nothing.
struct BVHScene {
  const device Node* nodes;
  const device uint* order;
  const device Segment* segments;
  uint nodeCount;

  Hit intersect(Ray r) const {
    float tCard = cardDistance(r);
    FiberHit f = walkBVH(nodes, order, segments, nodeCount, r, 1e-4f, tCard);
    if (f.found) {
      Hit hit = {2, f.t, r.at(f.t), f.segment, f.h};
      return hit;
    }
    // No fiber before the card: the card if the ray reaches it, else the ray escapes to the studio.
    if (isfinite(tCard)) {
      Hit hit = {1, tCard, r.at(tCard), 0, 0};
      return hit;
    }
    Hit nothing = {0, 0, float3(0), 0, 0};
    return nothing;
  }
};

constant int maxDepth = 32;      // light yarn needs many bounces inside the strand
constant int rouletteAfter = 4;  // bounces before a path may be stopped at random

/// PathTracer.radiance: the light arriving back along `ray`, by one random path. Written once for any
/// scene with `Hit intersect(Ray) const`, so the ray-tracing API's scene can use it too.
template <typename Scene>
float3 radiance(Ray ray, Scene scene, const device Segment* segments, constant Params& p, thread PCG32& rng) {
  float3 light = float3(0);
  float3 beta = float3(1);

  for (int depth = 0; depth < maxDepth; ++depth) {
    Hit hit = scene.intersect(ray);

    // if/else, not a switch: a `break` in a switch's case would end the case, not the loop.
    if (hit.kind == 0) {
      light += beta * studioRadiance(p, ray.direction);
      break;
    } else if (hit.kind == 1) {
      // The card: a cosine-weighted bounce off matte paper.
      float2 u = rng.next2();
      float r = sqrt(u.x);
      float theta = 2.0f * M_PI_F * u.y;
      float3 wi = float3(r * cos(theta), r * sin(theta), sqrt(1 - u.x));
      beta *= p.cardAlbedo;
      Ray next = {hit.point + float3(0, 0, 1e-4f), wi, false, 0, 0, 0};
      ray = next;
    } else {
      Segment seg = segments[hit.segment];
      float3 wo = -ray.direction;
      Frame frame(normalize(seg.b - seg.a), wo);  // FiberSegment.tangent
      FiberBSDF bsdf(hit.h, p.sigmaA, p.lobes);

      BSDFSample s = bsdf.sample(frame.local(wo), rng.next4());
      if (!s.ok) break;
      beta *= s.weight;
      // Skip this segment and two neighbors each side. max(_, 2u) first, so the subtraction can't wrap.
      Ray next = {hit.point, normalize(frame.world(s.wi)), true, seg.fiber, max(seg.index, 2u) - 2, seg.index + 2};
      ray = next;
    }

    if (depth >= rouletteAfter) {
      float q = max(0.05f, 1 - max3(beta.x, beta.y, beta.z));  // the dimmer the path, the likelier it stops
      if (rng.next1() < q) break;
      beta /= 1 - q;  // survivors stand in for the stopped ones, so the average stays right
    }
  }
  return light;
}

/// One pass: SwatchRenderer.sample for every pixel, added onto `sum`. No atomics: each thread owns its
/// pixel, and a pass starts only after the one before it finishes.
kernel void tracePassBVH(constant Params& p             [[buffer(0)]],
                         const device Segment* segments [[buffer(1)]],
                         const device Node* nodes       [[buffer(2)]],
                         const device uint* order       [[buffer(3)]],
                         device float3* sum             [[buffer(4)]],
                         uint2 gid                      [[thread_position_in_grid]]) {
  if (gid.x >= p.width || gid.y >= p.height) return;
  uint pixel = gid.y * p.width + gid.x;

  // The CPU's seeding: the pass scrambled by the golden-ratio constant, one stream per pixel.
  PCG32 rng(p.seed ^ (ulong(p.pass) * 0x9E3779B97F4A7C15UL), ulong(pixel));
  float2 j = rng.next2();

  // SwatchCamera.ray through (x + j.x, y + j.y).
  float x = float(gid.x) + j.x;
  float y = float(gid.y) + j.y;
  Ray ray = {p.origin, normalize(p.corner + x * p.across + y * p.down - p.origin), false, 0, 0, 0};

  BVHScene scene = {nodes, order, segments, p.nodeCount};
  float3 c = radiance(ray, scene, segments, p, rng);
  // A NaN or infinite path counts as black, so one bad path can't spoil a pixel's average.
  sum[pixel] += all(isfinite(c)) ? c : float3(0);
}
