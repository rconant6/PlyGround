//
//  PatternWriter+Color.swift
//  PlyKit
//
//  Created by Randy Conant on 12/14/26.
//

extension PatternWriter {
  /// A color's letter: 0 → "A", 1 → "B" … 7 → "H". Letters rather than MC/CC1 (to confirm).
  public static func letter(_ color: Int) -> String {
    switch color {
    case 0: "A"
    case 1: "B"
    case 2: "C"
    case 3: "D"
    case 4: "E"
    case 5: "F"
    case 6: "G"
    case 7: "H"
    default: ""
    }
  }

  /// The pattern's first line when the chart uses any color but A: A, then each color the chart uses, with
  /// its name. "Colors: A Natural (main), B Navy." Empty when the chart is all A.
  public static func colorKey(_ colors: [YarnColor], used: [Int]) -> [String] {
    guard used.contains(where: { $0 != 0 }) else { return [] }
    let shown = Set([0] + used).sorted().filter { $0 < colors.count }
    let parts = shown.map { i in
      let name = colors[i].name.isEmpty ? "" : " " + colors[i].name
      return letter(i) + name + (i == 0 ? " (main)" : "")
    }

    return ["Colors: " + parts.joined(separator: ", ") + "."]
  }
}
