//
//  Twist.swift
//  PlyKit
//
//  Created by Randy Conant on 12/15/26.
//

/// A twist's direction, named for the letter whose middle stroke the fibers follow when the strand hangs
/// down: Z slants like /, S like \. Singles are usually spun Z and plied S.
public enum Twist: String, CaseIterable, Codable, Sendable {
  case s, z

  public var opposite: Twist {
    switch self {
    case .s: .z
    case .z: .s
    }
  }
  /// +1 for Z, −1 for S: the sign of the turn about the strand's tangent, with its frame (t, n, b)
  /// right-handed. A Z helix along +x turns from +n toward +b as it goes.
  public var sign: Double {
    switch self {
    case .s: -1.0
    case .z: 1.0
    }
  }
}
