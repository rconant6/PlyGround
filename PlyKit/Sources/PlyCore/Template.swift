//
//  Template.swift
//  PlyKit
//
//  Created by Randy Conant on 12/9/26.
//

// The template a designe uses. Labelled payloads give the file { "hat": {"spec": ...}}}
public enum Template: Hashable, Codable, Sendable {
  case scarf(spec: ScarfSpec)
  // case cowl(spec: CowlSpec)
  // case hat(spec: HatSpec)

  public enum Kind: String, CaseIterable, Sendable {
    case scarf  //cowl, hat

    public var name: String {
      switch self {
      case .scarf: "Scarf"
      // case .cowl: "Cowl"
      // case .hat: "Hat"
      }
    }
  }

  public static func standard(_ kind: Kind) -> Template {
    switch kind {
    case .scarf: .scarf(spec: .standard)
    }
  }

  public var kind: Kind {
    switch self {
    case .scarf: .scarf
    }
  }

  public var construction: Construction {
    switch self {
    case .scarf(let s): s.construction
    }
  }

  public func validate() throws(DesignError) {
    switch self {
    case .scarf(let s): try s.validate()
    }
  }

  public func derive(chart: Chart, materials: Materials) -> Derived {
    switch self {
    case .scarf(let s):
      Self.derive(
        s, chart: chart, materials: materials, wrap: Plan.scarf)
    }
  }

  private static func derive<S: TemplateSpec>(
    _ spec: S, chart: Chart, materials: Materials, wrap: (S.Planned) -> Plan
  ) -> Derived {
    let planned = Result { () throws(DesignError) in
      try spec.plan(body: chart, materials: materials)
    }
    let pattern = (try? planned.get()).map { spec.pattern(plan: $0, chart: chart) } ?? []

    return Derived(
      plan: planned.map(wrap),
      issues: chart.issues(for: spec.construction),
      pattern: pattern)
  }

}
