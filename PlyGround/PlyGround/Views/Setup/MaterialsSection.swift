//
//  MaterialsSection.swift
//  PlyGround
//
//  Created by Randy Conant on 12/13/26.
//
// Yarn and gauge: the same for every template, so hand-written, not a spec form. From M1's form.
import PlyCore
import SwiftUI

struct MaterialsSection: View {
  let editor: SetupEditor
  let units: Units
  let focus: FocusState<SetupField?>.Binding

  @Environment(\.undoManager) private var undo

  var body: some View {
    Section("Yarn") {
      Picker("Weight", selection: editor.weight(undo: undo)) {
        ForEach(YarnWeight.allCases, id: \.self) { Text($0.name) }
      }
      LabeledContent("Needles", value: needleHint(editor.draft.materials.yarn.weight))
      NumberRow(
        title: "Per skein",
        unit: units.yarnLabel,
        field: .skein,
        value: editor.material(
          \.yarn.metersPerSkein,
          show: units.showYarn,
          store: units.storeYarn,
        ),
        focus: focus,
        editor: editor,
      )
    }

    Section("Gauge per \(units.gaugeSpan)") {
      NumberRow(
        title: "Stitches",
        unit: "sts",
        field: .stitches,
        value: editor.material(
          \.gauge.stitchesPer10cm,
          show: units.showGauge,
          store: units.storeGauge,
        ),
        focus: focus,
        editor: editor,
      )
      NumberRow(
        title: "Rows",
        unit: "rows",
        field: .rows,
        value: editor.material(
          \.gauge.rowsPer10cm,
          show: units.showGauge,
          store: units.storeGauge,
        ),
        focus: focus,
        editor: editor,
      )
    }
  }

  /// "4.5–5.5 mm": the needle sizes the yarn's label usually suggests.
  private func needleHint(_ weight: YarnWeight) -> String {
    let range = weight.needlesMm
    return "\(range.lowerBound.formatted())–\(range.upperBound.formatted()) mm"
  }
}

/// @FocusState must live in a view, so the preview wraps the section in one.
fileprivate struct Preview: View {
  @FocusState private var focus: SetupField?
  @State private var editor = SetupEditor(document: KnitDocument())

  var body: some View {
    Form { MaterialsSection(editor: editor, units: .metric, focus: $focus) }
      .formStyle(.grouped)
      .frame(width: 320)
  }
}

#Preview { Preview() }
