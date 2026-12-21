//
//  Growth.swift
//  PlyKit
//
//  Created by Randy Conant on 12/21/26.
//

/// Whether a template works its repeat the same number of times on every row (fixed) or more
/// times as the piece goes (growing). Chart's checks differ by it. Codable for the library's entries.
public enum Growth: String, Hashable, Codable, Sendable {
  case fixed, growing
}
