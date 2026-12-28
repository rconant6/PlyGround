//
//  KnitMenuItems.swift
//  PlyGround
//
//  Created by Randy Conant on 12/25/26.
//

import PlyCore
import SwiftUI

/// The Knit menu: count rows and start over, for the front window. Greyed out unless its Knit tab is showing.
struct KnitMenuItems: View {
  let progress: ProgressStore  // passed in: a menu has no window's environment
  @FocusedValue(\.window) private var window  // WindowModel?

  var body: some View {
    Group {
      Button("Next Row") { step(1) }
        .keyboardShortcut(.rightArrow, modifiers: [.command, .option])
        .disabled(isDone)
      Button("Back a Row") { step(-1) }
        .keyboardShortcut(.leftArrow, modifiers: [.command, .option])
        .disabled(isAtStart)

      Divider()

      Button("Start Over…") {
        window?.confirmRestart = true
      }
      .disabled(isAtStart)
    }
  }

  /// The front window's guide, or nil unless its Knit tab is showing a design that can be knit.
  private var guide: KnitGuide? {
    if window?.center != .knit { return nil }
    return window?.document.derived.guide
  }
  /// Where the knitter is in it.
  private var at: KnitProgress? {
    guard let window, let guide else { return nil }
    return progress.progress(for: window.document.design.id).clamped(to: guide)
  }
  private var isDone: Bool {
    return if let g = guide, let progress = at {
      progress.isFinished(in: g)
    } else {
      true
    }
  }
  private var isAtStart: Bool {
    if let a = at { return a.row == 1 } else { return true }
  }

  private func step(_ delta: Int) {
    if let window { progress.step(delta, through: window.document) }
  }
}
