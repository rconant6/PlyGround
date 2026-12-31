//
//  Template.swift
//  PlyKit
//
//  Created by Randy Conant on 12/9/26.
//

/// The template a design uses, with the sizes asked for. The labelled payloads give the file's shape:
/// { "hat": { "spec": ... } }.
public enum Template: Hashable, Codable, Sendable {
  case scarf(spec: ScarfSpec)
  case cowl(spec: CowlSpec)
  case hat(spec: HatSpec)
  case shawl(spec: ShawlSpec)

  /// Which template, without its sizes: for pickers and settings. The app saves it by raw value.
  public enum Kind: String, CaseIterable, Sendable {
    case scarf
    case cowl
    case hat
    case shawl

    public var name: String {
      switch self {
      case .scarf: "Scarf"
      case .cowl: "Cowl"
      case .hat: "Hat"
      case .shawl: "Shawl"
      }
    }
  }

  /// The template at its standard sizes.
  public static func standard(_ kind: Kind) -> Template {
    switch kind {
    case .scarf: .scarf(spec: .standard)
    case .cowl: .cowl(spec: .standard)
    case .hat: .hat(spec: .standard)
    case .shawl: .shawl(spec: .standard)
    }
  }

  public var kind: Kind {
    switch self {
    case .scarf: .scarf
    case .cowl: .cowl
    case .hat: .hat
    case .shawl: .shawl
    }
  }

  /// Flat or in the round, from the spec.
  public var construction: Construction {
    switch self {
    case .scarf(let s): s.construction
    case .cowl(let c): c.construction
    case .hat(let h): h.construction
    case .shawl(let s): s.construction
    }
  }

  /// Whether the rows widen. The same as each spec's own `growth`.
  public var growth: Growth {
    switch self {
    case .scarf, .cowl, .hat: .fixed
    case .shawl: .growing
    }
  }

  /// The sizes in range. Whether they can be knit at a gauge is the plan's to say.
  public func validate() throws(DesignError) {
    switch self {
    case .scarf(let s): try s.validate()
    case .cowl(let c): try c.validate()
    case .hat(let h): try h.validate()
    case .shawl(let s): try s.validate()
    }
  }

  /// Everything the app shows for this template with a chart and materials: Design.derive()'s work.
  public func derive(chart: Chart<some ChartCell>, materials: Materials) -> Derived {
    switch self {
    case .scarf(let s):
      Self.derive(
        s,
        chart: chart,
        materials: materials,
        wrap: Plan.scarf,
      )
    case .cowl(let c):
      Self.derive(
        c,
        chart: chart,
        materials: materials,
        wrap: Plan.cowl,
      )
    case .hat(let h):
      Self.derive(
        h,
        chart: chart,
        materials: materials,
        wrap: Plan.hat,
      )
    case .shawl(let s):
      Self.derive(
        s,
        chart: chart,
        materials: materials,
        wrap: Plan.shawl,
      )
    }
  }

  /// derive, once for every template. `wrap` puts the spec's own plan into Plan's case.
  private static func derive<S: TemplateSpec>(
    _ spec: S,
    chart: Chart<some ChartCell>,
    materials: Materials,
    wrap: (S.Planned) -> Plan,
  ) -> Derived {
    let planned = Result { () throws(DesignError) in
      try spec.plan(body: chart, materials: materials)
    }

    let plan = try? planned.get()
    // The color key goes here, once, rather than in each template's writer. A chart all in A has none.
    let lines =
      plan.map {
        PatternWriter.colorKey(materials.colors, used: chart.colorsUsed).map(PatternLine.note)
          + spec.pattern(plan: $0, chart: chart)
      } ?? []
    let fabric = plan.map { spec.fabric(plan: $0, chart: chart, gauge: materials.gauge) }
    let yarn = fabric?.yarn(materials: materials) ?? []
    let guide = fabric.map { KnitGuide(lines: lines, fabric: $0, construction: spec.construction) }

    return Derived(
      plan: planned.map(wrap),
      issues: chart.issues(for: spec.construction, growth: spec.growth),
      misses: plan.map { spec.misses(plan: $0, chart: chart, gauge: materials.gauge) } ?? [],
      lines: lines,
      fabric: fabric,
      yarn: yarn,
      guide: guide,
    )
  }

}
