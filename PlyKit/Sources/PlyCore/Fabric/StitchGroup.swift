//
//  StitchGroup.swift
//  PlyKit
//
//  Created by Randy Conant on 12/27/26.
//

// TODO: Confirm the common cables, bobbles and wraps

/// The stitches in the groups a knitter looks for them in. The picker and the symbol key both list these.
public enum StitchGroup: CaseIterable, Hashable, Sendable {
  case basic, decreases, increases, cables, raised

  public var name: String {
    switch self {

    case .basic: "Basic"
    case .decreases: "Decreases"
    case .increases: "Increases"
    case .raised: "Bobbles and wraps"
    case .cables: "Cables"
    }
  }
  public var stitches: [Stitch] {
    switch self {
    case .basic: [.knit, .purl, .ktbl, .slip, .noStitch]
    case .decreases: [.k2tog, .ssk, .p2tog, .ssp, .k3tog, .sssk, .sk2p, .cdd]
    case .increases: [.yo, .m1L, .m1R, .kfb]
    case .cables: Self.commonCables.map(Stitch.cable)
    case .raised: Self.commonBobbles.map(Stitch.bobble) + Self.commonWraps.map(Stitch.wrap)
    }
  }

  /// The cables offered without building one: the usual sizes (to confirm).
  private static let commonCables: [Cable] = [
    Cable(over: 1, under: 1, cross: .front),
    Cable(over: 1, under: 1, cross: .back),
    Cable(over: 2, under: 2, cross: .front),
    Cable(over: 2, under: 2, cross: .back),
    Cable(over: 3, under: 3, cross: .front),
    Cable(over: 3, under: 3, cross: .back),
    Cable(over: 2, under: 1, cross: .front, purled: true),
    Cable(over: 2, under: 1, cross: .back, purled: true),
    Cable(over: 2, under: 2, cross: .front, purled: true),
    Cable(over: 2, under: 2, cross: .back, purled: true),
    Cable(over: 2, middle: 1, under: 2, cross: .front, purled: true),
    Cable(over: 2, middle: 1, under: 2, cross: .back, purled: true),
    Cable(over: 1, under: 1, cross: .front, purled: false, twisted: true),
    Cable(over: 1, under: 1, cross: .back, purled: false, twisted: true),
    Cable(over: 1, under: 1, cross: .front, purled: true, twisted: true),
    Cable(over: 1, under: 1, cross: .back, purled: true, twisted: true),
  ]

  /// Some common bobbles, in the usual sizes (to confirm).
  private static let commonBobbles: [Bobble] = [
    Bobble(stitches: 3, rows: 2),
    Bobble(stitches: 5, rows: 2),
  ]
  /// Some common wraps, in the usual sizes (to confirm).
  private static let commonWraps: [Wrap] = [
    Wrap(stitches: 2, turns: 2),
    Wrap(stitches: 3, turns: 2),
  ]
}
