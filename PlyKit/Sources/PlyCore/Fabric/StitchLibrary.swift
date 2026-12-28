//
//  StitchLibrary.swift
//  PlyKit
//
//  Created by Randy Conant on 12/22/26.
//

import Foundation

/// Named charts to start a design from. Bundled as JSON (StitchLibrary.json), decoded once.
public enum StitchLibrary {
  /// One named chart, stitches only: the design's main color is used for all of it.
  public struct Entry: Hashable, Codable, Sendable, Identifiable {
    public let name: String
    public let notes: String  // one line for the menu's help: what it is, where it's used
    public let growth: Growth  // .growing only for the shawl wedge
    public let chart: Chart<Stitch>
    public var id: String { name }
  }
  /// Every entry, in the file's order. Empty if the file is missing or doesn't decode (a test catches it).
  public static let entries: [Entry] = {
    guard let url = Bundle.module.url(forResource: "StitchLibrary", withExtension: "json"),
      let data = try? Data(contentsOf: url),
      let decoded = try? JSONDecoder().decode([Entry].self, from: data)
    else { return [] }

    // A chart that fails its checks is dropped rather than offered: decoding doesn't validate.
    return decoded.filter { (try? $0.chart.validate()) != nil }
  }()

  /// The chart a design starts from: seed stitch, which lies flat and suits any fixed piece, or for a
  /// growing one the first growing entry (the triangle shawl's wedge). Nil only if the library didn't load.
  public static func starter(for growth: Growth) -> Chart<Stitch>? {
    switch growth {
    case .fixed: .seed
    case .growing: entries.first { $0.growth == .growing }?.chart
    }
  }
}
