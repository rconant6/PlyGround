/// One problem `Chart.issues(for:growth:)` finds.
public struct ChartIssue: Hashable, Sendable {
  public enum Kind: Hashable, Sendable {
    /// A row, or its part of the box, that makes more or fewer stitches than it takes.
    case unbalanced
    /// A row that doesn't take the number of stitches the row below it made.
    case mismatch
    /// A flat chart with an odd number of repeated rows: RS and WS would swap on every repeat.
    case oddHeight
    /// A color carried behind too many stitches: `cols` are the chart columns it crosses, in the order it
    /// crosses them (left → right, wrapping into the next repeat).
    case longFloat(color: Int, cols: [Int])
    /// Cells of a cable stitch that don't make a whole cable.
    case brokenCable(cols: [Int])
    /// A flat chart's cable on a WS row.
    case cableOnWS(cols: [Int])
    /// A growing chart's box rows don't add a whole number of repeats.
    case growthNotWhole
  }

  public let row: Int  // chart row, 0 = bottom (oddHeight: the box's bottom row)
  public let kind: Kind
  /// How far off it is, by kind.
  /// unbalanced: produced − consumed · mismatch: consumed − row below's produced · oddHeight: 0
  /// longFloat: the float's length in stitches (cols.count)
  /// brokenCable, cableOnWS: number of cells
  /// growthNotWhole: the stitches the box rows add each pass (top's produced − bottom's consumed)
  public let delta: Int

  /// The longest a color is carried before the chart is flagged. Stranded-knitting guidance is "no more
  /// than about 5 stitches, or 2.5 cm (1 in)", else catch the float;
  /// 5 stitches is the rule here (to confirm).
  public static let longestFloat = 5

  public init(row: Int, kind: Kind, delta: Int) {
    self.row = row
    self.kind = kind
    self.delta = delta
  }
}
