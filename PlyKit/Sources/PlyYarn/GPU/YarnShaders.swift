//
//  YarnShaders.swift
//  PlyKit
//
//  Created by Randy Conant on 12/18/26.
//

import Foundation
import Metal

/// The tracer's Metal shaders, copied into the bundle as text and compiled at runtime: `swift build` doesn't
/// compile .metal files.
enum YarnShaders {
  /// The shader files, in the order they're joined: each may use what the ones before it declare.
  /// YarnProbes.metal is the tests', and never joins the app's library.
  static let files = ["YarnMath", "YarnGeometry", "FiberBSDF", "YarnTracer", "YarnTracerRT"]

  /// Every file joined and compiled as one library. Safe math, so NaN and ∞ behave as on the CPU: the kernels
  /// check for both.
  static func library(device: MTLDevice) throws(TraceError) -> MTLLibrary {
    var shaders: String = ""

    for fn in files {
      guard
        let url = Bundle.module.url(
          forResource: fn,
          withExtension: "metal",
          subdirectory: "Shaders",
        ),
        let source = try? String(contentsOf: url, encoding: .utf8)
      else { throw .noShaderSource(fn) }

      // #line resets the compiler's count, so an error names its own file and line.
      shaders.append("#line 1 \"\(fn).metal\"\n")
      shaders.append(source)
      shaders.append("\n")
    }

    let options = MTLCompileOptions()
    options.mathMode = .safe

    do {
      return try device.makeLibrary(source: shaders, options: options)
    } catch {
      throw .compile(String(describing: error))
    }
  }

  /// The pipeline for one kernel. `linking`: functions the kernel calls through a table (the ribbon
  /// intersection function), linked in.
  static func pipeline(
    _ kernel: String,
    in library: MTLLibrary,
    device: MTLDevice,
    linking: [String] = [],
  ) throws(TraceError) -> MTLComputePipelineState {
    guard let fn = library.makeFunction(name: kernel) else {
      throw .pipeline("no kernel \(kernel)")
    }
    let descriptor = MTLComputePipelineDescriptor()
    descriptor.computeFunction = fn

    if !linking.isEmpty {
      var functions: [MTLFunction] = []
      for name in linking {
        guard let f = library.makeFunction(name: name) else { throw .pipeline("no function \(name)") }
        functions.append(f)
      }
      let linked = MTLLinkedFunctions()
      linked.functions = functions
      descriptor.linkedFunctions = linked
    }

    do {
      return try device.makeComputePipelineState(descriptor: descriptor, options: [], reflection: nil)
    } catch {
      throw .pipeline(String(describing: error))
    }
  }
}
