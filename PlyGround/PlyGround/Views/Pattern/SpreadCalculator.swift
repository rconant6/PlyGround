//
//  SpreadCalculator.swift
//  PlyGround
//
//  Created by Randy Conant on 12/13/26.
//
import PlyCore
import SwiftUI

/// "Decrease 100 to 93 evenly": a tool on its own, not part of the design. Recomputed live,
/// since nothing here is undoable or saved. PlyCore does the spreading and the wording.
struct SpreadCalculator: View {
  @State private var from = 100
  @State private var to = 90
  @State private var construction: Construction = .round

  var body: some View {
    Form {
      Section("Increase or decrease evenly") {
        LabeledContent("From") {
          TextField("From", value: $from, format: .number).labelsHidden()
            .multilineTextAlignment(.trailing).frame(maxWidth: 80)
        }
        LabeledContent("To") {
          TextField("To", value: $to, format: .number).labelsHidden()
            .multilineTextAlignment(.trailing).frame(maxWidth: 80)
        }
        Picker("Worked", selection: $construction) {
          Text("In the round").tag(Construction.round)
          Text("Flat").tag(Construction.flat)
        }
        .pickerStyle(.segmented)
      }
      Section {
        switch result {
        case .success(let words):
          Text(words)
            .font(.body.monospaced())
            .textSelection(.enabled)
        case .failure:
          // Said for this tool: the design-wide message talks about making the piece taller.
          Text(
            "Use counts from 1 to \(EvenSpread.okCount.upperBound). One row can lose at most half its stitches (each k2tog makes 2 into 1) "
              + "and gain at most double (one m1 per stitch)."
          )
          .foregroundStyle(.red)
        }
      }
    }
    .formStyle(.grouped)
    .frame(width: 360)
  }

  /// The spread in words, or why it can't be worked.
  private var result: Result<String, DesignError> {
    Result { () throws(DesignError) in
      try EvenSpread(from: from, to: to, construction: construction)
    }
    .map(PatternWriter.spread)
  }
}

#Preview { SpreadCalculator() }
