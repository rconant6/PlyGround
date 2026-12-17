//
//  RenderError.swift
//  PlyKit
//
//  Created by Randy Conant on 12/14/26.
//

/// Why a renderer couldn't start. Each is a developer error: a broken shader, or missing resource
public enum RenderError: Error, Equatable {
  case noShaderSource  // FabricShaders.metal is not in the Bundle.module
  case compile(String)  // Metal compiler's message
  case pipeline(String)  // the functions are missing, or pipeline won't build
  case noQueue
  case noBuffer // a vertex or index buffer couldn't be made
  case noTexture // the fabric's texture couldn't be made
}
