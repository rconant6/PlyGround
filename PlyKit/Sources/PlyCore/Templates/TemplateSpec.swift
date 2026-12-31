//
//  TemplateSpec.swift
//  PlyKit
//
//  Created by Randy Conant on 12/9/26.
//

/// What every template's spec can do, so Template.derive is written once, generically. A spec holds what the
/// knitter asks for; its plan holds what really gets knitted.
public protocol TemplateSpec: Hashable, Codable, Sendable {
  associatedtype Planned: Hashable & Sendable  // ScarfPlan, CowlPlan, HatPlan, ShawlPlan

  /// The sizes a new design starts with.
  static var standard: Self { get }

  var construction: Construction { get }
  var growth: Growth { get }

  /// Each size in its range, else .invalidSize.
  func validate() throws(DesignError)
  /// The counts and real size for this chart and gauge. Throws when they can't be knit.
  func plan(body: Chart<some ChartCell>, materials: Materials) throws(DesignError) -> Planned
  /// The plan's sizes that are too far from the ones asked for, in the order the form asks for them.
  func misses(plan: Planned, chart: Chart<some ChartCell>, gauge: Gauge) -> [SizeMiss]
  /// The written pattern. Each spec hands off to PatternWriter.
  func pattern(plan: Planned, chart: Chart<some ChartCell>) -> [PatternLine]
  /// Every stitch of the piece. Each spec hands off to Fabric.
  func fabric(plan: Planned, chart: Chart<some ChartCell>, gauge: Gauge) -> Fabric
}

extension TemplateSpec {
  /// The default: the scarf, cowl and hat keep their repeats across the same on every row.
  public var growth: Growth { .fixed }
}
