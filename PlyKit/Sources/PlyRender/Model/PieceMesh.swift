//
//  PieceMesh.swift
//  PlyKit
//
//  Created by Randy Conant on 12/16/26.
//

import PlyCore

/// The knitted piece's mesh, draped on the figure. One extension per template.
enum PieceMesh {
  static let columns = 96  // around a tube: 3.75° each, smooth on the model
  static let thickness: Float = 0.3  // cm: how far fabric sits off what it lies on (look)
  static func make(fabric: Fabric, plan: Plan, figure: Figure) -> Mesh {
    switch plan {
      case .scarf: scarf(fabric, figure)
      case .cowl: cowl(fabric, figure)
      case .hat: hat(fabric, figure)
      case .shawl: preconditionFailure("ModelPane never shows a shawl")
    }
  }
}
