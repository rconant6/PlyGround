//
//  SwatchRenderer.swift
//  PlyKit
//
//  Created by Randy Conant on 12/15/26.
//

import Foundation
import PlyCore

/// The public entry point: a yarn's swatch card, built once, then rendered a pass at a time.
public struct SwatchRenderer: SwatchRendering {
  public let width: Int
  public let height: Int
  let scene: YarnScene
  let camera: SwatchCamera
  let seed: UInt64

  /// The swatch card: a 60 mm strand in the fiber's standard look. Builds the fibers and the BVH (slow:
  /// call `make` from the app).
  public init(yarn: YarnStructure, color: YarnColor, width: Int, height: Int, seed: UInt64 = 1) {
    let look = FiberLook.standard(yarn.fiber)
    let path = StrandPath(radiusMm: Float(yarn.diameterMm) / 2)
    self.init(
      yarn: yarn,
      color: color,
      width: width,
      height: height,
      seed: seed,
      look: look,
      path: path,
      camera: SwatchCamera(width: width, height: height),
    )
  }

  /// The tests' way in: any look, path and camera.
  init(
    yarn: YarnStructure,
    color: YarnColor,
    width: Int,
    height: Int,
    seed: UInt64,
    look: FiberLook,
    path: StrandPath,
    camera: SwatchCamera,
  ) {
    let scene = YarnScene(
      yarn: yarn,
      color: color,
      look: look,
      path: path,
      studio: .standard,
      seed: seed,
    )
    self.width = width
    self.height = height
    self.scene = scene
    self.camera = camera
    self.seed = seed
  }

  /// init, off the caller's actor.
  @concurrent public static func make(
    yarn: YarnStructure,
    color: YarnColor,
    width: Int,
    height: Int,
  ) async -> SwatchRenderer {
    Self.init(yarn: yarn, color: color, width: width, height: height)
  }

  /// One more sample per pixel, in parallel bands. Takes the film and gives it back, so it's never copied.
  @concurrent public func render(pass n: Int, onto film: consuming Film) async -> Film {
    var film = film
    let bandHeight = max(1, height / (ProcessInfo.processInfo.activeProcessorCount * 4))
    let bands = stride(from: 0, to: height, by: bandHeight).map {
      $0..<min($0 + bandHeight, height)
    }
    await withTaskGroup(of: (Range<Int>, [SIMD3<Float>]).self) { group in
      for rows in bands {
        group.addTask {
          (rows, rows.flatMap { y in (0..<width).map { x in sample(x: x, y: y, pass: n) } })
        }
      }
      // Only after every band is started: collecting inside the loop would wait for each band in turn.
      for await (rows, values) in group { film.add(rows: rows, values) }
    }
    film.finishPass()
    return film
  }

  /// One pixel's sample for pass n: the same whatever band or thread computes it.
  func sample(x: Int, y: Int, pass n: Int) -> SIMD3<Float> {
    var rng = PCG32(
      seed: seed ^ (UInt64(n) &* 0x9E37_79B9_7F4A_7C15),
      stream: UInt64(y * width + x),
    )
    let j = rng.float2()
    let c = PathTracer.radiance(camera.ray(Float(x) + j.x, Float(y) + j.y), in: scene, rng: &rng)
    // A NaN or ∞ path counts as black, so one bad path can't spoil a pixel's average.
    return c.x.isFinite && c.y.isFinite && c.z.isFinite ? c : .zero
  }
}
