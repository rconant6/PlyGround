//
//  DesignError+Messages.swift
//  PlyGround
//
import Foundation
import PlyCore

/// What PlyCore's errors say to the knitter: the open/save alerts, and the form's field errors.
/// The messages belong to the app (wording, later localization), so this lives here, not in PlyCore.
/// Wording to confirm with the knitter.
extension DesignError: @retroactive LocalizedError {
  public var errorDescription: String? {
    switch self {
    case .invalidGauge: "The gauge must be more than 0 and at most 100 stitches and rows per 10 cm."
    case .invalidYarn: "Meters per skein must be more than 0 and at most 5000."
    case .invalidSize: "The size, border or chart is out of range."
    case .outOfRange: "That cell is outside the chart."
    case .unreadable: "This isn't a PlyGround design, or it's damaged."
    case .invalidColor: "A design has 1 to 8 colors, and every chart cell must use one of them."
    case .invalidShaping:
      "The shaping doesn't fit: make the piece taller, or change fewer stitches."
    case .repeatTooWide(let stitches, let rib, let castOn, let fitting):
      [
        rib.map {
          "The \(stitches)-stitch repeat and the k\($0.knit), p\($0.purl) brim only meet at \(castOn) stitches: too many for this size."
        } ?? "The \(stitches)-stitch repeat is too wide for this size.",
        SizeMiss.suggestion(fitting) ?? "Try a narrower repeat.",
      ].joined(separator: " ")
    case .unsupportedVersion(let v):
      "This design was saved by a newer PlyGround (file version \(v))."
    case .invalidRepeat:
      "The repeat box doesn't work here: it must lie inside the chart, span every column in the round, and, in a shawl, add whole repeats each time its rows are worked."
    case .unworkable: "These stitches can't be worked in this order."
    }
  }
}
