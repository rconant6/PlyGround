//
//  SpecRow.swift
//  PlyGround
//
//  Created by Randy Conant on 12/13/26.
//
// One row of a spec's form. Used by SizeSection and every +Form file, so its own file.

/// One row of a spec's form. `S` is the spec (HatSpec, …); the key paths are rooted at it,
/// so a row for a field the spec doesn't have won't compile.
///
/// Two kinds cover every M2 field: every typed number is a length, every stepper is a count.
/// A new kind is a new case, and SizeSection's switch makes it a compile error until it's drawn.
enum SpecRow<S> {
  /// A typed box in cm or in. Commits on Return or when focus leaves, named by the field.
  case length(String, WritableKeyPath<S, Double> & Sendable, SetupField)
  /// A stepper. Commits every click, named by `action`. `suffix` follows the value: "Ease: -10%".
  case count(
    String,
    WritableKeyPath<S, Int> & Sendable,
    ClosedRange<Int>,
    action: String,
    suffix: String = "",
  )

  /// The label, and the ForEach id: unique within its group.
  var title: String {
    switch self {
    case .length(let t, _, _), .count(let t, _, _, _, _): t
    }
  }
}
