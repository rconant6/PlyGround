//
//  ShawlSpec+Form.swift
//  PlyGround
//
//  Created by Randy Conant on 12/22/26.
//
import PlyCore

/// The shawl's setup form, as data. SizeSection draws it.
extension ShawlSpec: SpecForm {
  static var caseKey: WritableKeyPath<Template, ShawlSpec?> & Sendable { \.shawl }

  static func form() -> [SpecGroup<ShawlSpec>] {
    [
      // Depth: from the middle of the top edge down to the point, once blocked.
      SpecGroup(
        title: "Size",
        rows: [
          .length("Depth", \.depthCm, .depth)
        ],
      ),
      // Garter stitches at each end of every row: they make the straight top edge, which lies flat.
      SpecGroup(
        title: "Edges",
        rows: [
          .count("Edge stitches", \.edgeStitches, okEdgeStitches, action: "Change Edge Stitches")
        ],
      ),
    ]
  }
}
