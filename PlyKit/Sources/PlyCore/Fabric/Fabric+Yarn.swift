//
//  Fabric+Yarn.swift
//  PlyKit
//
//  Created by Randy Conant on 12/14/26.
//

extension Fabric {
  /// The yarn each palette color takes, in palette order: one YarnUse per color, a zero one for a color the
  /// piece doesn't use. In a row worked in more than one color, each of them is carried behind the row's
  /// stitches that aren't its own; a row in one color carries nothing.
  public func yarn(materials: Materials) -> [YarnUse] {
    let n = materials.colors.count
    var worked = [Int](repeating: 0, count: n)
    var carried = worked

    for row in rows {
      var inRow = [Int](repeating: 0, count: n)
      for s in row where s.color < n {
        inRow[s.color] += 1
      }
      let used = (0..<n).filter { inRow[$0] > 0 }
      for c in used {
        worked[c] += inRow[c]
        if used.count > 1 {
          carried[c] += row.count - inRow[c]
        }
      }
    }
    return (0..<n).map {
      YarnUse(stitches: worked[$0], carried: carried[$0], materials: materials)
    }
  }
}
