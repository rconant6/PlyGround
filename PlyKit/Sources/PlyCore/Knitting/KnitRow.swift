//
//  KnitRow.swift
//  PlyKit
//
//  Created by Randy Conant on 12/22/26.
//

/// One row of the piece as the knitter meets it: what to do, on which side, and what she should have
/// on the needle after it. Rows are numbered from 1, as the pattern numbers them.
public struct KnitRow: Hashable, Sendable {
  public let number: Int
  /// Flat, rows alternate from an RS first row; in the round every row is worked from the RS.
  public let side: Side
  /// The index, in Derived.lines, of the line that says how to work this row. For a row a repeat line
  /// covers, it's the line of the box row it repeats. Nil when no line covers it: the row still counts, so
  /// the ones after it keep their numbers.
  public let line: Int?
  /// The repeat line's index, when this row is a later pass of the box.
  public let repeatLine: Int?
  /// Which time through the repeat box (from 1), for a row of a box that's worked more than once.
  public let pass: Int?
  /// How many times the box is worked, alongside pass.
  public let passes: Int?
  /// The chart row this row works; nil for border, brim and crown rows.
  public let chartRow: Int?
  /// Stitches on the needle once this row is done: knitters count after shaping rows to check.
  public let stitches: Int

  public init(
    number: Int,
    side: Side,
    line: Int?,
    repeatLine: Int? = nil,
    pass: Int? = nil,
    passes: Int? = nil,
    chartRow: Int? = nil,
    stitches: Int,
  ) {
    self.number = number
    self.side = side
    self.line = line
    self.repeatLine = repeatLine
    self.pass = pass
    self.passes = passes
    self.chartRow = chartRow
    self.stitches = stitches
  }
}
