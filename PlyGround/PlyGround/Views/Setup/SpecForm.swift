//
//  SpecForm.swift
//  PlyGround
//
//  Created by Randy Conant on 12/13/26.
//
// What a spec provides so the setup form can edit it. App-side: the wording is how the app shows
// a spec; the ranges the rows point at stay in PlyCore, where validate() uses them.
import PlyCore

/// A spec the setup form can edit: which Template case holds it, and how its form reads.
/// Refines PlyCore's TemplateSpec, so `standard`, `validate()` and the rest come with it.
protocol SpecForm: TemplateSpec {
  /// Hop 1 of every binding: the Template case accessor that holds this spec (\.hat).
  static var caseKey: WritableKeyPath<Template, Self?> & Sendable { get }
  /// The spec's form, top to bottom. A func, not a stored static: the groups hold closures,
  /// which a stored global would need to be Sendable, and building them per redraw costs nothing.
  static func form() -> [SpecGroup<Self>]
}
