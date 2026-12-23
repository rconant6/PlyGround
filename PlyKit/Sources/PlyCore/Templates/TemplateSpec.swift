//
//  TemplateSpec.swift
//  PlyKit
//
//  Created by Randy Conant on 12/9/26.
//

/// What every templat's spec can do. Template.derive gets written once per generically
public protocol TemplateSpec: Hashable, Codable, Sendable {
  associatedtype Planned: Hashable & Sendable  // ScarfPlan, CowlPlan, HatPlan

  static var standard: Self { get }

  var construction: Construction { get }
  var growth: Growth { get }

  func validate() throws(DesignError)
  func plan(body: Chart<some ChartCell>, materials: Materials) throws(DesignError) -> Planned
  func pattern(plan: Planned, chart: Chart<some ChartCell>) -> [PatternLine]  // each spec hands off to PatternWriter
  func fabric(plan: Planned, chart: Chart<some ChartCell>, gauge: Gauge) -> Fabric
}

extension TemplateSpec {
  public var growth: Growth { .fixed } // default: scarf, cowl, hat don't change
}
