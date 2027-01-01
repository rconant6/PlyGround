//
//  Marker.swift
//  PlyKit
//
//  Created by Randy Conant on 12/31/26.
//

/// A ring on the needle between two loops. It isn't a stitch, so nothing counts it.
public enum Marker: Hashable, Sendable {
  case start  // the beginning of the round
  case center  // each side of the shawl's center stitch
}
