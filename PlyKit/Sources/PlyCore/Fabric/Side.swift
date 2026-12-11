// Side: which face of the fabric a row is worked on (RS or WS). Step P4.

public enum Side: Hashable, Sendable {
  case rs, ws

  // flat: row 0 from the cast-on is RS, then they alternate
  public init(row: Int) {
    self = row.isMultiple(of: 2) ? .rs : .ws
  }

  public var label: String {
    switch self {
    case .rs: "RS"
    case .ws: "WS"
    }
  }
}
