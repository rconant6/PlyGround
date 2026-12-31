//
//  ChartIssue+Messages.swift
//  PlyGround
//
//  Created by Randy Conant on 12/31/26.
//

import PlyCore

/// What a chart's problems say to the knitter, wherever the pattern is shown or sent.
/// Wording to confirm with the knitter.
nonisolated extension ChartIssue {
  /// One line per kind of problem, naming the chart rows (from 1, as the chart numbers them), in a fixed
  /// order. Empty when there are none.
  static func messages(_ issues: [ChartIssue]) -> [String] {
    /// "Chart row 3" or "Chart rows 3, 7", for the issues `isKind` picks. Nil when it picks none.
    func rows(_ isKind: (Kind) -> Bool) -> (text: String, isOne: Bool)? {
      let rows = Set(issues.filter { isKind($0.kind) }.map { $0.row + 1 }).sorted()
      guard !rows.isEmpty else { return nil }
      let list = rows.map(String.init).joined(separator: ", ")
      return ("Chart \(rows.count == 1 ? "row" : "rows") \(list)", rows.count == 1)
    }

    var out: [String] = []
    if let r = rows({ $0 == .unbalanced }) {
      out.append(
        "\(r.text) \(r.isOne ? "makes" : "make") more or fewer stitches than \(r.isOne ? "it uses" : "they use")."
      )
    }
    if let r = rows({ $0 == .mismatch }) {
      out.append(
        "\(r.text) \(r.isOne ? "doesn't" : "don't") fit the stitches the row before leaves on the needle."
      )
    }
    if let r = rows({ if case .brokenCable = $0 { true } else { false } }) {
      out.append("\(r.text) \(r.isOne ? "has" : "have") only part of a cable or a wrap.")
    }
    if issues.contains(where: { $0.kind == .oddHeight }) {
      out.append("Charts for flat knitting need an even number of repeated rows.")
    }
    if let growth = issues.first(where: { $0.kind == .growthNotWhole }) {
      out.append("A shawl's rows must add whole repeats: these add \(growth.delta) stitches.")
    }
    if let r = rows({ if case .longFloat = $0 { true } else { false } }) {
      out.append(
        "\(r.text): long floats (over \(longestFloat) sts). Catch them or change the chart."
      )
    }
    return out
  }
}
