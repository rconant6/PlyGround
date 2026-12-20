//
//  SwatchEngine.swift
//  PlyKit
//
//  Created by Randy Conant on 12/18/26.
//

import Metal
import PlyCore

/// What the Yarn window renders with.
public enum SwatchEngine: String, CaseIterable, Sendable, Identifiable {
  case cpu, gpu, gpuRayTracing

  public var id: Self { self }
  public var label: String {
    switch self {
    case .cpu: "CPU"
    case .gpu: "GPU"
    case .gpuRayTracing: "GPU ray tracing"
    }
  }
  /// Builds the yarn's scene off the caller's actor, and the engine's renderer for it.
  public func makeRenderer(yarn: YarnStructure, color: YarnColor, width: Int, height: Int)
    async throws(TraceError) -> any SwatchRendering
  {
    switch self {
    case .cpu: await SwatchRenderer.make(yarn: yarn, color: color, width: width, height: height)
    case .gpu:
      try await GPUSwatchRenderer.make(
        yarn: yarn,
        color: color,
        width: width,
        height: height,
        traversal: .bvh,
      )
    case .gpuRayTracing:
      try await GPUSwatchRenderer.make(
        yarn: yarn,
        color: color,
        width: width,
        height: height,
        traversal: .rayTracing,
      )
    }
  }

  /// The default for this Mac: provisional until the bench has run on both machines.
  public static func preferred(for device: MTLDevice?) -> SwatchEngine {
    guard let d = device else { return .cpu }
    if d.supportsFamily(.apple9) { return .gpuRayTracing } else { return .gpu }
  }
}

/// A swatch renderer the app can drive a pass at a time, whatever it runs on.
public protocol SwatchRendering: Sendable {
  var width: Int { get }
  var height: Int { get }
  func render(pass n: Int, onto film: consuming Film) async throws(TraceError) -> Film
}
