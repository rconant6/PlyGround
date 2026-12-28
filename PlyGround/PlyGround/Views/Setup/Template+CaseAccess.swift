//
//  Template+CaseAccess.swift
//  PlyGround
//
//  Created by Randy Conant on 12/13/26.
//
import PlyCore

/// Swift has no key paths into an enum's payload; these give the form one per case (\.scarf,
/// \.cowl, \.hat, \.shawl). Every size section binds through them, so they're their own file (Type+Purpose).
extension Template {
  // The getter gives the payload, or nil for another case. The setter puts it back only if the
  // case still matches: it never changes which template this is, so a binding left over from
  // the previous template can't corrupt the design.
  //
  // nonisolated: the app target defaults to MainActor, and a key path to an isolated property
  // can't be Sendable, which every binding needs. These only touch a value, so no actor is needed.
  nonisolated var scarf: ScarfSpec? {
    get { if case .scarf(let s) = self { s } else { nil } }
    set { if let newValue, case .scarf = self { self = .scarf(spec: newValue) } }
  }

  nonisolated var cowl: CowlSpec? {
    get { if case .cowl(let s) = self { s } else { nil } }
    set { if let newValue, case .cowl = self { self = .cowl(spec: newValue) } }
  }

  nonisolated var hat: HatSpec? {
    get { if case .hat(let s) = self { s } else { nil } }
    set { if let newValue, case .hat = self { self = .hat(spec: newValue) } }
  }

  nonisolated var shawl: ShawlSpec? {
    get { if case .shawl(let s) = self { s } else { nil } }
    set { if let newValue, case .shawl = self { self = .shawl(spec: newValue) } }
  }
}
