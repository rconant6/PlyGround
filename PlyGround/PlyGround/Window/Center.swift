//
//  Center.swift
//  PlyGround
//
//  Created by Randy Conant on 12/24/26.
//

/// What fills the window's center. Saved with the window by raw value.
enum Center: String, CaseIterable {
  case chart, fabric, model, knit

  var name: String {
    switch self {
    case .chart: "Chart"
    case .fabric: "Fabric"
    case .model: "Model"
    case .knit: "Knit"
    }
  }
}
