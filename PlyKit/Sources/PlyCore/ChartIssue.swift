// ChartIssue: one problem Chart.issues() finds. Step P5.

/// One problem `Chart.issues()` finds.
public struct ChartIssue: Hashable, Sendable {
  public enum Kind: Hashable, Sendable { case unbalanced, mismatch, oddHeight }
  public let row: Int  // chart row, 0 = bottom (oddHeight: 0)
  public let kind: Kind
  // unbalanced: produced − consumed · mismatch: consumed − row below's produced · oddHeight: 0
  public let delta: Int

  public init(row: Int, kind: Kind, delta: Int) {
    self.row = row
    self.kind = kind
    self.delta = delta
  }
}
