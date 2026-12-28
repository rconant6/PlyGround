//
//  CowlSpec+Form.swift
//  PlyGround
//
//  Created by Randy Conant on 12/13/26.
//
import PlyCore

/// The cowl's setup form, as data. SizeSection draws it.
extension CowlSpec: SpecForm {
  static var caseKey: WritableKeyPath<Template, CowlSpec?> & Sendable { \.cowl }

  static func form() -> [SpecGroup<CowlSpec>] {
    [
      SpecGroup(
        title: "Size",
        rows: [
          .length("Circumference", \.circumferenceCm, .circumference),
          .length("Height", \.heightCm, .height),
        ],
      ),
      // In the round, one garter ridge is a knit round and a purl round.
      SpecGroup(
        title: "Border",
        rows: [
          .count("Border ridges", \.borderRidges, okBorderRidges, action: "Change Border Ridges")
        ],
      ),
    ]
  }
}
