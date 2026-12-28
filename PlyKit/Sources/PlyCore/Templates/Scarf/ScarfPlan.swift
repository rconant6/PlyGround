/// What to knit for a scarf: counts, and the real size after rounding to whole repeats.
public struct ScarfPlan: Hashable, Sendable {
  /// Which part of the scarf a row is in. bodyRow counts from the first body row, from 0.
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

  /// The part row r is in. `r` counts from the cast-on, from 0.
  public func row(at r: Int) -> Row {
    if r < borderRows || r >= borderRows + bodyRows {
      .border
    } else {
      .body(bodyRow: r - borderRows)
    }
  }
}
