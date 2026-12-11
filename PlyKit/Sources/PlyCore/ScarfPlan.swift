// ScarfPlan: what to knit: counts, the real size and the yarn it takes. Step P6.

/// What to knit: counts, the real size, and the yarn it takes
public struct ScarfPlan: Hashable, Sendable {
  public enum Row: Hashable, Sendable {
    case border
    case body(chartRow: Int)
  }

  public let castOn: Int
  public let repeatsAcross: Int
  public let repeatsUp: Int
  public let borderRows: Int  // at each end
  public let chartHeight: Int
  public let totalRows: Int
  public let widthCm: Double  // as knitted, after rounding
  public let lengthCm: Double
  public let meters: Double
  public let skeins: Int

  public var stitchesMade: Int {
    castOn * totalRows
  }

  /// 'r' counts from the cast-on, from 0.
  public func row(at r: Int) -> Row {
    let bodyEnd = borderRows + repeatsUp * chartHeight
    guard r >= borderRows, r < bodyEnd else { return .border }
    return .body(chartRow: (r - borderRows) % chartHeight)
  }
}
