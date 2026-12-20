//
//  YarnGeometry.metal
//  PlyKit
//
//  Created by Randy Conant on 12/18/26.
//

// Needs YarnMath.metal (Ray, Frame, hitBox) above it: the files are joined in order.

/// FiberSegment, field for field: 48 bytes (a float3 takes 16).
struct Segment {
  float3 a, b;
  float radius;
  uint fiber;   // which fiber
  uint index;   // its place along that fiber, from 0
};

/// BVH.Node with its AABB flattened: 48 bytes.
struct Node {
  float3 lo, hi;
  uint start;   // leaf: its first entry in `order`
  uint count;   // leaf: how many; 0 for an inner node
  uint right;   // inner: the right child's index
};

/// A fiber hit, optional by its found flag: 16 bytes.
struct FiberHit {
  bool found;
  uint segment;
  float t;
  float h;
};

/// FiberSegment.intersect: the segment as a ribbon facing the ray, a hit where the ray passes within
/// `radius` of the axis. t is along the ray at the closest approach; h is the signed offset across the
/// fiber, -1...1, in Frame(u, -d)'s y. Fills found, t and h; the caller knows the segment's index.
FiberHit intersectSegment(Segment s, Ray r, float tMin, float tMax) {
  FiberHit miss = {false, 0, 0, 0};

  // Closest points between the ray o + t·d (|d| = 1) and the axis a + s·u, s in 0...1.
  float3 d = r.direction;
  float3 u = s.b - s.a;
  float3 w = r.origin - s.a;
  float du = dot(d, u);
  float uu = dot(u, u);
  float dw = dot(d, w);
  float uw = dot(u, w);

  float denom = uu - du * du;  // >= 0; 0 when the ray runs along the segment
  float along = clamp(denom > 1e-12f * uu ? (uw - du * dw) / denom : 0.0f, 0.0f, 1.0f);
  float3 axis = s.a + along * u;  // the closest point on the segment, ends included
  float t = dot(axis - r.origin, d);  // the ray's closest point to it

  // Written as !(in range) so a NaN misses, as Swift's guard does.
  if (!(t > tMin && t < tMax)) return miss;
  float3 q = r.at(t) - axis;  // from the axis to the ray
  if (!(dot(q, q) <= s.radius * s.radius)) return miss;
  float3 y = Frame(u, -d).y;

  FiberHit hit = {true, 0, t, clamp(dot(q, y) / s.radius, -1.0f, 1.0f)};
  return hit;
}

/// BVH.intersect: the nearest hit, honoring r's skip. Its segment is the index into `segments`.
FiberHit walkBVH(const device Node* nodes, const device uint* order, const device Segment* segments,
                 uint nodeCount, Ray r, float tMin, float tMax) {
  FiberHit best = {false, 0, 0, 0};
  if (nodeCount == 0) return best;  // no nodes: nothing to hit
  float3 inverse = 1.0f / r.direction;
  float tFar = tMax;

  // A fixed stack in thread memory, like the CPU's [64 of UInt32]: depth stays well under 64.
  uint stack[64];
  stack[0] = 0;  // the root
  uint top = 1;
  while (top > 0) {
    top -= 1;
    uint i = stack[top];
    Node node = nodes[i];
    if (!hitBox(node.lo, node.hi, r, inverse, tMin, tFar)) continue;

    if (node.count > 0) {
      for (uint k = node.start; k < node.start + node.count; ++k) {
        uint index = order[k];
        Segment seg = segments[index];
        if (r.hasSkip && seg.fiber == r.skipFiber && seg.index >= r.skipLo && seg.index <= r.skipHi) {
          continue;
        }
        FiberHit h = intersectSegment(seg, r, tMin, tFar);
        if (h.found) {
          best = h;
          best.segment = index;
          tFar = h.t;  // only nearer hits count from here on
        }
      }
    } else {
      stack[top] = node.right;  // pushed first, so the left child is popped first
      stack[top + 1] = i + 1;
      top += 2;
    }
  }
  return best;
}
