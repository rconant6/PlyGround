//
//  FiberBSDF.metal
//  PlyKit
//
//  Created by Randy Conant on 12/18/26.
//

// A port of pbrt-v4's HairBxDF (Chiang, Bitterli, Tappan, Burley 2016), translated from FiberBSDF.swift.
// Directions are in the fiber frame: a direction's x is sin(theta) (along the fiber), and its azimuth is
// phi = atan2(z, y). Lobe p = 0 is R, 1 is TT, 2 is TRT, and 3 is everything after, lumped together.
// C++ needs a name declared before its use, so the helpers come first, then Outgoing, then FiberBSDF.

/// FiberBSDF.Lobes, field for field: 48 bytes. Everything that doesn't depend on h, built on the CPU.
struct Lobes {
  float v[4];           // each lobe's longitudinal variance (R, TT, TRT, the rest)
  float sin2kAlpha[3];  // sin of alpha, 2 alpha, 4 alpha
  float cos2kAlpha[3];
  float s;              // the azimuthal logistic's scale
  float eta;            // the fiber's index of refraction
};

/// The Swift (wi, weight)? tuple: ok is false for nil.
struct BSDFSample {
  bool ok;
  float3 wi;
  float3 weight;
};

/// Each lobe's attenuation. C++ can't return an array, so ap returns this.
struct Attenuation {
  float3 a[4];
};

// MARK: the scalar helpers

inline float sqr(float x) { return x * x; }
/// sqrt(x), with rounding errors just below 0 counted as 0.
inline float safeSqrt(float x) { return sqrt(max(0.0f, x)); }

/// I0, the modified Bessel function of the first kind, by its first ten series terms:
/// sum of x^(2i) / (4^i (i!)^2).
float i0(float x) {
  float sum = 0;
  float x2i = 1;
  float factorial = 1;
  float fourI = 1;
  for (int i = 0; i < 10; ++i) {
    if (i > 1) factorial *= float(i);
    sum += x2i / (fourI * sqr(factorial));
    x2i *= x * x;
    fourI *= 4;
  }
  return sum;
}

/// log I0, by its asymptotic form past 12, where I0 itself would overflow a float soon after.
float logI0(float x) {
  return x > 12 ? x + 0.5f * (-log(2 * M_PI_F) + log(1 / x) + 1 / (8 * x)) : log(i0(x));
}

/// Mp, the longitudinal lobe: how light spreads along the fiber (pbrt's form, stable for small v).
float mp(float cosThetaI, float cosThetaO, float sinThetaI, float sinThetaO, float v) {
  float a = cosThetaI * cosThetaO / v;
  float b = sinThetaI * sinThetaO / v;
  return v <= 0.1f
    ? exp(logI0(a) - b - 1 / v + 0.6931f + log(1 / (2 * v)))  // 0.6931 = ln 2
    : exp(-b) * i0(a) / (sinh(1 / v) * 2 * v);
}

/// The logistic distribution's density at x, with scale s.
float logistic(float x, float s) {
  float e = exp(-abs(x) / s);
  return e / (s * sqr(1 + e));
}

/// Its cumulative distribution: the share below x.
float logisticCDF(float x, float s) { return 1 / (1 + exp(-x / s)); }

/// The logistic, cut to a...b and rescaled to integrate to 1 there.
float trimmedLogistic(float x, float s, float a, float b) {
  return logistic(x, s) / (logisticCDF(b, s) - logisticCDF(a, s));
}

/// Inverts the trimmed logistic's CDF: u in 0...1 to x in a...b.
float sampleTrimmedLogistic(float u, float s, float a, float b) {
  float k = logisticCDF(b, s) - logisticCDF(a, s);
  float x = -s * log(1 / (u * k + logisticCDF(a, s)) - 1);
  return clamp(x, a, b);
}

/// The azimuth where lobe p leaves, relative to where it came in: 2p·gammaT - 2·gammaO + p·pi.
float bigPhi(int p, float gammaO, float gammaT) {
  float pf = float(p);
  return 2 * pf * gammaT - 2 * gammaO + pf * M_PI_F;
}

/// Np, the azimuthal lobe: how light spreads around the fiber, centered where lobe p leaves it.
float np(float phi, int p, float s, float gammaO, float gammaT) {
  float dPhi = phi - bigPhi(p, gammaO, gammaT);
  while (dPhi > M_PI_F) dPhi -= 2 * M_PI_F;
  while (dPhi < -M_PI_F) dPhi += 2 * M_PI_F;
  return trimmedLogistic(dPhi, s, -M_PI_F, M_PI_F);
}

// MARK: ap and frDielectric

/// The unpolarized Fresnel reflectance of a dielectric.
float frDielectric(float cosThetaI, float eta) {
  float c = clamp(cosThetaI, -1.0f, 1.0f);
  float e = eta;
  if (c < 0) {  // leaving the fiber: flip the interface
    e = 1 / e;
    c = -c;
  }
  float sin2T = (1 - sqr(c)) / sqr(e);
  if (sin2T >= 1) return 1;  // total internal reflection
  float ct = safeSqrt(1 - sin2T);
  float rParl = (e * c - ct) / (e * c + ct);
  float rPerp = (c - e * ct) / (c + e * ct);
  return (sqr(rParl) + sqr(rPerp)) / 2;
}

/// How much light leaves after p internal paths: reflected once, then through, then bounced back once
/// more, then the geometric series of everything after.
Attenuation ap(float cosThetaO, float eta, float h, float3 t) {
  float cosGammaO = safeSqrt(1 - sqr(h));
  float fr = frDielectric(cosThetaO * cosGammaO, eta);
  Attenuation r;
  r.a[0] = float3(fr);
  r.a[1] = sqr(1 - fr) * t;
  r.a[2] = r.a[1] * t * fr;
  float3 rest = float3(1) - t * fr;
  r.a[3] = r.a[2] * fr * t / rest;  // 1 - T·fr > 0 whenever fr < 1
  return r;
}

// MARK: Outgoing

/// The geometry f, pdf and sample all need from wo: its angles, the refracted path through the fiber,
/// each lobe's share of the light, and theta_o as each lobe sees it, shifted by the scales' tilt.
struct Outgoing {
  float sinTheta, cosTheta, phi;
  float gammaT;  // the refracted ray's angle inside the cross-section
  Attenuation a;  // each lobe's attenuation
  float sinThetaP[3], cosThetaP[3];

  Outgoing(float h, float3 sigmaA, Lobes l, float3 wo) {
    sinTheta = wo.x;
    cosTheta = safeSqrt(1 - sqr(sinTheta));
    phi = atan2(wo.z, wo.y);

    // Refraction into the fiber: theta by Snell's law, and gamma by the modified index Bravais found
    // for a tilted cylinder.
    float sinThetaT = sinTheta / l.eta;
    float cosThetaT = safeSqrt(1 - sqr(sinThetaT));
    float etaP = safeSqrt(sqr(l.eta) - sqr(sinTheta)) / cosTheta;
    float sinGammaT = h / etaP;
    float cosGammaT = safeSqrt(1 - sqr(sinGammaT));
    gammaT = asin(clamp(sinGammaT, -1.0f, 1.0f));

    // One pass through the fiber: the chord is 2 cos(gammaT) across, stretched by 1 / cos(thetaT).
    float3 d = sigmaA * (2 * cosGammaT / cosThetaT);
    float3 transmittance = float3(exp(-d.x), exp(-d.y), exp(-d.z));
    a = ap(cosTheta, l.eta, h, transmittance);

    // R sees theta_o tilted by -2 alpha, TT by +alpha, TRT by +4 alpha.
    sinThetaP[0] = sinTheta * l.cos2kAlpha[1] - cosTheta * l.sin2kAlpha[1];
    cosThetaP[0] = cosTheta * l.cos2kAlpha[1] + sinTheta * l.sin2kAlpha[1];
    sinThetaP[1] = sinTheta * l.cos2kAlpha[0] + cosTheta * l.sin2kAlpha[0];
    cosThetaP[1] = cosTheta * l.cos2kAlpha[0] - sinTheta * l.sin2kAlpha[0];
    sinThetaP[2] = sinTheta * l.cos2kAlpha[2] + cosTheta * l.sin2kAlpha[2];
    cosThetaP[2] = cosTheta * l.cos2kAlpha[2] - sinTheta * l.sin2kAlpha[2];
    for (int p = 0; p < 3; ++p) cosThetaP[p] = abs(cosThetaP[p]);
  }

  /// Each lobe's share of the light, by the mean of its three channels; the shares add to 1.
  /// Fills `share`, passed by reference: C++ can't return an array.
  void lobeShares(thread float (&share)[4]) const {
    float total = 0;
    for (int p = 0; p < 4; ++p) {
      share[p] = (a.a[p].x + a.a[p].y + a.a[p].z) / 3;
      total += share[p];
    }
    for (int p = 0; p < 4; ++p) share[p] = total > 0 ? share[p] / total : 0;
  }
};

// MARK: FiberBSDF

/// FiberBSDF.swift's struct: one fiber hit's scattering, for directions in the fiber frame.
struct FiberBSDF {
  float h;       // where across the fiber the ray landed, -1...1
  float gammaO;  // asin(h): the angle inside the fiber's cross-section where the ray landed
  float3 sigmaA; // absorption per unit length, in fiber radii (pbrt's units)
  Lobes lobes;

  FiberBSDF(float h, float3 sigmaA, Lobes lobes)
    : h(h), gammaO(asin(clamp(h, -1.0f, 1.0f))), sigmaA(sigmaA), lobes(lobes) {}

  /// pbrt's f: already divided by |cos(theta_i)| (wi.z), so a caller multiplies by |wi.z| and gets the
  /// plain lobe sum.
  float3 f(float3 wo, float3 wi) const {
    Outgoing o(h, sigmaA, lobes, wo);
    float sinThetaI = wi.x;
    float cosThetaI = safeSqrt(1 - sqr(sinThetaI));
    float phi = atan2(wi.z, wi.y) - o.phi;

    float3 sum = float3(0);
    for (int p = 0; p < 3; ++p) {
      float m = mp(cosThetaI, o.cosThetaP[p], sinThetaI, o.sinThetaP[p], lobes.v[p]);
      sum += m * o.a.a[p] * np(phi, p, lobes.s, gammaO, o.gammaT);
    }
    float m3 = mp(cosThetaI, o.cosTheta, sinThetaI, o.sinTheta, lobes.v[3]);
    sum += m3 * o.a.a[3] / (2 * M_PI_F);  // the lumped lobe is spread evenly around the fiber

    float cosine = abs(wi.z);
    return cosine > 0 ? sum / cosine : sum;
  }

  /// How likely `sample` is to pick wi: the same lobes as f, each by its share of the light.
  float pdf(float3 wo, float3 wi) const {
    Outgoing o(h, sigmaA, lobes, wo);
    float sinThetaI = wi.x;
    float cosThetaI = safeSqrt(1 - sqr(sinThetaI));
    float phi = atan2(wi.z, wi.y) - o.phi;
    float share[4];
    o.lobeShares(share);

    float sum = 0;
    for (int p = 0; p < 3; ++p) {
      float m = mp(cosThetaI, o.cosThetaP[p], sinThetaI, o.sinThetaP[p], lobes.v[p]);
      sum += m * share[p] * np(phi, p, lobes.s, gammaO, o.gammaT);
    }
    float m3 = mp(cosThetaI, o.cosTheta, sinThetaI, o.sinTheta, lobes.v[3]);
    sum += m3 * share[3] / (2 * M_PI_F);
    return sum;
  }

  /// A direction by importance: a lobe, then theta from its Mp, then phi from its Np.
  /// weight = f · |wi.z| / pdf. u: four uniforms in [0, 1). ok is false when the pdf is 0.
  BSDFSample sample(float3 wo, float4 u) const {
    Outgoing o(h, sigmaA, lobes, wo);

    // Pick a lobe in proportion to how much light it carries.
    float share[4];
    o.lobeShares(share);
    int p = 3;
    float cumulative = 0;
    for (int q = 0; q < 3; ++q) {
      cumulative += share[q];
      if (u[0] < cumulative) {
        p = q;
        break;
      }
    }

    // theta from the lobe's Mp, around the lobe's tilted theta_o.
    float u1 = max(u[1], 1e-5f);
    float cosTheta = 1 + lobes.v[p] * log(u1 + (1 - u1) * exp(-2 / lobes.v[p]));
    float sinTheta = safeSqrt(1 - sqr(cosTheta));
    float cosPhi = cos(2 * M_PI_F * u[2]);
    float sinThetaOP = p < 3 ? o.sinThetaP[p] : o.sinTheta;
    float cosThetaOP = p < 3 ? o.cosThetaP[p] : o.cosTheta;
    float sinThetaI = -cosTheta * sinThetaOP + sinTheta * cosPhi * cosThetaOP;
    float cosThetaI = safeSqrt(1 - sqr(sinThetaI));

    // phi from the lobe's Np, around where that path leaves the fiber.
    float dPhi = p < 3
      ? bigPhi(p, gammaO, o.gammaT) + sampleTrimmedLogistic(u[3], lobes.s, -M_PI_F, M_PI_F)
      : 2 * M_PI_F * u[3];
    float phiI = o.phi + dPhi;
    float3 wi = float3(sinThetaI, cosThetaI * cos(phiI), cosThetaI * sin(phiI));

    BSDFSample s = {false, float3(0), float3(0)};
    float density = pdf(wo, wi);
    if (!(density > 0)) return s;  // a NaN density is nil too, as Swift's guard
    s.ok = true;
    s.wi = wi;
    s.weight = f(wo, wi) * abs(wi.z) / density;
    return s;
  }
};
