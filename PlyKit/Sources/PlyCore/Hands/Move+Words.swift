//
//  Move+Words.swift
//  PlyKit
//
//  Created by Randy Conant on 12/31/26.
//

// Moves as a pattern writes them: common US usage, to confirm with the knitter.

extension Move {
  /// The move as a phrase, as it's worked on that side.
  func words(on side: Side) -> String {
    switch self {
    case .work(let s, let n, _, let from):
      if case .tool(let t) = from {
        "\(Self.worked(s, count: n, on: side)) from the \(t.kind.name)"
      } else {
        Self.worked(s, count: n, on: side)
      }
    case .workInOne(let stitches, _):
      "(\(stitches.map { Self.worked($0, count: 1, on: side) }.joined(separator: ", "))) into one stitch"
    case .slip(let n, _, .tool(let t)): "slip \(n) to a \(t.kind.name)"
    case .slip(let n, .tool(let t), .left): "slip the last \(n) from the \(t.kind.name) back to the left needle"
    case .slip(let n, _, _): "slip \(n)"
    case .passOver(let n): "pass the other \(n) over the last one worked"
    case .wrap(_, let turns): "wrap the yarn around them \(turns) \(turns == 1 ? "time" : "times")"
    case .put(_, .front): "hold in front"
    case .put(_, .back): "hold in back"
    case .put: "set it aside"
    case .yarn(let p): "bring the yarn to the \(p == .front ? "front" : "back")"
    case .placeMarker: "pm"  // "place marker"
    case .removeMarker: "remove m"
    case .slipMarker: "sm"  // "slip marker"
    case .turn: "turn"
    case .around: "begin the next round"
    }
  }
  /// "k2", "k2 tbl", "k2tog", "[k2tog] 2 times". The stitch is its RS name; the words are for that side.
  private static func worked(_ stitch: Stitch, count: Int, on side: Side) -> String {
    switch stitch {
    case .knit, .purl: "\(stitch.abbreviation(on: side))\(count)"
    case .ktbl: "\(Stitch.knit.abbreviation(on: side))\(count) tbl"  // "tbl": through the back loop
    default:
      count == 1 ? stitch.abbreviation(on: side) : "[\(stitch.abbreviation(on: side))] \(count) times"
    }
  }
}

extension [Move] {  // an extension on arrays of Move only
  /// The moves as one sentence, starting on that side. Each `turn` switches sides, so a bobble's rows read
  /// "p3, turn, k3".
  public func sentence(on side: Side) -> String {
    var side = side
    var phrases: [String] = []
    for move in self {
      phrases.append(move.words(on: side))
      if move == .turn { side = side.turned }
    }
    guard let last = phrases.popLast() else { return "" }
    if !phrases.isEmpty { phrases.append("then \(last)") } else { phrases = [last] }

    let text = phrases.joined(separator: ", ")
    return text.prefix(1).uppercased() + text.dropFirst() + "."
  }
}
