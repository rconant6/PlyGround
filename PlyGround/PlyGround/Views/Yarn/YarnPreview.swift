//
//  YarnPreview.swift
//  PlyGround
//
//  Created by Randy Conant on 12/15/26.
//

import CoreGraphics
import PlyCore
import PlyYarn
import SwiftUI

/// The Yarn window's state, and its render loop. Not part of any design: nothing here is saved.
@Observable final class YarnPreview {
  var weight: YarnWeight = .worsted { didSet { yarn = .standard(weight, fiber: fiber) } }
  var fiber: Fiber = .wool { didSet { yarn = .standard(weight, fiber: fiber) } }
  var yarn: YarnStructure = .standard(.worsted) { didSet { restart() } }
  var color: YarnColor = .natural { didSet { restart() } }

  private(set) var image: CGImage?
  private(set) var passes = 0

  static let targetPasses = 64
  static let width = 800, height = 400

  @ObservationIgnored private var task: Task<Void, Never>?

  /// Cancels any render, and starts the swatch over from the current yarn.
  func restart() {
    task?.cancel()  // the old yarn's render stops before the new one starts
    passes = 0
    let (yarn, color) = (self.yarn, self.color)  // copies: the task never reads self's settings
    task = Task {
      let renderer = await SwatchRenderer.make(
        yarn: yarn,
        color: color,
        width: Self.width,
        height: Self.height,
      )
      var film = Film(width: Self.width, height: Self.height)

      for n in 0..<Self.targetPasses {
        if Task.isCancelled { return }
        film = await renderer.render(pass: n, onto: film)
        if Task.isCancelled { return }  // a stale pass never replaces a newer image
        image = film.cgImage()
        passes = film.passes
      }
    }
  }

  func stop() {
    task?.cancel()
  }
}
