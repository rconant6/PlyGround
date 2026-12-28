//
//  RenderError.swift
//  PlyKit
//
//  Created by Randy Conant on 12/14/26.
//

/// Why a renderer couldn't start, or couldn't show a scene.
public enum RenderError: Error, Equatable {
  case noShaderSource  // the .metal file isn't in Bundle.module
  case compile(String)  // the Metal compiler's message
  case pipeline(String)  // the functions are missing, or the pipeline won't build
  case noQueue
  case noBuffer // a vertex or index buffer couldn't be made
  case noTexture // the fabric's texture couldn't be made
}
