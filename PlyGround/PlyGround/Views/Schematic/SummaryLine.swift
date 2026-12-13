//
//  SummaryLine.swift
//  PlyGround
//
//  Created by Randy Conant on 12/13/26.
//
// One "label: value" line under a schematic.

/// One "label: value" line under the drawing ("Cast on: 92 sts").
struct SummaryLine: Hashable {
  let label: String
  let value: String
}
