//
//  InstructionSize.swift
//  PlyGround
//
//  Created by Randy Conant on 12/24/26.
//

import SwiftUI

/// How large the Knit tab writes the row's instruction: read from a lap or a table, not from a desk.
/// Saved by raw value, so renaming a case resets the choice.
enum InstructionSize: String, CaseIterable, Sendable {
  case regular, large, extraLarge

  var name: String {
    return switch self {
    case .regular: "Regular"
    case .large: "Large"
    case .extraLarge: "Extra large"
    }
  }

  /// The instruction's text style: these scale with the system's text size.
  var font: Font {
    return switch self {
    case .regular: .title2
    case .large: .title
    case .extraLarge: .largeTitle
    }
  }
}
