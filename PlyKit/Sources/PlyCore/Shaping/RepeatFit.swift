//
//  RepeatFit.swift
//  PlyKit
//
//  Created by Randy Conant on 12/31/26.
//

/// Looking for a repeat width that suits a size, when the chart's own doesn't.
enum RepeatFit {
  /// The nearest widths to `width` that `fits` accepts, at most one narrower and one wider, in that order.
  /// Only widths a chart can have.
  static func widths(near width: Int, where fits: (Int) -> Bool) -> [Int] {
    let sides = Chart<Stitch>.sides
    let narrower = sides.last { $0 < width && fits($0) }
    let wider = sides.first { $0 > width && fits($0) }
    return [narrower, wider].compactMap { $0 }
  }
}
