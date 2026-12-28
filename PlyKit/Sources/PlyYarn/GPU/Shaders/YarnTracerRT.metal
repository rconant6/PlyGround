//
//  YarnTracerRT.metal
//  PlyKit
//
// The path loop over Metal's ray-tracing API: the same radiance<Scene> and BSDF as YarnTracer.metal,
// with a scene that asks Metal's acceleration structure (one box per segment) instead of the hand BVH.
// Needs every file before it: the files are joined in order.

#include <metal_raytracing>
using namespace metal::raytracing;

/// What the intersection function needs from the path's Ray that MSL's ray doesn't carry: the skip.
struct SkipPayload {
  bool hasSkip;
  uint fiber, lo, hi;
};

/// The intersection function's answer to Metal: whether the ribbon is hit, and how far along the ray.
struct RibbonResult {
  bool accept [[accept_intersection]];
  float distance [[distance]];
};

/// Called for each box the ray enters. A box only says "maybe": the ribbon test decides. maxDistance is
/// the nearest hit accepted so far, so a farther ribbon is refused, as in walkBVH.
[[intersection(bounding_box)]]
RibbonResult ribbonIntersection(float3 origin [[origin]], float3 direction [[direction]],
                                float minDistance [[min_distance]], float maxDistance [[max_distance]],
                                uint primitive [[primitive_id]],
                                const device Segment* segments [[buffer(0)]],
                                ray_data SkipPayload& skip [[payload]]) {
  RibbonResult refuse = {false, 0};
  Segment sg = segments[primitive];
  if (skip.hasSkip && sg.fiber == skip.fiber && sg.index >= skip.lo && sg.index <= skip.hi) return refuse;

  Ray r = {origin, direction, false, 0, 0, 0};
  FiberHit h = intersectSegment(sg, r, minDistance, maxDistance);
  RibbonResult result = {h.found, h.t};
  return result;
}

/// YarnScene.intersect over Metal's acceleration structure.
struct RTScene {
  primitive_acceleration_structure accel;
  intersection_function_table<> functions;
  const device Segment* segments;

  Hit intersect(Ray r) const {
    float tCard = cardDistance(r);

    intersector<> i;
    i.assume_geometry_type(geometry_type::bounding_box);  // told what it will meet, it skips the general cases
    // The skip travels in the payload to every call of the intersection function.
    SkipPayload skip = {r.hasSkip, r.skipFiber, r.skipLo, r.skipHi};
    // MSL's ray: origin, direction, min and max distance.
    ray query(r.origin, r.direction, 1e-4f, tCard);
    auto res = i.intersect(query, accel, functions, skip);

    if (res.type != intersection_type::none) {
      // The result carries the distance but not h: the same test on the same inputs gives both again.
      FiberHit h = intersectSegment(segments[res.primitive_id], r, 1e-4f, tCard);
      Hit hit = {2, h.t, r.at(h.t), res.primitive_id, h.h};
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

/// One pass: tracePassBVH with RTScene in place of the BVH's scene.
kernel void tracePassRT(constant Params& p                       [[buffer(0)]],
                        const device Segment* segments           [[buffer(1)]],
                        device float3* sum                       [[buffer(4)]],
                        primitive_acceleration_structure accel   [[buffer(5)]],
                        intersection_function_table<> functions  [[buffer(6)]],
                        uint2 gid                                [[thread_position_in_grid]]) {
  if (gid.x >= p.width || gid.y >= p.height) return;
  uint pixel = gid.y * p.width + gid.x;

  PCG32 rng(p.seed ^ (ulong(p.pass) * 0x9E3779B97F4A7C15UL), ulong(pixel));
  float2 j = rng.next2();
  float x = float(gid.x) + j.x;
  float y = float(gid.y) + j.y;
  Ray ray = {p.origin, normalize(p.corner + x * p.across + y * p.down - p.origin), false, 0, 0, 0};

  RTScene scene = {accel, functions, segments};
  float3 c = radiance(ray, scene, segments, p, rng);
  sum[pixel] += all(isfinite(c)) ? c : float3(0);
}
