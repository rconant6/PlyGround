//
//  Setting.swift
//  PlyGround
//
//  Created by Randy Conant on 12/24/26.
//

import Foundation
import PlyCore
import SwiftUI

/// One saved preference: its key in UserDefaults and what it is until she changes it. Declared once, so
/// two views can't disagree about a key or a default.
nonisolated struct Setting<Value: Sendable>: Sendable {
  let key: String
  let standard: Value
}

nonisolated extension Setting where Value == Units {
  /// What lengths, gauge and yarn are shown in, everywhere.
  static let units = Setting<Units>(key: "units", standard: .metric)
}
nonisolated extension Setting where Value == Bool {
  /// Whether a finger paints the chart instead of scrolling it. iPad only.
  static let paintWithFinger = Setting<Bool>(key: "paintWithFinger", standard: false)

  /// Whether the Knit tab keeps the screen on. iPad only.
  static let keepAwake = Setting<Bool>(key: "keepAwake", standard: true)

}
nonisolated extension Setting where Value == Double {
  /// The chart's zoom in a new window, and what Default Size goes back to.
  static let chartZoom = Setting<Double>(
    key: "chartZoom",
    standard: 1.0,  // 1 = 24-point cells
  )

}
nonisolated extension Setting where Value == InstructionSize {
  /// How large the Knit tab writes the row's instruction.
  static let instructionSize = Setting<InstructionSize>(key: "instructionSize", standard: .regular)

}
nonisolated extension Setting where Value == Template.Kind {
  /// The template a new design starts from.
  static let newTemplate = Setting<Template.Kind>(key: "newTemplate", standard: .scarf)

}
nonisolated extension Setting where Value == YarnWeight {
  /// The yarn weight a new design starts with.
  static let newWeight = Setting<YarnWeight>(key: "newWeight", standard: .worsted)

}

// Reading outside a view (makeDocument, ContentView's init). A missing or unknown value gives the standard.
extension Setting where Value: RawRepresentable, Value.RawValue == String {
  func value(in defaults: UserDefaults = .standard) -> Value {
    guard let val = defaults.string(forKey: self.key) else { return self.standard }
    return Value(rawValue: val) ?? self.standard
  }
}
extension Setting where Value == Double {
  func value(in defaults: UserDefaults = .standard) -> Double {
    defaults.object(forKey: self.key) as? Double ?? self.standard
  }
}

// Reading and writing in a view: @AppStorage(.units) private var units
extension AppStorage where Value: RawRepresentable & Sendable, Value.RawValue == String {
  init(_ setting: Setting<Value>) {
    self.init(wrappedValue: setting.standard, setting.key)
  }
}
extension AppStorage where Value == Bool {
  init(_ setting: Setting<Bool>) {
    self.init(wrappedValue: setting.standard, setting.key)
  }
}
extension AppStorage where Value == Double {
  init(_ setting: Setting<Double>) {
    self.init(wrappedValue: setting.standard, setting.key)
  }
}
