//
//  Held.swift
//  PlyKit
//
//  Created by Randy Conant on 12/31/26.
//

/// Which tool a move means: whichever needle is in that hand now, or one tool by itself.
public enum Held: Hashable, Sendable {
  case left, right
  case tool(Tool)
}
