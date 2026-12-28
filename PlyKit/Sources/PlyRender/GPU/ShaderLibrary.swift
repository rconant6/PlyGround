//
//  ShaderLibrary.swift
//  PlyKit
//
//  Created by Randy Conant on 12/16/26.
//

import Foundation
import Metal

/// Loads a .metal file copied into the bundle as text, and compiles it: `swift build` doesn't compile .metal
/// files, so both renderers compile theirs at runtime, and `swift test` covers them.
enum ShaderLibrary {
  /// `name` without its extension. Throws .noShaderSource when it isn't in the bundle, or .compile with the
  /// compiler's message.
  static func make(device: MTLDevice, named name: String) throws(RenderError) -> MTLLibrary {
    // The file is plain text: read it, then compile it. makeLibrary(URL:) would expect an
    // already-compiled .metallib, and reject the text as an invalid library.
    guard let url = Bundle.module.url(forResource: name, withExtension: "metal"),
      let source = try? String(contentsOf: url, encoding: .utf8)
    else { throw .noShaderSource }

    do {
      return try device.makeLibrary(source: source, options: MTLCompileOptions())
    } catch {
      throw .compile(String(describing: error))
    }
  }
}
