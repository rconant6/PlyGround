//
//  ScarfSpec+Form.swift
//  PlyGround
//
//  Created by Randy Conant on 12/13/26.
//
// The scarf's setup form, as data: M1's Size and Border sections. SizeSection draws it.
import PlyCore

extension ScarfSpec: SpecForm {
  static var caseKey: WritableKeyPath<Template, ScarfSpec?> & Sendable { \.scarf }

  static func form() -> [SpecGroup<ScarfSpec>] {
    [
      SpecGroup(
        title: "Size",
        rows: [
          .length("Width", \.widthCm, .width),
          .length("Length", \.lengthCm, .length),
        ],
      ),
      // Garter (knit every row) lies flat, so it frames the body and stops the edges curling.
      // One garter ridge is 2 rows: the bump you count on the fabric.
      SpecGroup(
        title: "Border",
        rows: [
          .count("Edge stitches", \.edgeStitches, okEdgeStitches, action: "Change Edge Stitches"),
          .count("End ridges", \.borderRidges, okBorderRidges, action: "Change Border Ridges"),
        ],
      ),
    ]
  }
}
