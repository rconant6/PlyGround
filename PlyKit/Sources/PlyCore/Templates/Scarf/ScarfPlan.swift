// ScarfPlan: what to knit: counts, the real size and the yarn it takes. Step P6.

/// What to knit: counts, the real size, and the yarn it takes
public struct ScarfPlan: Hashable, Sendable {
  public enum Row: Hashable, Sendable {
    case border
    case body(bodyRow: Int)
  }

  public let castOn: Int
  public let repeatsAcross: Int
  public let repeatsUp: Int
  public let borderRows: Int  // at each end
  public let bodyRows: Int
  public let totalRows: Int
  public let widthCm: Double  // as knitted, after rounding
  public let lengthCm: Double

  /// 'r' counts from the cast-on, from 0.
  public func row(at r: Int) -> Row {
    if r < borderRows || r >= borderRows + bodyRows {
      .border
    } else {
      .body(bodyRow: r - borderRows)
    }
  }
}
