//
//  NumberRow.swift
//  PlyGround
//
//  Created by Randy Conant on 12/13/26.
//
import PlyCore
import SwiftUI

/// A labelled number box with its unit, and the refusal message under it. Commits on Return here, and when
/// focus leaves, in SetupForm.
struct NumberRow: View {
  let title: String
  let unit: String
  let field: SetupField
  let value: Binding<Double>
  let focus: FocusState<SetupField?>.Binding
  let editor: SetupEditor

  @Environment(\.undoManager) private var undo

  /// Up to 2 decimals, and none for a whole number.
  static let format = FloatingPointFormatStyle<Double>.number.precision(.fractionLength(0...2))
  var body: some View {
    VStack(alignment: .leading, spacing: 2) {
      LabeledContent(title) {
        HStack(spacing: 4) {
          TextField(title, value: value, format: Self.format)
            .labelsHidden()
            .multilineTextAlignment(.trailing)
            .frame(maxWidth: 90)
            .focused(focus, equals: field)
            .onSubmit { editor.commit(field, undo: undo) }
            #if os(iOS)
              .keyboardType(.decimalPad)  // digits and a decimal point, no letters
            #endif
          Text(unit).foregroundStyle(.secondary)
        }
      }
      if let message = editor.message(for: field) {
        Text(message)
          .font(.caption)
          .foregroundStyle(.red)
      }
    }
  }
}
