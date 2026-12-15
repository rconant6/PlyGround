//
//  YarnColor+Color.swift
//  PlyGround
//
//  Created by Randy Conant on 12/14/26.
//

import PlyCore
import SwiftUI

extension YarnColor {
  /// The yarn as a SwiftUI color, in sRGB.
  var color: Color { Color(.sRGB, red: red, green: green, blue: blue) }

  /// What reads on top of this yarn: black on light yarn, white on dark. Luma by Rec. 601 weights,
  /// 0.299 r + 0.587 g + 0.114 b; above 0.55 counts as light.
  var ink: Color { 0.299 * red + 0.587 * green + 0.114 * blue > 0.55 ? .black : .white }

  /// The same yarn, same name, in a new color, resolved to sRGB in `environment`. YarnColor's init clamps.
  func recolored(_ new: Color, in environment: EnvironmentValues) -> YarnColor {
    let r = new.resolve(in: environment)
    return YarnColor(name: name, red: Double(r.red), green: Double(r.green), blue: Double(r.blue))
  }
}
