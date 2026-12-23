//
//  SetupField.swift
//  PlyGround
//
//  Created by Randy Conant on 12/13/26.
//

enum SetupField: Hashable {
  case skein, stitches, rows  // MaterialsSection
  case width, length  // scarf
  case circumference, height  // cowl; the hat reuses height
  case head, brim  // hat
  case depth  // shawl

  var actionName: String {
    switch self {
    case .skein: "Change Skein Length"
    case .brim: "Change Brim"
    case .circumference: "Change Circumference"
    case .depth: "Change Depth"
    case .head: "Change Head Size"
    case .height: "Change Height"
    case .length: "Change Length"
    case .rows: "Change Row Gauge"
    case .stitches: "Change Stitch Gauge"
    case .width: "Change Width"
    }
  }
}
