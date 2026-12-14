//
//  FabricPane.swift
//  PlyGround
//
//  Created by Randy Conant on 12/14/26.
//

import PlyCore
import PlyRender
import SwiftUI
import simd

#if canImport(UIKit)
  import UIKit
  typealias PlatformColor = UIColor
#elseif canImport(AppKit)
  import AppKit
  typealias PlatformColor = NSColor
#endif

/// The center pane in fabric mode: the piece as fabric with its yarn color, or why it can't be sized.
struct FabricPane: View {
  let derived: Derived
  @State private var yarn = Color(red: 0.92, green: 0.88, blue: 0.80)  // undyed wool cream

  var body: some View {
    switch derived.plan {
    case .failure(let error):
      ContentUnavailableView(
        "Can't size this",
        systemImage: "exclamationmark.triangle",
        description: Text(error.errorDescription ?? ""),
      )
    case .success:
      if let fabric = derived.fabric {
        FabricView(fabric: fabric, palette: Palette(yarn: yarn.srgb))
          .overlay(alignment: .bottomLeading) {
            HStack {
              ColorPicker("Yarn", selection: $yarn, supportsOpacity: false)
              Text("Drag to move · pinch to zoom · double-click to fit").foregroundStyle(.secondary)
            }
            .padding(8)
            .background(.regularMaterial, in: .rect(cornerRadius: 8))
            .padding()
          }
      } else {
        // derive builds a fabric whenever the plan succeeds, so this shouldn't show
        ContentUnavailableView("Nothing to draw", systemImage: "square.dashed")
      }
    }
  }
}

// #Preview { KnitDocument().derived }

extension Color {
  fileprivate var srgb: SIMD4<Float> {
    var r: CGFloat = 0
    var g: CGFloat = 0
    var b: CGFloat = 0
    var a: CGFloat = 0

    let platformColor = PlatformColor(self)

    #if canImport(AppKit)
      // NSColor requires explicit conversion to the sRGB color space
      // before calling getRed(_:green:blue:alpha:), otherwise it crashes on non-RGB colors (like white/gray)
      guard let srgbColor = platformColor.usingColorSpace(.sRGB) else {
        return SIMD4<Float>(0, 0, 0, 1)  // opaque, as Palette expects
      }
      srgbColor.getRed(&r, green: &g, blue: &b, alpha: &a)
    #else
      // UIColor automatically converts to sRGB (or extended sRGB) when extracting RGBA
      platformColor.getRed(&r, green: &g, blue: &b, alpha: &a)
    #endif

    return SIMD4<Float>(Float(r), Float(g), Float(b), Float(a))
  }
}
