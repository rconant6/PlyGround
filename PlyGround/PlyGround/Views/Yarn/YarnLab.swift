//
//  YarnLab.swift
//  PlyGround
//
//  Created by Randy Conant on 12/15/26.
//

import PlyCore
import SwiftUI

/// The Yarn window: the yarn's build on the left, its swatch card filling in on the right.
struct YarnLab: View {
  @State private var preview = YarnPreview()
  @Environment(\.self) private var environment  // to resolve a picked Color (YarnColor+Color)

  var body: some View {
    HStack(spacing: 0) {
      Form {
        Picker("Weight", selection: $preview.weight) {
          ForEach(YarnWeight.allCases, id: \.self) { Text($0.name) }
        }
        Picker("Fiber", selection: $preview.fiber) {
          ForEach(Fiber.allCases, id: \.self) { Text($0.name) }
        }
        Stepper(
          "Plies \(preview.yarn.plies)",
          value: $preview.yarn.plies,
          in: YarnStructure.okPlies,
        )
        Picker("Plied", selection: $preview.yarn.plyTwist) {
          Text("S").tag(Twist.s)
          Text("Z").tag(Twist.z)
        }
        .pickerStyle(.segmented)
        // Each step of a drag restarts the render; the first passes are quick, so it keeps up.
        Slider(value: $preview.yarn.twistPerCm, in: 0.2...3) { Text("Twist") }
        Text(
          "\(preview.yarn.twistPerCm, format: .number.precision(.fractionLength(2))) turns per cm"
        )
        .font(.caption)
        .foregroundStyle(.secondary)
        ColorPicker(
          "Color",
          selection: Binding(
            get: { preview.color.color },
            set: { preview.color = preview.color.recolored($0, in: environment) },
          ),
          supportsOpacity: false,
        )
      }
      .formStyle(.grouped)
      .frame(width: 280)

      VStack {
        if let image = preview.image {
          Image(decorative: image, scale: 1)
            .resizable()
            .aspectRatio(contentMode: .fit)
        } else {
          ProgressView("Spinning the yarn…")  // building the fibers and the BVH takes a moment
        }
        Text(
          preview.passes < YarnPreview.targetPasses
            ? "Pass \(preview.passes) of \(YarnPreview.targetPasses)" : "Done"
        )
        .font(.caption)
        .foregroundStyle(.secondary)
      }
      .padding()
    }
    .task { preview.restart() }  // the first render
    .onDisappear { preview.stop() }
  }
}
