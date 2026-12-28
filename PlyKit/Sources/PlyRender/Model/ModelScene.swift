//
//  ModelScene.swift
//  PlyKit
//
//  Created by Randy Conant on 12/16/26.
//

import PlyCore

/// Everything one model view shows, as a value: built on the CPU, handed to the renderer whole.
public struct ModelScene: Sendable {
  public let figure: Mesh  // the mannequin
  public let piece: Mesh  // the knitted piece
  public let fabric: FabricGeometry  // what the piece's texture is rendered from
  public let palette: Palette
  public let lo: SIMD3<Float>  // the piece's bounds, lo to hi: the camera frames them
  public let hi: SIMD3<Float>

  /// Builds the figure and drapes the piece on it. Precondition: the plan isn't a shawl's, which has no drape.
  public init(fabric: Fabric, plan: Plan, palette: Palette, figure: Figure) {
    self.figure = Mannequin.mesh(figure)
    self.piece = PieceMesh.make(fabric: fabric, plan: plan, figure: figure)
    self.fabric = FabricGeometry(fabric: fabric)
    self.palette = palette
    (self.lo, self.hi) = piece.bounds
  }
}
