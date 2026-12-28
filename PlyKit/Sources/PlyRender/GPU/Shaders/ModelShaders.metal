//
//  ModelShaders.metal
//  PlyKit
//
//  Created by Randy Conant on 12/16/26.
//
//  Copied into the bundle as text and compiled at runtime (ShaderLibrary), so
//  `swift build` and `swift test` cover it. One indexed draw per mesh: the
//  mannequin in a flat tint, then the piece with the fabric's texture, both lit
//  by one key light plus a sky-to-floor ambient.

#include <metal_stdlib>
using namespace metal;

// MARK: - Mirrors the Swift structs, byte for byte

/// ModelVertex.swift: 48 bytes (each float3 takes 16, as SIMD3 does).
struct ModelVertex {
  float3 position; // cm, model space
  float3 normal;   // unit length
  float2 uv;       // into the fabric texture: 0…1, v down
};

/// ModelUniforms.swift: 96 bytes, once per frame.
struct ModelUniforms {
  float4x4 viewProjection;
  float3 eye;   // cm: to turn normals toward the camera
  float3 light; // unit: toward the key light
};

/// ModelRenderer.DrawParams: 32 bytes, once per draw.
struct DrawParams {
  float4 tint;   // the color when not textured (sRGB, alpha 1)
  uint textured; // 0: the tint; otherwise: the fabric texture
  uint pad[3];
};

// MARK: - Shaders

/// Vertex -> fragment, interpolated across each triangle.
struct Varyings {
  float4 position [[position]];
  float3 world;
  float3 normal;
  float2 uv;
};

/// An indexed draw, so vid is the index's value: the vertex it names.
vertex Varyings modelVertex(uint vid [[vertex_id]],
                            const device ModelVertex *vertices [[buffer(0)]],
                            constant ModelUniforms &u [[buffer(1)]]) {
  ModelVertex v = vertices[vid];
  Varyings out;
  out.position = u.viewProjection * float4(v.position, 1);
  out.world = v.position;
  out.normal = v.normal;
  out.uv = v.uv;
  return out;
}

/// The tint or the fabric, lit by the key light and the ambient.
fragment half4 modelFragment(Varyings in [[stage_in]],
                             constant ModelUniforms &u [[buffer(1)]],
                             constant DrawParams &d [[buffer(0)]],
                             texture2d<half> fabric [[texture(0)]],
                             sampler s [[sampler(0)]]) {
  // Two-sided: the side you see is lit, whichever way the mesh's normal points.
  float3 n = normalize(in.normal);
  float3 toEye = normalize(u.eye - in.world);
  if (dot(n, toEye) < 0) {
    n = -n;
  }

  half4 base = d.textured != 0 ? fabric.sample(s, in.uv) : half4(d.tint);
  float key = max(dot(n, u.light), 0.0);
  // Darker from the floor, lighter from the sky (look).
  float ambient = mix(0.30, 0.55, n.y * 0.5 + 0.5);
  // Key strength 0.75 (look).
  return half4(base.rgb * half(ambient + 0.75 * key), 1);
}
