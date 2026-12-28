//
//  HatSpec+Form.swift
//  PlyGround
//
//  Created by Randy Conant on 12/13/26.
//
import PlyCore

/// The hat's setup form, as data. SizeSection draws it.
extension HatSpec: SpecForm {
  static var caseKey: WritableKeyPath<Template, HatSpec?> & Sendable { \.hat }

  static func form() -> [SpecGroup<HatSpec>] {
    [
      SpecGroup(
        title: "Head",
        rows: [
          .length("Head", \.headCm, .head),
          // Negative ease: the hat is knit smaller than the head, so the rib grips.
          .count("Ease", \.easePercent, okEase, action: "Change Ease", suffix: "%"),
        ],
      ),
      SpecGroup(
        title: "Size",
        rows: [
          .length("Height", \.heightCm, .height),
          .length("Brim", \.brimCm, .brim),
        ],
      ),
      // No brim: the plan ignores the rib, so the form doesn't offer it.
      SpecGroup(
        title: "Brim rib",
        rows: [
          .count("Knit", \.rib.knit, Rib.okCount, action: "Change Rib"),
          .count("Purl", \.rib.purl, Rib.okCount, action: "Change Rib"),
        ],
        enabled: { $0.brimCm > 0 },
      ),
      // The wedges the crown decreases in; 8 is the common choice (to confirm).
      SpecGroup(
        title: "Crown",
        rows: [
          .count("Sections", \.crownSections, okSections, action: "Change Crown")
        ],
      ),
    ]
  }
}
