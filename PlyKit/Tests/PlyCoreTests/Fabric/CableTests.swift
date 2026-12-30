// Cable: its numbers, its code in the file, and its words. The words are common US usage, to
// confirm with the knitter.
import Foundation
import Testing

@testable import PlyCore

@Suite("Cable") struct CableTests {
  struct Expected: Sendable {
    let cable: Cable, span: Int, code: String, abbreviation: String, name: String
  }

  /// From S1 a file writes every cable one way, sizes first. Until then a plain one is "c4f".
  private static func code(_ code: String, beforeS1 old: String) -> String {
    #if M10_5_S1
    code
    #else
    old
    #endif
  }

  static let table: [Expected] = [
    // A pattern names equal sides over knits by their total: 2 + 2 is a C4. Front is F, back is B.
    .init(cable: Cable(over: 1, under: 1, cross: .front), span: 2, code: code("1/1lc", beforeS1: "c2f"), abbreviation: "C2F", name: "1/1 left cross"),
    .init(cable: Cable(over: 2, under: 2, cross: .back), span: 4, code: code("2/2rc", beforeS1: "c4b"), abbreviation: "C4B", name: "2/2 right cross"),
    .init(cable: Cable(over: 3, under: 3, cross: .front), span: 6, code: code("3/3lc", beforeS1: "c6f"), abbreviation: "C6F", name: "3/3 left cross"),
    // Everything else is over/under, then left (front) or right (back), P when the lower ones are purled.
    .init(cable: Cable(over: 3, under: 1, cross: .back), span: 4, code: "3/1rc", abbreviation: "3/1 RC", name: "3/1 right cross"),
    .init(
      cable: Cable(over: 2, under: 1, cross: .front, purled: true), span: 3, code: "2/1lpc", abbreviation: "2/1 LPC",
      name: "2/1 left purl cross"),
    // Equal sides but purled: not a C4F, which would knit all four.
    .init(
      cable: Cable(over: 2, under: 2, cross: .back, purled: true), span: 4, code: "2/2rpc", abbreviation: "2/2 RPC",
      name: "2/2 right purl cross"),
  ]

  @Test(arguments: table)
  func theTable(_ e: Expected) {
    #expect(e.cable.span == e.span)
    #expect(e.cable.code == e.code)
    #expect(e.cable.abbreviation == e.abbreviation)
    #expect(e.cable.name == e.name)
  }

  /// Every cable okSide allows: 6 × 6 sizes, both ways, purled or not.
  static var all: [Cable] {
    Cable.okSide.flatMap { over in
      Cable.okSide.flatMap { under in
        [Cable.Cross.front, .back].flatMap { cross in
          [false, true].map { Cable(over: over, under: under, cross: cross, purled: $0) }
        }
      }
    }
  }

  @Test func everyCableComesBackFromItsOwnCode() {
    #expect(Self.all.count == 144)  // 6 · 6 · 2 · 2
    for c in Self.all { #expect(Cable(code: c.code) == c, "\(c.code)") }
    #expect(Set(Self.all.map(\.code)).count == 144)  // no two share one
    #expect(Set(Self.all.map(\.abbreviation)).count == 144)
  }

  @Test(arguments: [
    "", "c", "cable", "knit",
    "c3f",  // odd: it has no equal halves
    "c0f", "c14f",  // halves of 0 and 7, outside 1...6
    "0/1lc", "7/1lc", "1/7lc",  // a side outside 1...6
    "2/1xc", "2/1l", "2/1LPC", "x2/1lc", "2/1lcx",
    "c99999999999999999999f",  // too big for an Int: refused, not a crash
  ])
  func otherCodesAreRefused(_ code: String) {
    #expect(Cable(code: code) == nil)
  }

  @Test func howToSendsTheRightGroupToTheNeedle() {
    // An RS row is worked right to left. In a left cross the top group starts at the right, so it's reached
    // first and waits in front. In a right cross the lower group is reached first and waits behind.
    // The wording is to confirm.
    #expect(
      Cable(over: 2, under: 1, cross: .front, purled: true).rsHowTo
        == "Slip 2 to a cable needle, hold in front, p1, then k2 from the cable needle.")
    #expect(
      Cable(over: 2, under: 1, cross: .back, purled: true).rsHowTo
        == "Slip 1 to a cable needle, hold in back, k2, then p1 from the cable needle.")
    #expect(
      Cable(over: 3, under: 3, cross: .back).rsHowTo
        == "Slip 3 to a cable needle, hold in back, k3, then k3 from the cable needle.")
  }
}

extension Cable {
  /// How to work it on an RS row.
  #if M10_5_S1
  fileprivate var rsHowTo: String { howTo(on: .rs) }
  #else
  fileprivate var rsHowTo: String { howTo }
  #endif
}
