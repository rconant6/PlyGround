// Cables, bobbles, wraps and slips as moves: the sentence made from the moves is today's how-to, and the moves
// put each stitch where the chart says. The sentences are common US usage, to confirm with the knitter; the
// places are arithmetic, worked by hand.
#if M10_6_H2
import Testing

@testable import PlyCore

@Suite("Moves") struct MovesTests {
  private let k = Stitch.knit
  private let p = Stitch.purl

  /// Every cable the app allows.
  static let cables: [Cable] = Cable.okSide.flatMap { over in
    Cable.okSide.flatMap { under in
      Cable.okMiddle.flatMap { middle in
        [Cable.Cross.front, .back].flatMap { cross in
          [false, true].flatMap { purled in
            [false, true].map { twisted in
              Cable(over: over, middle: middle, under: under, cross: cross, purled: purled, twisted: twisted)
            }
          }
        }
      }
    }
  }

  // MARK: cables as sentences

  @Test func aPlainCable() {
    let front = Cable(over: 2, under: 2, cross: .front), back = Cable(over: 2, under: 2, cross: .back)
    #expect(front.howTo(on: .rs) == "Slip 2 to a cable needle, hold in front, k2, then k2 from the cable needle.")
    #expect(back.howTo(on: .rs) == "Slip 2 to a cable needle, hold in back, k2, then k2 from the cable needle.")
    #expect(front.howTo(on: .ws) == "Slip 2 to a cable needle, hold in front, p2, then p2 from the cable needle.")
  }

  @Test func aCableOverAPurlBackground() {
    // 2/1 LPC: the pair is slipped and the purl worked first. On the WS the other strand comes first.
    let c = Cable(over: 2, under: 1, cross: .front, purled: true)
    #expect(c.howTo(on: .rs) == "Slip 2 to a cable needle, hold in front, p1, then k2 from the cable needle.")
    #expect(c.howTo(on: .ws) == "Slip 1 to a cable needle, hold in front, p2, then k1 from the cable needle.")
  }

  @Test func aCableWithAMiddle() {
    let c = Cable(over: 2, middle: 1, under: 2, cross: .front, purled: true)
    #expect(
      c.howTo(on: .rs)
        == "Slip 3 to a cable needle, hold in front, k2, slip the last 1 from the cable needle back to the left needle, "
        + "p1, then k2 from the cable needle.")
    #expect(
      c.howTo(on: .ws)
        == "Slip 3 to a cable needle, hold in front, p2, slip the last 1 from the cable needle back to the left needle, "
        + "k1, then p2 from the cable needle.")
  }

  @Test func aTwistedCable() {
    // Only the knits are worked through the back loop.
    let c = Cable(over: 1, under: 1, cross: .back, purled: true, twisted: true)
    #expect(c.howTo(on: .rs) == "Slip 1 to a cable needle, hold in back, k1 tbl, then p1 from the cable needle.")
    #expect(c.howTo(on: .ws) == "Slip 1 to a cable needle, hold in back, k1, then p1 tbl from the cable needle.")
  }

  /// The sentence as the wording before the moves built it, for every cable: the formula, written out again.
  private func sentence(_ c: Cable, _ side: Side) -> String {
    func word(_ n: Int, purled: Bool) -> String {
      ((side == .rs) == purled ? "p\(n)" : "k\(n)") + (c.twisted && !purled ? " tbl" : "")
    }
    let top = (n: c.over, text: word(c.over, purled: false))
    let bottom = (n: c.under, text: word(c.under, purled: c.purled && c.middle == 0))
    // Held in front, the top strand waits on the RS; seen from the WS, front and back swap.
    let topWaits = (c.cross == .front) == (side == .rs)
    let (first, last) = topWaits ? (bottom, top) : (top, bottom)
    let hold = c.cross == .front ? "hold in front" : "hold in back"
    var parts = ["Slip \(last.n + c.middle) to a cable needle", hold, first.text]
    if c.middle > 0 {
      parts += [
        "slip the last \(c.middle) from the cable needle back to the left needle",
        word(c.middle, purled: c.purled),
      ]
    }
    return parts.joined(separator: ", ") + ", then \(last.text) from the cable needle."
  }

  @Test(arguments: [Side.rs, .ws])
  func everyCableReadsAsBefore(side: Side) {
    #expect(Self.cables.count == 1152)  // 6 × 6 × 4 sizes, 2 crossings, purled or not, twisted or not
    for c in Self.cables { #expect(c.howTo(on: side) == sentence(c, side), "\(c)") }
  }

  // MARK: cables through the hands

  @Test(arguments: [Side.rs, .ws])
  func everyCablePutsItsStitchesWhereItsStrandsSay(side: Side) throws {
    for c in Self.cables {
      // Two knits either side, so a loop put in the wrong place can't go unseen.
      let n = c.span + 4
      var h = Hands(castOn: n)
      if side == .ws { try h.apply([.slip(n, from: .left, to: .right), .turn]) }
      try h.apply([.work(.knit, count: 2)] + c.moves(on: side) + [.work(.knit, count: 2)])
      if side == .ws { try h.apply(.turn) }

      var place = Array(0..<n)  // which cast-on loop ends up at each place
      var purled = Array(repeating: false, count: n)
      for strand in c.strands {
        for (from, to) in zip(strand.from, strand.to) {
          place[to + 2] = from + 2
          purled[to + 2] = strand.purled
        }
      }
      let loops = side == .rs ? h.right : h.left
      #expect(loops.map(\.wale) == place, "\(c)")
      #expect(loops.map { $0.stitch == p } == purled, "\(c)")
      #expect(h.holdings.count == 2, "\(c)")  // the cable needle is put down
    }
  }

  @Test func c4fByHand() throws {
    // Columns 0 1 2 3. Worked from the right: 3 and 2 wait in front, 1 and 0 are knit, then 3 and 2.
    var h = Hands(castOn: 4)
    try h.apply(Stitch.c4f.moves(on: .rs, color: 1))
    #expect(h.right.map(\.wale) == [2, 3, 0, 1])
    #expect(h.right.allSatisfy { $0.color == 1 })
  }

  // MARK: bobbles

  @Test func aBobble() {
    #expect(
      Bobble().howTo(on: .rs)
        == "(k1, yo, k1, yo, k1) into one stitch, turn, p5, turn, k5, then pass the other 4 over the last one worked.")
    #expect(
      Bobble().howTo(on: .ws)
        == "(p1, yo, p1, yo, p1) into one stitch, turn, k5, turn, p5, then pass the other 4 over the last one worked.")
    #expect(
      Bobble(stitches: 3, rows: 0).howTo(on: .rs)
        == "(k1, yo, k1) into one stitch, then pass the other 2 over the last one worked.")
  }

  @Test(arguments: [3, 5, 7], [0, 2, 4, 6])
  func everyBobble(stitches n: Int, rows: Int) throws {
    let b = Bobble(stitches: n, rows: rows)
    for side in [Side.rs, .ws] {
      let (own, other) = side == .rs ? ("k", "p") : ("p", "k")
      let start = (0..<n).map { $0.isMultiple(of: 2) ? "\(own)1" : "yo" }.joined(separator: ", ")
      let turns = (0..<rows).map { ", turn, \($0.isMultiple(of: 2) ? other : own)\(n)" }.joined()
      #expect(
        b.howTo(on: side)
          == "(\(start)) into one stitch\(turns), then pass the other \(n - 1) over the last one worked.")
    }
    // One loop in, one loop out, in its own place, facing the way it started.
    var h = Hands(castOn: 3)
    try h.apply([.work(.knit)] + b.moves(color: 1) + [.work(.knit)])
    #expect(h.right.map(\.wale) == [0, 1, 2])
    #expect(h.right.map(\.color) == [0, 1, 0])
    #expect(h.left.isEmpty && h.side == .rs && h.holdings.count == 2)
  }

  // MARK: wraps

  @Test func aWrap() {
    #expect(
      Wrap().howTo(on: .rs)
        == "Slip 3 to a cable needle, wrap the yarn around them 2 times, then k3 from the cable needle.")
    #expect(
      Wrap(stitches: 2, turns: 1).howTo(on: .ws)
        == "Slip 2 to a cable needle, wrap the yarn around them 1 time, then p2 from the cable needle.")
  }

  @Test func everyWrap() throws {
    for n in Wrap.okStitches {
      for turns in Wrap.okTurns {
        let w = Wrap(stitches: n, turns: turns)
        for (side, letter) in [(Side.rs, "k"), (.ws, "p")] {
          let howOften = turns == 1 ? "1 time" : "\(turns) times"
          #expect(
            w.howTo(on: side)
              == "Slip \(n) to a cable needle, wrap the yarn around them \(howOften), then \(letter)\(n) from the cable needle.")
        }
        var h = Hands(castOn: n)
        try h.apply(w.moves())
        #expect(h.right.map(\.wale) == Array(0..<n))  // nothing crosses
        #expect(h.holdings.count == 2)
      }
    }
  }

  // MARK: every other stitch

  @Test func aStitchIsOneMoveWithItsCount() {
    #expect(k.moves(on: .rs, count: 5, color: 1) == [.work(.knit, count: 5, color: 1)])
    #expect(Stitch.k2tog.moves(on: .ws) == [.work(.k2tog)])
    #expect(Stitch.noStitch.moves(on: .rs, count: 3).isEmpty)
    #expect(Stitch.c2f.moves(on: .rs, count: 2) == Stitch.c2f.moves(on: .rs) + Stitch.c2f.moves(on: .rs))
  }

  @Test func aSlipKeepsTheYarnOnTheWrongSide() throws {
    // Slipped with the yarn at the fabric's back: behind on the RS, in front ("wyif") on the WS.
    #expect(Stitch.slip.moves(on: .rs) == [.yarn(.back), .slip(1, from: .left, to: .right)])
    #expect(Stitch.slip.moves(on: .ws) == [.yarn(.front), .slip(1, from: .left, to: .right)])
    var h = Hands(castOn: 2)
    try h.apply(Stitch.slip.moves(on: .rs, count: 2))
    #expect(h.right.map(\.wale) == [0, 1])
  }

  @Test func onlyTheRaisedOnesHaveAHowTo() {
    for side in [Side.rs, .ws] {
      for s in Stitch.simple { #expect(s.howTo(on: side) == nil, "\(s)") }
      #expect(Stitch.c4f.howTo(on: side) == Cable(over: 2, under: 2, cross: .front).howTo(on: side))
      #expect(Stitch.bobble(Bobble()).howTo(on: side) == Bobble().howTo(on: side))
      #expect(Stitch.wrap(Wrap()).howTo(on: side) == Wrap().howTo(on: side))
    }
  }

  // MARK: single moves in words

  @Test func theOtherMovesInWords() {
    let holder = Tool(id: 1, kind: .stitchHolder)
    let words: [(Move, String)] = [
      (.work(.k2tog), "k2tog"), (.work(.k2tog, count: 2), "[k2tog] 2 times"), (.work(.ktbl, count: 2), "k2 tbl"),
      (.slip(2, from: .left, to: .right), "slip 2"), (.slip(4, from: .left, to: .tool(holder)), "slip 4 to a stitch holder"),
      (.put(holder, .resting), "set it aside"), (.yarn(.front), "bring the yarn to the front"),
      (.placeMarker(.center), "pm"), (.removeMarker, "remove m"), (.slipMarker, "sm"),
      (.turn, "turn"), (.around, "begin the next round"),
    ]
    for (move, text) in words { #expect(move.words(on: .rs) == text) }
    #expect(Move.work(.k2tog).words(on: .ws) == "p2tog")
  }

  @Test func aSentence() {
    #expect([Move.turn].sentence(on: .rs) == "Turn.")
    // After a turn she's on the other side, so the same stitch reads the other way.
    #expect([.work(.knit, count: 2), .turn, .work(.knit, count: 2)].sentence(on: .rs) == "K2, turn, then p2.")
  }
}
#endif
