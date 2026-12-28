//
//  ColorsSection.swift
//  PlyGround
//
//  Created by Randy Conant on 12/14/26.
//

import PlyCore
import SwiftUI

/// The design's palette in the setup form. Edits go straight into the document, coalesced,
/// so a drag in the color panel or a typed name is one undo step.
struct ColorsSection: View {
  let document: KnitDocument

  @Environment(\.undoManager) private var undo
  @Environment(\.self) private var environment  // to resolve a picked Color to sRGB

  private var colors: [YarnColor] { document.design.materials.colors }

  var body: some View {
    Section {
      ForEach(colors.indices, id: \.self) { i in
        HStack {
          Text(PatternWriter.letter(i)).monospaced()
          ColorPicker(
            "Color \(PatternWriter.letter(i))",
            selection: colorBinding(i),
            supportsOpacity: false,
          )
          .labelsHidden()
          TextField("Name", text: nameBinding(i))
          Button("Remove", systemImage: "minus.circle") {
            try? document.edit("Remove Color", undo: undo) { design throws(DesignError) in
              try design.removeColor(at: i)
            }
          }
          .labelStyle(.iconOnly).buttonStyle(.borderless)
          .disabled(colors.count == 1)
        }
      }
      Button("Add Color") {
        try? document.edit("Add Color", undo: undo) { d throws(DesignError) in try d.addColor() }
      }
      .disabled(colors.count == Materials.okColors.upperBound)
    } header: {
      Text("Colors")
    } footer: {
      Text("A is the main color: cast-on, borders, brim and crown.")
    }
  }

  /// Color i for its picker. Clear when i has just been removed.
  private func colorBinding(_ i: Int) -> Binding<Color> {
    Binding(
      get: { i < colors.count ? colors[i].color : .clear },
      set: { new in change("Change Color", i) { $0 = $0.recolored(new, in: environment) } },
    )
  }

  /// Color i's name for its text field.
  private func nameBinding(_ i: Int) -> Binding<String> {
    Binding(
      get: { i < colors.count ? colors[i].name : "" },
      set: { new in change("Rename Color", i) { $0.name = new } },
    )
  }

  /// One coalescing edit of color i. Does nothing if i is no longer in the palette (a row mid-removal).
  private func change(_ actionName: String, _ i: Int, _ body: (inout YarnColor) -> Void) {
    try? document.edit(actionName, undo: undo, coalescing: true) { design in
      guard design.materials.colors.indices.contains(i) else { return }
      body(&design.materials.colors[i])
    }
  }
}
