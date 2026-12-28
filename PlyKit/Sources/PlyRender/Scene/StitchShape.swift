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

  /// The shape a stitch shows. Twisted and slipped stitches and cables have no shape of their own yet: they
  /// show as knits. Nil for noStitch, which a Fabric can't hold.
  public init?(_ stitch: Stitch) {
    switch (stitch.lean, stitch) {
    case (.right, _): self = .leanRight
    case (.left, _): self = .leanLeft
    case (nil, .knit), (nil, .ktbl), (nil, .slip),
      (nil, .c2f), (nil, .c2b), (nil, .c4f), (nil, .c4b):
      self = .knit
    case (nil, .purl): self = .purl
    case (nil, .yo): self = .eyelet
    default: return nil  // .noStitch
    }
  }
}
