//
//  OnTool.swift
//  PlyKit
//
//  Created by Randy Conant on 12/31/26.
//

/// One thing on a tool: needles hold loops and markers in one line, in order.
public enum OnTool: Hashable, Sendable {
  case loop(Loop)  // an enum with a payload is Zig's union(enum)
  case marker(Marker)

  public var loop: Loop? {
    switch self {
    case .loop(let l): l
    case .marker(_): nil
    }
  }
}
