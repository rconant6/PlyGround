// Setting: every saved preference's key and standard value, and reading it outside a view.
import Foundation
import PlyCore
import SwiftUI
import Testing

@testable import PlyGround

@MainActor
@Suite("Settings") struct SettingTests {
  /// A UserDefaults of the test's own, emptied afterwards: the Mac's real settings are never touched.
  private func withDefaults(_ body: (UserDefaults) throws -> Void) throws {
    let name = "PlyGroundTests-\(UUID().uuidString)"
    let defaults = try #require(UserDefaults(suiteName: name))
    defer { defaults.removePersistentDomain(forName: name) }
    try body(defaults)
  }

  @Test func theKeysNeverChange() {
    // A renamed key loses the choice saved under the old one. The first two were in use before Setting.
    #expect(Setting.units.key == "units")
    #expect(Setting.paintWithFinger.key == "paintWithFinger")
    #expect(Setting.keepAwake.key == "keepAwake")
    #expect(Setting.chartZoom.key == "chartZoom")
    #expect(Setting.instructionSize.key == "instructionSize")
    #expect(Setting.newTemplate.key == "newTemplate")
    #expect(Setting.newWeight.key == "newWeight")
  }

  @Test func theStandardsAreTheAppAsItWas() {
    // Someone who never opens Settings sees no change.
    #expect(Setting.units.standard == .metric)
    #expect(Setting.paintWithFinger.standard == false)
    #expect(Setting.keepAwake.standard == true)
    #expect(Setting.chartZoom.standard == 1)
    #expect(Setting.instructionSize.standard == .regular)
    #expect(Setting.newTemplate.standard == .scarf)
    #expect(Setting.newWeight.standard == .worsted)
  }

  @Test func aMissingValueIsTheStandard() throws {
    try withDefaults { d in
      #expect(Setting.newTemplate.value(in: d) == .scarf)
      #expect(Setting.newWeight.value(in: d) == .worsted)
      #expect(Setting.chartZoom.value(in: d) == 1)  // not 0, which double(forKey:) gives
    }
  }

  @Test func aSavedValueIsRead() throws {
    try withDefaults { d in
      d.set("imperial", forKey: "units")
      d.set("shawl", forKey: "newTemplate")
      d.set("superBulky", forKey: "newWeight")
      d.set(1.5, forKey: "chartZoom")
      #expect(Setting.units.value(in: d) == .imperial)
      #expect(Setting.newTemplate.value(in: d) == .shawl)
      #expect(Setting.newWeight.value(in: d) == .superBulky)
      #expect(Setting.chartZoom.value(in: d) == 1.5)
    }
  }

  @Test func anUnknownValueIsTheStandard() throws {
    // A template a newer version added, or a damaged value.
    try withDefaults { d in
      d.set("sock", forKey: "newTemplate")
      d.set("big", forKey: "chartZoom")
      #expect(Setting.newTemplate.value(in: d) == .scarf)
      #expect(Setting.chartZoom.value(in: d) == 1)
    }
  }

  @Test func theInstructionSizes() {
    #expect(InstructionSize.allCases.map(\.rawValue) == ["regular", "large", "extraLarge"])  // saved by these
    #expect(InstructionSize.allCases.map(\.name) == ["Regular", "Large", "Extra large"])
    #expect(InstructionSize.regular.font == .title2)  // the size before there was a setting
    #expect(Set(InstructionSize.allCases.map(\.font)).count == 3)
  }
}
