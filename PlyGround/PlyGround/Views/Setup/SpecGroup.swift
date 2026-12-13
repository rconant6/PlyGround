//
//  SpecGroup.swift
//  PlyGround
//
//  Created by Randy Conant on 12/13/26.
//
// A titled group of a spec's rows: one Form Section.

/// A titled group of rows. `enabled` greys the group out by a rule on the spec
/// (the hat's rib, when there's no brim to knit it in).
struct SpecGroup<S> {
  /// The section's header, and the ForEach id: unique within a form.
  let title: String
  let rows: [SpecRow<S>]
  var enabled: (S) -> Bool = { _ in true }
}
