//
//  FiberLook.swift
//  PlyKit
//
//  Created by Randy Conant on 12/15/26.
//

import PlyCore

/// How a fiber lies and shines for drawing. First guesses, not measured.
/// TODO: update values based on eyeballing it
struct FiberLook: Sendable {
  var fibersPerPly: Int  // ~300: far fewer than real, each fatter
  var fill: Float  // the share of a ply's cross-section its fibers cover
  var centerBias: Float  // 1 spreads fibers evenly over the ply; more packs them in
  var migration: ClosedRange<Float>  // a fiber's distance from its ply's center swings across this
  var migrationPeriodMm: Float  //   share of its own radius, once every this many mm
  var singlesRatio: Float  // singles twist / ply twist (1.6)
  var flyawaysPerMm: Float
  var flyawayLengthMm: ClosedRange<Float>
  var segmentMm: Float  // 0.15: one polyline step

  // pbrt's hair parameters: longitudinal and azimuthal roughness (0…1), the cuticle scales' tilt, and the
  // fiber's index of refraction (1.55 for keratin; close for the others)
  var betaM: Float, betaN: Float, alphaDegrees: Float, eta: Float

  /// The fiber's look: only its fuzz and shine differ from the others'.
  static func standard(_ fiber: Fiber) -> FiberLook {
    let tuners: TuneVal =
      switch fiber {
      case .wool: TuneVal(flyap: 1.5, flyal: 0.8...2.5, betam: 0.45, betan: 0.6, alpha: 3)
      case .alpaca: TuneVal(flyap: 2.5, flyal: 1...4, betam: 0.3, betan: 0.45, alpha: 2.5)
      case .mohair: TuneVal(flyap: 8, flyal: 3...8, betam: 0.2, betan: 0.3, alpha: 2)
      case .cotton: TuneVal(flyap: 0.6, flyal: 0.4...1.2, betam: 0.55, betan: 0.8, alpha: 0.0)
      case .silk: TuneVal(flyap: 0.2, flyal: 0.5...1.5, betam: 0.12, betan: 0.25, alpha: 0.0)
      case .bamboo: TuneVal(flyap: 0.3, flyal: 0.5...1.5, betam: 0.15, betan: 0.3, alpha: 0.0)
      case .acrylic: TuneVal(flyap: 1, flyal: 0.6...2, betam: 0.25, betan: 0.4, alpha: 0.0)
      }

    return FiberLook(
      fibersPerPly: 300,
      fill: 0.6,
      centerBias: 1.2,
      migration: 0.6...1.0,
      migrationPeriodMm: 4,
      singlesRatio: 1.6,
      flyawaysPerMm: tuners.flyap,
      flyawayLengthMm: tuners.flyal,
      segmentMm: 0.15,
      betaM: tuners.betam,
      betaN: tuners.betan,
      alphaDegrees: tuners.alpha,
      eta: 1.55,
    )
  }

  /// What differs by fiber: flyaways per mm and their lengths, then betaM, betaN and alphaDegrees.
  private struct TuneVal {
    let flyap: Float
    let flyal: ClosedRange<Float>
    let betam: Float
    let betan: Float
    let alpha: Float
  }
}

extension Fiber {
  /// How the fiber looks, in a few words: what its numbers in FiberLook aim for.
  public var desc: String {

    switch self {
    case .wool: "crimped, scaly: matte, a little fuzz"
    case .alpaca: "smoother scales, a soft glow and a light halo"
    case .mohair: "long slippery hairs: the halo with shine"
    case .cotton: "matte, crisp, little fuzz"
    case .silk: "smooth filament: a tight sheen"
    case .bamboo: "viscose: silky, slightly softer"
    case .acrylic: "smooth synthetic: some plastic shine"
    }
  }
}
