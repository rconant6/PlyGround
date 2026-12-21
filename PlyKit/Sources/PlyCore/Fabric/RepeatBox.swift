//
//  RepeatBox.swift
//  PlyKit
//
//  Created by Randy Conant on 12/21/26.
//

/// A chart's repeat: the columns repeated across and the rows repeated up. Codable as
/// { "cols": [lo, hi], "rows": [lo, hi] }: Range<Int> encodes as its two bounds.
public struct RepeatBox: Hashable, Codable, Sendable {
  public var cols: Range<Int>
  public var rows: Range<Int>

  public init(cols: Range<Int>, rows: Range<Int>) {
    self.cols = cols
    self.rows = rows
  }

  /// The whole chart: no edges, no set-up or finishing rows. Every chart before v4.
  public static func whole(width: Int, height: Int) -> RepeatBox {
    RepeatBox(cols: 0..<max(width, 0), rows: 0..<max(height, 0))
  }

  /// Non-empty, and inside a width × height chart.
  public func fits(width: Int, height: Int) -> Bool {
    return !cols.isEmpty && !rows.isEmpty && cols.lowerBound >= 0 && cols.upperBound <= width
      && rows.lowerBound >= 0 && rows.upperBound <= height
  }
}
