// SetupForm: yarn, gauge, size and border. Step A5.
//
// Every value is edited on `draft` (a copy of the spec) and committed through
// KnitDocument.edit, so each finished edit is one undo step and a bad value never lands.
// Numbers are shown and typed in the chosen Units; PlyCore converts them back to cm,
// per-10 cm gauge and meters before they're stored.
import PlyCore
import SwiftUI

struct SetupForm: View {
  @Bindable var document: KnitDocument
  let units: Units
  @Environment(\.undoManager) private var undo
  /// Edits in progress; committed on Return, on leaving a field, or right away for pickers and steppers.
  @State private var draft: ScarfSpec
  @FocusState private var focus: Field?
  /// The field whose last commit was refused, and why (shown under that field).
  @State private var rejected: (field: Field, message: String)?

  /// The typed number fields. Each one names the undo step it makes.
  private enum Field: Hashable {
    case width, length, stitches, rows, skein

    var actionName: String {
      switch self {
      case .width: "Change Width"
      case .length: "Change Length"
      case .stitches: "Change Stitch Gauge"
      case .rows: "Change Row Gauge"
      case .skein: "Change Skein Length"
      }
    }
  }

  /// Up to 2 decimals: enough for a gauge like 17.5 or a width of 7.87 in, without
  /// showing conversion noise such as 7.874015748.
  private static let numberFormat = FloatingPointFormatStyle<Double>.number.precision(.fractionLength(0...2))

  init(document: KnitDocument, units: Units) {
    self.document = document
    self.units = units
    _draft = State(initialValue: document.design.spec)
  }

  var body: some View {
    Form {
      Section("Yarn") {
        Picker("Weight", selection: weightBinding) {
          ForEach(YarnWeight.allCases, id: \.self) { Text($0.name) }
        }
        LabeledContent("Needles", value: needleHint(draft.yarn.weight))
        numberField(
          "Per skein", unit: units.yarnLabel, field: .skein,
          value: binding(\.yarn.metersPerSkein, show: units.showYarn, store: units.storeYarn))
      }

      Section("Gauge per \(units.gaugeSpan)") {
        numberField(
          "Stitches", unit: "sts", field: .stitches,
          value: binding(\.gauge.stitchesPer10cm, show: units.showGauge, store: units.storeGauge))
        numberField(
          "Rows", unit: "rows", field: .rows,
          value: binding(\.gauge.rowsPer10cm, show: units.showGauge, store: units.storeGauge))
      }

      Section("Size") {
        numberField(
          "Width", unit: units.lengthLabel, field: .width,
          value: binding(\.widthCm, show: units.show, store: units.store))
        numberField(
          "Length", unit: units.lengthLabel, field: .length,
          value: binding(\.lengthCm, show: units.show, store: units.store))
      }

      // Garter (knit every row) lies flat, so it frames the body and stops the edges curling.
      Section("Border") {
        Stepper(
          "Edge stitches: \(draft.edgeStitches)",
          value: stepBinding(\.edgeStitches, "Change Edge Stitches"),
          in: ScarfSpec.okEdgeStitches)
        // One garter ridge is 2 rows: the bump you count on the fabric.
        Stepper(
          "End ridges: \(draft.borderRidges)",
          value: stepBinding(\.borderRidges, "Change Border Ridges"),
          in: ScarfSpec.okBorderRidges)
      }
    }
    .formStyle(.grouped)
    // Leaving a field commits it, the same as Return.
    .onChange(of: focus) { left, _ in
      if let left { commit(left) }
    }
    // Undo, redo and opening a file change the spec underneath us: show what's stored.
    .onChange(of: document.design.spec) { _, stored in
      draft = stored
    }
  }

  // MARK: rows

  /// A labeled number box with its unit, and the refusal message under it if there is one.
  private func numberField(
    _ title: String, unit: String, field: Field, value: Binding<Double>
  ) -> some View {
    VStack(alignment: .leading, spacing: 2) {
      LabeledContent(title) {
        HStack(spacing: 4) {
          TextField(title, value: value, format: Self.numberFormat)
            .labelsHidden()
            .multilineTextAlignment(.trailing)
            .frame(maxWidth: 90)
            .focused($focus, equals: field)
            .onSubmit { commit(field) }
          Text(unit).foregroundStyle(.secondary)
        }
      }
      if let rejected, rejected.field == field {
        Text(rejected.message)
          .font(.caption)
          .foregroundStyle(.red)
      }
    }
  }

  /// "4.5–5.5 mm": the needle sizes the yarn's label usually suggests.
  private func needleHint(_ weight: YarnWeight) -> String {
    let range = weight.needlesMm
    return "\(range.lowerBound.formatted())–\(range.upperBound.formatted()) mm"
  }

  // MARK: bindings

  /// A stored value shown in the current units. Writing only changes the draft;
  /// the commit happens on Return or when the field loses focus.
  private func binding(
    _ key: WritableKeyPath<ScarfSpec, Double> & Sendable,
    show: @escaping @Sendable (Double) -> Double,
    store: @escaping @Sendable (Double) -> Double
  ) -> Binding<Double> {
    Binding(
      get: { show(draft[keyPath: key]) },
      set: { draft[keyPath: key] = store($0) }
    )
  }

  /// A stepper commits every step: each click is its own undo step.
  private func stepBinding(
    _ key: WritableKeyPath<ScarfSpec, Int> & Sendable, _ actionName: String
  ) -> Binding<Int> {
    Binding(
      get: { draft[keyPath: key] },
      set: {
        draft[keyPath: key] = $0
        commit(actionName)
      }
    )
  }

  /// Picking a weight also resets the gauge to that weight's typical one, so the scarf
  /// re-sizes on the spot. One undo step puts both back.
  private var weightBinding: Binding<YarnWeight> {
    Binding(
      get: { draft.yarn.weight },
      set: { weight in
        draft.yarn.weight = weight
        draft.gauge = weight.typicalGauge
        commit("Change Yarn")
      }
    )
  }

  // MARK: commit

  private func commit(_ field: Field) {
    commit(field.actionName, from: field)
  }

  /// Validates inside the edit, so a bad value is refused before anything changes.
  /// On a refusal the draft goes back to what's stored, and the message shows under the field.
  private func commit(_ actionName: String, from field: Field? = nil) {
    do {
      try document.edit(actionName, undo: undo) { design throws(DesignError) in
        try draft.validate()
        design.spec = draft
      }
      if rejected?.field == field { rejected = nil }
    } catch {
      draft = document.design.spec
      if let field {
        rejected = (field, error.errorDescription ?? "That value can't be used.")
      }
    }
  }
}

#Preview {
  SetupForm(document: KnitDocument(), units: .metric)
    .frame(width: 320, height: 600)
}
