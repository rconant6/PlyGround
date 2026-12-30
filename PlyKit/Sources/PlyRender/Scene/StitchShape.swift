//
//  StitchShape.swift
//  PlyKit
//
//  Created by Randy Conant on 12/13/26.
//

import PlyCore

/// The shapes the fragment shader can draw. The raw values are the shader's constants:
/// keep them in step with FabricShaders.metal.
public enum StitchShape: UInt32, CaseIterable, Sendable {
  case knit = 0  // a V
  case purl = 1  // horizontal bump
  case eyelet = 2  // ring around a hole (yo)
  case leanRight = 3  // a V tipped right, right leg on top (k2tog)
  case leanLeft = 4  // the mirror (ssk)
  case centered = 5  // a V with an upright strand on top (the centered double decrease)

  /// The shape a stitch shows. Twisted and slipped stitches, the increases but yo, and cables have no shape
  /// of their own yet: they show as knits. Nil for noStitch, which a Fabric can't hold.
  public init?(_ stitch: Stitch) {
    // No default: a new stitch without a shape is a build error here, not a crash in FabricGeometry.
    switch stitch {
    case .noStitch: return nil
    case .purl, .p2tog, .ssp: self = .purl
    case .yo: self = .eyelet
    case .k2tog, .k3tog: self = .leanRight
    case .ssk, .sssk, .sk2p: self = .leanLeft
    case .cdd: self = .centered
    case .knit, .ktbl, .slip, .m1L, .m1R, .kfb, .cable, .bobble, .wrap: self = .knit
    }
  }
}
