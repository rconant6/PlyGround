/// Which face of the fabric a row is worked on: the right side (RS), which shows when the piece is worn, or
/// the wrong side (WS).
public enum Side: Hashable, Sendable {
  case rs, ws

  /// Flat knitting: row 0 from the cast-on is RS, then they alternate. In the round, ask
  /// Construction.side(ofRow:) instead.
  public init(row: Int) {
    self = row.isMultiple(of: 2) ? .rs : .ws
  }

  /// The short form patterns use.
  public var label: String {
    switch self {
    case .rs: "RS"
    case .ws: "WS"
    }
  }

  /// Get the other face
  public var turned: Side {
    self == .rs ? .ws : .rs
  }

  /// How a knit or purl worked on this side shows on the right side. A knit worked on the WS is
  /// a purl bump from the front, and the reverse: the same loop, seen from the other side.
  /// Precondition: `worked` is .knit or .purl.
  public func rsFace(ofWorked worked: Stitch) -> Stitch {
    precondition(worked == .knit || worked == .purl)

    return switch self {
    case .rs: worked
    case .ws: worked == .knit ? .purl : .knit
    }
  }
}
