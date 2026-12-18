// The tests' probe kernels (M4.6): each runs one piece of the tracer over a buffer of inputs, so the
// tests can check it against its CPU twin. Each step's probes compile only once that step's shaders
// exist: the tests pass the M46_* macros of the steps switched on (GPUSupport.swift), and the app
// passes none, so for the app this file is empty. Every probe struct has a Swift mirror in
// GPUSupport.swift, field for field.

// Where a field starts, in bytes: MSL has no offsetof.
#define PROBE_OFFSET(type, field) uint((thread char*)&probe_.field - (thread char*)&probe_)

#if M46_G2
// Sizes and offsets of the G2 structs, in the order GPUSupport's layoutG2 reads them.
kernel void probeLayoutG2(device uint* out [[buffer(0)]]) {
  { Segment probe_; out[0] = sizeof(Segment); out[1] = PROBE_OFFSET(Segment, radius);
    out[2] = PROBE_OFFSET(Segment, fiber); out[3] = PROBE_OFFSET(Segment, index); }
  { Node probe_; out[4] = sizeof(Node); out[5] = PROBE_OFFSET(Node, start);
    out[6] = PROBE_OFFSET(Node, count); out[7] = PROBE_OFFSET(Node, right); }
  { Ray probe_; out[8] = sizeof(Ray); out[9] = PROBE_OFFSET(Ray, hasSkip);
    out[10] = PROBE_OFFSET(Ray, skipFiber); out[11] = PROBE_OFFSET(Ray, skipHi); }
  { FiberHit probe_; out[12] = sizeof(FiberHit); out[13] = PROBE_OFFSET(FiberHit, segment);
    out[14] = PROBE_OFFSET(FiberHit, t); out[15] = PROBE_OFFSET(FiberHit, h); }
}

// Case i: a PCG32 from (seeds[i], streams[i]); 8 next()s into ints, then 8 next1()s into floats.
kernel void probePCG(const device ulong* seeds [[buffer(0)]], const device ulong* streams [[buffer(1)]],
                     device uint* ints [[buffer(2)]], device float* floats [[buffer(3)]],
                     uint i [[thread_position_in_grid]]) {
  PCG32 rng(seeds[i], streams[i]);
  for (uint k = 0; k < 8; ++k) ints[8 * i + k] = rng.next();
  for (uint k = 0; k < 8; ++k) floats[8 * i + k] = rng.next1();
}

// Case i: segment i against ray i, over (range.x, range.y). The hit's segment is set to i.
kernel void probeSegment(const device Segment* segments [[buffer(0)]], const device Ray* rays [[buffer(1)]],
                         device FiberHit* out [[buffer(2)]], constant float2& range [[buffer(3)]],
                         uint i [[thread_position_in_grid]]) {
  FiberHit h = intersectSegment(segments[i], rays[i], range.x, range.y);
  h.segment = i;
  out[i] = h;
}

// Case i: ray i through the whole BVH, from 1e-4 to ∞, as YarnScene does before the card.
kernel void probeBVH(const device Node* nodes [[buffer(0)]], const device uint* order [[buffer(1)]],
                     const device Segment* segments [[buffer(2)]], constant uint& nodeCount [[buffer(3)]],
                     const device Ray* rays [[buffer(4)]], device FiberHit* out [[buffer(5)]],
                     uint i [[thread_position_in_grid]]) {
  out[i] = walkBVH(nodes, order, segments, nodeCount, rays[i], 1e-4f, INFINITY);
}
#endif

#if M46_G3
kernel void probeLayoutG3(device uint* out [[buffer(0)]]) {
  Lobes probe_;
  out[0] = sizeof(Lobes); out[1] = PROBE_OFFSET(Lobes, sin2kAlpha); out[2] = PROBE_OFFSET(Lobes, cos2kAlpha);
  out[3] = PROBE_OFFSET(Lobes, s); out[4] = PROBE_OFFSET(Lobes, eta);
}

// One BSDF query: f and pdf for (wo, wi), and a sample for (wo, u), at h with this absorption.
struct BSDFCase { float3 wo; float3 wi; float3 sigmaA; float4 u; float h; };
struct BSDFResult { float3 f; float3 wi; float3 weight; float pdf; uint ok; };

kernel void probeBSDF(constant Lobes& lobes [[buffer(0)]], const device BSDFCase* cases [[buffer(1)]],
                      device BSDFResult* out [[buffer(2)]], uint i [[thread_position_in_grid]]) {
  BSDFCase c = cases[i];
  FiberBSDF bsdf(c.h, c.sigmaA, lobes);
  BSDFSample s = bsdf.sample(c.wo, c.u);
  BSDFResult r = {bsdf.f(c.wo, c.wi), s.wi, s.weight, bsdf.pdf(c.wo, c.wi), s.ok ? 1u : 0u};
  out[i] = r;
}
#endif

#if M46_G4
kernel void probeLayoutG4(device uint* out [[buffer(0)]]) {
  Params probe_;
  out[0] = sizeof(Params); out[1] = PROBE_OFFSET(Params, sigmaA); out[2] = PROBE_OFFSET(Params, lobes);
  out[3] = PROBE_OFFSET(Params, keyCosRadius); out[4] = PROBE_OFFSET(Params, width);
  out[5] = PROBE_OFFSET(Params, nodeCount); out[6] = PROBE_OFFSET(Params, seed);
}
#endif

#if M46_R1
// Ray i through RTScene.intersect with the card pushed out of reach: what the path loop sees.
// Its pipeline links ribbonIntersection, and the table at 4 holds it, with the segments at its buffer 0.
kernel void probeRTScene(primitive_acceleration_structure accel [[buffer(0)]],
                         const device Segment* segments [[buffer(1)]], const device Ray* rays [[buffer(2)]],
                         device FiberHit* out [[buffer(3)]], intersection_function_table<> functions [[buffer(4)]],
                         uint i [[thread_position_in_grid]]) {
  RTScene scene = {accel, functions, segments};
  Hit h = scene.intersect(rays[i]);
  FiberHit r = {h.kind == 2, h.segment, h.t, h.h};
  out[i] = r;
}
#endif
