// Step R1's tests (M2): Rib, and spreading increases or decreases evenly.
import Testing

@testable import PlyCore

@Suite("Rib and even spread") struct EvenSpreadTests {
  // MARK: rib

  @Test func k2p2RepeatsEvery4() {
    #expect(Rib.k2p2 == Rib(knit: 2, purl: 2))
    #expect(Rib.k2p2.repeatWidth == 4)
    #expect(Rib(knit: 1, purl: 1).repeatWidth == 2)
  }

  @Test func ribCountsStayBetween1And4() throws {
    try Rib(knit: 1, purl: 4).validate()
    for (k, p) in [(0, 2), (2, 0), (5, 1), (1, 5)] {
      #expect(throws: DesignError.invalidSize) { try Rib(knit: k, purl: p).validate() }
    }
  }

  // MARK: the worked examples (M2 page, R1)

  typealias Step = EvenSpread.Step

  func repeated(_ group: [Step], _ times: Int) -> [Step] {
    (0..<times).flatMap { _ in group }
  }

  @Test func decrease100To90InTheRound() throws {
    // plain 80, d 10, φ 1: a decrease after every 8 → one clean repeat.
    let s = try EvenSpread(from: 100, to: 90, construction: .round)
    #expect(s.steps == repeated([.knit(8), .decrease], 10))
  }

  @Test func decrease100To90FlatCentresTheChanges() throws {
    // φ ½: half gaps (4) at both edges, full gaps (8) between.
    let s = try EvenSpread(from: 100, to: 90, construction: .flat)
    #expect(s.steps == [.knit(4), .decrease] + repeated([.knit(8), .decrease], 9) + [.knit(4)])
  }

  @Test func decrease100To93SpreadsTheRemainder() throws {
    // plain 86 over 7 gaps: running floors 12, 24, 36, 49, 61, 73, 86.
    let s = try EvenSpread(from: 100, to: 93, construction: .round)
    let gaps = s.steps.compactMap { if case .knit(let n) = $0 { n } else { nil } }
    #expect(gaps == [12, 12, 12, 13, 12, 12, 13])
    #expect(s.steps.filter { $0 == .decrease }.count == 7)
    #expect(s.steps.last == .decrease)  // in the round the ring closes on a change
  }

  @Test func increase90To100InTheRound() throws {
    let s = try EvenSpread(from: 90, to: 100, construction: .round)
    #expect(s.steps == repeated([.knit(9), .increase], 10))
  }

  // MARK: always true

  @Test(arguments: [(100, 90), (100, 93), (90, 100), (37, 30), (12, 24), (80, 40), (7, 8)])
  func stitchesAddUp(from: Int, to: Int) throws {
    for construction in [Construction.flat, .round] {
      let s = try EvenSpread(from: from, to: to, construction: construction)
      var knits = 0
      var decreases = 0
      var increases = 0
      for step in s.steps {
        switch step {
        case .knit(let n): knits += n
        case .decrease: decreases += 1
        case .increase: increases += 1
        }
      }
      #expect(knits + 2 * decreases == from, "uses every stitch on the needle")
      #expect(knits + decreases + increases == to, "leaves the asked-for count")
      #expect(!s.steps.contains(.knit(0)), "no empty runs")
      #expect(s.from == from && s.to == to && s.construction == construction)
    }
  }

  @Test func noChangeIsOnePlainRun() throws {
    #expect(try EvenSpread(from: 40, to: 40, construction: .round).steps == [.knit(40)])
  }

  @Test func halvingAndDoublingAreTheLimits() throws {
    // Each k2tog needs 2 stitches of its own; each m1 needs a stitch to sit beside.
    #expect(
      try EvenSpread(from: 100, to: 50, construction: .round).steps == repeated([.decrease], 50)
    )
    #expect(throws: DesignError.invalidShaping) {
      try EvenSpread(from: 100, to: 49, construction: .round)
    }
    _ = try EvenSpread(from: 50, to: 100, construction: .round)
    #expect(throws: DesignError.invalidShaping) {
      try EvenSpread(from: 50, to: 101, construction: .round)
    }
  }

  @Test func emptyCountsAreRefused() {
    #expect(throws: DesignError.invalidShaping) {
      try EvenSpread(from: 0, to: 10, construction: .round)
    }
    #expect(throws: DesignError.invalidShaping) {
      try EvenSpread(from: 10, to: 0, construction: .flat)
    }
  }

  @Test func hugeCountsAreRefused() throws {
    // 19 digits used to overflow and crash; the largest count allowed still works.
    #expect(throws: DesignError.invalidShaping) {
      try EvenSpread(from: 1_000_000_000_000_000_000, to: 999_999_999_999_999_999, construction: .flat)
    }
    #expect(throws: DesignError.invalidShaping) {
      try EvenSpread(from: 10_000, to: 10_001, construction: .round)
    }
    #expect(try EvenSpread(from: 10_000, to: 9_999, construction: .flat).worked.count == 9_999)
  }
}
