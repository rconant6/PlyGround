//
//  Design+Colors.swift
//  PlyKit
//
//  Created by Randy Conant on 12/14/26.
//

extension Design {
  /// Appends the first suggested color the palette doesn't have yet, or the second one (Navy) when it
  /// has them all. Throws .invalidColor when the palette is full (Materials.okColors).
  public mutating func addColor() throws(DesignError) {
    guard materials.colors.count < Materials.okColors.upperBound else { throw .invalidColor }
    materials.colors.append(
      YarnColor.suggested.first { !materials.colors.contains($0) } ?? YarnColor.suggested[1]
    )
  }

  /// Removes color i. Its cells go to A; higher colors shift down one. Throws .invalidColor for the last
  /// color left or an index outside the palette. Removing A makes B the new A.
  public mutating func removeColor(at i: Int) throws(DesignError) {
    guard materials.colors.indices.contains(i),
      materials.colors.count > 1
    else { throw .invalidColor }

    materials.colors.remove(at: i)

    chart = chart.map { cell in
      var c = cell
      c.color = c.color == i ? 0 : (c.color > i ? c.color - 1 : c.color)
      return c
    }
  }
}
