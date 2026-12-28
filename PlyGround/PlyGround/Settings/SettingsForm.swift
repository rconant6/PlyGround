//
//  SettingsForm.swift
//  PlyGround
//
//  Created by Randy Conant on 12/27/26.
//

import PlyCore
import SwiftUI

/// The settings page: a window on the Mac, a sheet on the iPad. Each choice is saved as it's made.
struct SettingsForm: View {
  @AppStorage(.units) private var units: Units
  @AppStorage(.newTemplate) private var newTemplate: Template.Kind
  @AppStorage(.newWeight) private var newWeight: YarnWeight
  @AppStorage(.chartZoom) private var chartZoom: Double
  @AppStorage(.paintWithFinger) private var paintWithFinger: Bool
  @AppStorage(.keepAwake) private var keepAwake: Bool
  @AppStorage(.instructionSize) private var instSize: InstructionSize

  /// The default chart sizes on offer: 18 to 48 points a cell (a look).
  static let zooms: [Double] = [0.75, 1, 1.5, 2]

  var body: some View {
    Form {
      Section("General") {
        Picker("Units", selection: $units) {
          ForEach(Units.allCases, id: \.self) { Text($0.lengthLabel) }
        }
      }
      Section("New designs") {
        Picker("Template", selection: $newTemplate) {
          ForEach(Template.Kind.allCases, id: \.self) { Text($0.name) }
        }
        Picker("Yarn weight", selection: $newWeight) {
          ForEach(YarnWeight.allCases, id: \.self) { Text($0.name) }
        }
      }
      Section("Chart") {
        Picker("Default size", selection: $chartZoom) {
          ForEach(Self.zooms, id: \.self) { Text($0, format: .percent) }
        }
        #if os(iOS)
          Toggle("Paint with finger", isOn: $paintWithFinger)
        #endif
      }
      Section("Knitting") {
        Picker("Instruction text", selection: $instSize) {
          ForEach(InstructionSize.allCases, id: \.self) { Text($0.name) }
        }
        #if os(iOS)
          Toggle("Keep the screen on", isOn: $keepAwake)
        #endif
      }
    }
    .formStyle(.grouped)
  }
}
