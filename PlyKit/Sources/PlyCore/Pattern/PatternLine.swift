//
//  PatternLine.swift
//  PlyKit
//
//  Created by Randy Conant on 12/22/26.
//

/// One line of the written pattern, and what it covers. Row numbers are 1-based, as the text numbers
/// them. The text is the knitter's to word; the rows say what it covers, so knitting mode can follow a
/// line without reading its words.
public struct PatternLine: Hashable, Sendable {
  public let text: String
  /// The rows this line covers: "Rows 1–6: knit." covers 1...6. A repeat line covers the rows it adds.
  /// nil for a note that covers no row: the color key, the cast-on, the join, the bind-off.
  public let rows: ClosedRange<Int>?
  /// The chart row this line writes, when it writes one.
  public let chartRow: Int?
  /// A repeat line's: the rows whose lines are worked again ("Repeat rows 7–8 …" repeats 7...8).
  public let repeating: ClosedRange<Int>?

  public init(
    _ text: String,
    rows: ClosedRange<Int>? = nil,
    chartRow: Int? = nil,
    repeating: ClosedRange<Int>? = nil,
  ) {
    self.text = text
    self.rows = rows
    self.chartRow = chartRow
    self.repeating = repeating
  }

  /// A line that covers no row.
  public static func note(_ text: String) -> PatternLine {
    PatternLine(text)
  }
}
