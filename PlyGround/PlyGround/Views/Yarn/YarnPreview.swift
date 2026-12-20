//
//  YarnPreview.swift
//  PlyGround
//
//  Created by Randy Conant on 12/15/26.
//

import CoreGraphics
import Metal
import PlyCore
import PlyYarn
import SwiftUI

/// The Yarn window's state, and its render loop. Not part of any design: nothing here is saved.
@Observable final class YarnPreview {
  var weight: YarnWeight = .worsted { didSet { yarn = .standard(weight, fiber: fiber) } }
  var fiber: Fiber = .wool { didSet { yarn = .standard(weight, fiber: fiber) } }
  var yarn: YarnStructure = .standard(.worsted) { didSet { restart() } }
  var color: YarnColor = .natural { didSet { restart() } }
  /// What renders the swatch. Defaults to what this Mac's GPU does fastest; changing it starts over.
  var engine: SwatchEngine = .preferred(for: MTLCreateSystemDefaultDevice()) { didSet { restart() } }

  private(set) var image: CGImage?
  private(set) var passes = 0
  /// Why the render fell back to the CPU, or stopped; nil when nothing went wrong.
  private(set) var engineNote: String?
  /// The latest pass's time, in milliseconds.
  private(set) var msPerPass: Double?

  static let targetPasses = 64
  static let width = 800, height = 400

  @ObservationIgnored private var task: Task<Void, Never>?

  /// Cancels any render, and starts the swatch over from the current yarn.
  func restart() {
    task?.cancel()  // the old yarn's render stops before the new one starts
    passes = 0
    msPerPass = nil
    let (yarn, color, engine) = (self.yarn, self.color, self.engine)  // copies: the task never reads self's settings
    task = Task {
      // The chosen engine, or the CPU (which can't fail) with the reason shown.
      let renderer: any SwatchRendering
      do {
        renderer = try await engine.makeRenderer(
          yarn: yarn,
          color: color,
          width: Self.width,
          height: Self.height,
        )
        engineNote = nil
      } catch {
        if Task.isCancelled { return }
        engineNote = "\(engine.label) unavailable (\(error)): using the CPU"
        renderer = await SwatchRenderer.make(
          yarn: yarn,
          color: color,
          width: Self.width,
          height: Self.height,
        )
      }
      var film = Film(width: Self.width, height: Self.height)

      for n in 0..<Self.targetPasses {
        if Task.isCancelled { return }
        let start = ContinuousClock.now
        do {
          film = try await renderer.render(pass: n, onto: film)
        } catch {
          // The loop stops on the image it has.
          if !Task.isCancelled { engineNote = "\(engine.label) stopped: \(error)" }
          return
        }
        let elapsed = ContinuousClock.now - start
        if Task.isCancelled { return }  // a stale pass never replaces a newer image
        image = film.cgImage()
        passes = film.passes
        msPerPass = Double(elapsed.components.seconds) * 1e3 + Double(elapsed.components.attoseconds) * 1e-15
      }
    }
  }

  func stop() {
    task?.cancel()
  }
}
