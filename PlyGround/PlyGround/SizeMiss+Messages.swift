//
//  SizeMiss+Messages.swift
//  PlyGround
//
//  Created by Randy Conant on 12/31/26.
//

import Foundation
import PlyCore

/// What a size that comes out wrong says to the knitter. Wording to confirm with the knitter.
nonisolated extension SizeMiss {
  /// "Comes out 68.9 cm around, not 50.4 cm (37% too big). A repeat of 23 or 44 stitches would fit."
  func message(units: Units) -> String {
    func length(_ cm: Double) -> String {
      "\(units.show(cm).formatted(.number.precision(.fractionLength(0...1)))) \(units.lengthLabel)"
    }
    let way =
      switch dimension {
      case .around: "around"
      case .width: "wide"
      case .length: "long"
      case .height: "tall"
      case .depth: "deep"
      }
    let off = "\(Int(abs(percent).rounded()))% too \(percent > 0 ? "big" : "small")"
    var text = "Comes out \(length(knitCm)) \(way), not \(length(askedCm)) (\(off))."
    if let widths = Self.suggestion(repeatWidths) { text += " " + widths }
    if let edgeStitches { text += " Or keep the chart and use \(edgeStitches) edge stitches each side." }
    return text
  }

  /// "A repeat of 23 or 44 stitches would fit." Nil for none.
  static func suggestion(_ repeatWidths: [Int]) -> String? {
    guard !repeatWidths.isEmpty else { return nil }
    let widths = repeatWidths.map(String.init).joined(separator: " or ")
    return "A repeat of \(widths) \(repeatWidths == [1] ? "stitch" : "stitches") would fit."
  }
}
