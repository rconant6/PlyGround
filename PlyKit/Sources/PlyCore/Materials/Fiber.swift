//
//  Fiber.swift
//  PlyKit
//
//  Created by Randy Conant on 12/15/26.
//

/// What a yarn is spun from. Saved by name.
public enum Fiber: String, CaseIterable, Codable, Sendable {
  case wool, alpaca, mohair, cotton, silk, bamboo, acrylic

  public var name: String {
    switch self {
    case .wool: "Wool"
    case .alpaca: "Alpaca"
    case .mohair: "Mohair"
    case .cotton: "Cotton"
    case .silk: "Silk"
    case .bamboo: "Bamboo (viscose)"
    case .acrylic: "Acrylic"
    }
  }
}
