// Each move of `Hands.apply` by itself: what it changes, what it leaves alone, both sides of the work, and every
// way it's refused. The same suite as HandsTests, one MARK per case. Loops are listed left to right as she sees
// them, by the cast-on column they grew from (their wale), and worked out by hand.
#if M10_6_H1
import Testing

@testable import PlyCore

extension HandsTests {
  static let holder = Tool(id: 7, kind: .stitchHolder)
  static let oneMove = Stitch.simple.filter(\.isOneMove)

  private var holder: Held { .tool(Self.holder) }

  /// `count` cast-on loops waiting on the left needle, with this side facing her.
  private func ready(_ count: Int, on side: Side) throws -> Hands {
    var h = Hands(castOn: count)
    if side == .ws { try h.apply([.slip(count, from: .left, to: .right), .turn]) }
    return h
  }

  /// Left [0, 1], the cable needle [2, 3], right [4, 5].
  private func allThree() throws -> Hands {
    var h = Hands(castOn: 6)
    try h.apply([.slip(2, from: .left, to: .right), .slip(2, from: .left, to: cable)])
    return h
  }

  // MARK: work

  @Test(arguments: oneMove, [Side.rs, .ws])
  func workingAnyStitch(_ s: Stitch, on side: Side) throws {
    var h = try ready(5, on: side)
    let before = h.left
    try h.apply(.work(s, color: 2))
    #expect(h.left == Array(before.dropLast(s.consumes)))
    #expect(h.right.count == s.produces)
    // It grew from the first loop she reached, or from none.
    #expect(h.right.allSatisfy { $0.color == 2 && $0.wale == (s.consumes > 0 ? before.last?.wale : nil) })
    // `shown` is the RS, so from the WS she sees it the other way round.
    #expect(h.right.map(\.stitch) == (side == .rs ? s.shown : s.shown.reversed()))
  }

  @Test(arguments: oneMove, [Side.rs, .ws])
  func theYarnAfterAnyStitch(_ s: Stitch, on side: Side) throws {
    // Worked as a purl (an RS purl from the RS, or an RS knit from the WS), it's in front.
    for start in [Place.front, .back] {
      var h = try ready(5, on: side)
      try h.apply([.yarn(start), .work(s)])
      #expect(h.yarn == ([p, .p2tog, .ssp].contains(s) == (side == .rs) ? .front : .back))
    }
  }

  @Test(arguments: oneMove) func aCountIsTheSameAsOneByOne(_ s: Stitch) throws {
    var together = Hands(castOn: 9)
    var apart = together
    try together.apply(.work(s, count: 3))
    try apart.apply([.work(s), .work(s), .work(s)])
    #expect(together == apart)
  }

  @Test func workingFromACableNeedleLeavesTheLeftNeedleAlone() throws {
    var h = try allThree()
    try h.apply(.work(.purl, from: cable))
    #expect(wales(h[cable]?.loops) == [2])  // the rightmost, 3, comes off first
    #expect(wales(h.right) == [3, 4, 5])
    #expect(wales(h.left) == [0, 1])
  }

  @Test func aDecreaseCantBorrowFromAnotherTool() throws {
    // One loop left on the cable needle, two on the left needle.
    var h = try allThree()
    try h.apply(.work(.knit, from: cable))
    refuses(h, .work(.k2tog, from: cable))
  }

  @Test func aMarkerAheadOrBehindDoesntMatter() throws {
    // Left [0, M, 1, 2]: both loops before the marker can be worked together.
    var h = Hands(castOn: 3, markers: [1: .center])
    try h.apply(.work(.k2tog))
    #expect(h[.left]?.things.last == .marker(.center))
    // Once it's slipped, the next loop lands to its left.
    try h.apply([.slipMarker, .work(.knit)])
    #expect(h[.right]?.things.map { $0.loop?.wale } == [0, nil, 2])
  }

  // MARK: workInOne

  @Test func workingInOneTakesOnlyTheNextLoop() throws {
    var h = Hands(castOn: 4)
    try h.apply([.work(.purl), .workInOne([.knit, .yo, .knit], color: 1)])
    #expect(wales(h.left) == [0, 1])
    #expect(wales(h.right) == [2, 2, 2, 3])  // the purl she'd made is still there
    #expect(h.right.map(\.color) == [1, 1, 1, 0])
  }

  @Test func theLastStitchIntoOneIsTheNewest() throws {
    for side in [Side.rs, .ws] {
      var h = try ready(1, on: side)
      try h.apply(.workInOne([.knit, .purl, .yo]))
      #expect(h.right.map(\.stitch) == [.yo, p, k])  // as she sees them, whichever side that is
    }
  }

  @Test func aStitchThatMakesTwoMakesTwoInOne() throws {
    var h = Hands(castOn: 1)
    try h.apply(.workInOne([.kfb, .knit]))
    #expect(h.right.map(\.stitch) == [k, p, k])
    #expect(wales(h.right) == [0, 0, 0])
  }

  @Test func workingInOneStopsAtAMarker() {
    refuses(Hands(castOn: 2, markers: [2: .center]), .workInOne([.knit, .yo, .knit]))
  }

  // MARK: passOver

  @Test(arguments: 1...4) func passingOverTakesTheNextOnes(_ n: Int) throws {
    // Five on the right needle. The newest, 0, always stays, and so does everything past the nth.
    var h = Hands(castOn: 5)
    try h.apply([.work(.knit, count: 5), .passOver(n)])
    #expect(wales(h.right) == [0] + Array((n + 1)..<5))
  }

  @Test func passingOverLeavesEverythingElse() throws {
    var h = try allThree()
    let before = h
    try h.apply(.passOver(1))
    #expect(wales(h.right) == [4])
    #expect(h[.left] == before[.left] && h[cable] == before[cable])
    #expect(h.yarn == before.yarn && h.side == before.side)
  }

  @Test func passingOverWithAMarkerFurtherAlong() throws {
    // Right [0, 1, M, 2]: the marker isn't between the loops, so it's no trouble.
    var h = Hands(castOn: 3, markers: [2: .center])
    try h.apply([.work(.knit), .slipMarker, .work(.knit, count: 2), .passOver(1)])
    #expect(h[.right]?.things.map { $0.loop?.wale } == [0, nil, 2])
  }

  @Test func passingOverAMarker() throws {
    var h = Hands(castOn: 3)
    try h.apply(.work(.knit, count: 3))
    refuses(h, .placeMarker(.center), .passOver(1))  // the marker is the newest thing
    // Right [0, 1, M, 2]: the second one over is the marker.
    var between = Hands(castOn: 3, markers: [2: .center])
    try between.apply([.work(.knit), .slipMarker, .work(.knit, count: 2)])
    refuses(between, .passOver(2))
  }

  @Test func passingOverNeedsLoopsOnTheRightNeedle() {
    refuses(Hands(castOn: 4), .passOver(1))  // all still on the left
    refuses(Hands(castOn: 4), .work(.knit), .passOver(1))  // nothing to lift over it
    refuses(Hands(castOn: 4), .work(.knit, count: 2), .passOver(0))  // not a move: refused, not a crash
  }

  @Test func aWholeBobbleInTheMiddleOfARow() throws {
    // k1, then k1-yo-k1 into one, turn, p3, turn, k3, pass 2 over, k1. Four loops in, four out.
    var h = Hands(castOn: 4)
    try h.apply([
      .work(.knit), .workInOne([.knit, .yo, .knit]),
      .turn, .work(.knit, count: 3), .turn, .work(.knit, count: 3),
      .passOver(2), .work(.knit),
    ])
    #expect(wales(h.left) == [0])
    #expect(wales(h.right) == [1, 2, 3])
    #expect(h.side == .rs)
  }

  // MARK: slip

  @Test func slippingEveryWay() throws {
    // From left [0, 1], cable needle [2, 3], right [4, 5]. Loops leave and land at the ends that face each
    // other, and keep their order.
    func after(_ n: Int, _ from: Held, _ to: Held) throws -> [[Int?]] {
      var h = try allThree()
      try h.apply(.slip(n, from: from, to: to))
      return [wales(h.left), wales(h[cable]?.loops), wales(h.right)]
    }
    #expect(try after(1, .left, .right) == [[0], [2, 3], [1, 4, 5]])
    #expect(try after(2, .left, .right) == [[], [2, 3], [0, 1, 4, 5]])
    #expect(try after(1, .right, .left) == [[0, 1, 4], [2, 3], [5]])
    #expect(try after(2, .right, .left) == [[0, 1, 4, 5], [2, 3], []])
    #expect(try after(1, .left, cable) == [[0], [1, 2, 3], [4, 5]])
    #expect(try after(1, cable, .left) == [[0, 1, 2], [3], [4, 5]])
    #expect(try after(1, cable, .right) == [[0, 1], [2], [3, 4, 5]])
    #expect(try after(1, .right, cable) == [[0, 1], [2, 3, 4], [5]])
  }

  @Test(arguments: [Side.rs, .ws]) func slippingThereAndBack(_ side: Side) throws {
    for to in [Held.right, cable, holder] {
      var h = try ready(5, on: side)
      let before = h
      try h.apply(.slip(3, from: .left, to: to))
      #expect(h != before)
      try h.apply(.slip(3, from: to, to: .left))
      #expect(h == before)  // the loops, the yarn and the side; and the extra tool is put down
    }
  }

  @Test func aToolIsPickedUpOnce() throws {
    var h = Hands(castOn: 4)
    try h.apply([.slip(1, from: .left, to: cable), .slip(1, from: .left, to: cable)])
    #expect(h.holdings.count == 3)
    #expect(wales(h[cable]?.loops) == [2, 3])
    try h.apply(.slip(1, from: .left, to: holder))  // a different tool is its own
    #expect(h.holdings.count == 4)
    #expect(wales(h[cable]?.loops) == [2, 3] && wales(h[holder]?.loops) == [1])
  }

  @Test func anEmptyNeedleStaysInHand() throws {
    var h = Hands(castOn: 2)
    try h.apply(.slip(2, from: .left, to: .right))
    #expect(h[.left]?.things.isEmpty == true)
    #expect(h.holdings.count == 2)
  }

  @Test func slippingUpToAMarker() throws {
    // Left [0, M, 1, 2]: the two before the marker can go; three can't.
    let h = Hands(castOn: 3, markers: [1: .center])
    var two = h
    try two.apply(.slip(2, from: .left, to: .right))
    #expect(two[.left]?.things.last == .marker(.center))
    refuses(h, .slip(3, from: .left, to: .right))
    refuses(h, .slip(2, from: .left, to: .right), .slipMarker, .slip(1, from: .right, to: .left))
  }

  @Test func slippingMoreThanTheToolHolds() throws {
    let h = try allThree()
    refuses(h, .slip(3, from: cable, to: .left))
    refuses(h, .slip(3, from: .right, to: .left))
    refuses(h, .slip(1, from: .right, to: .right))
    refuses(h, .slip(1, from: cable, to: cable))
  }

  // MARK: wrap

  @Test(arguments: 1...4) func anyNumberOfTurnsChangesNoLoop(_ turns: Int) throws {
    var h = try allThree()
    let before = h
    try h.apply(.wrap(.cableNeedle, turns: turns))
    #expect(h == before)
  }

  @Test func wrappingNeedsThatTool() throws {
    refuses(try allThree(), .wrap(Self.holder, turns: 2))  // she's holding a cable needle, not this
    // Put down once it's empty.
    refuses(try allThree(), .slip(2, from: cable, to: .left), .wrap(.cableNeedle, turns: 2))
  }

  // MARK: put

  @Test(arguments: [Place.front, .back, .resting]) func aToolGoesWhereItsPut(_ place: Place) throws {
    var h = try allThree()
    let before = h
    try h.apply(.put(.cableNeedle, place))
    #expect(h[cable]?.place == place)
    #expect(h[cable]?.things == before[cable]?.things)
    #expect(h[.left] == before[.left] && h[.right] == before[.right] && h.yarn == before.yarn)
  }

  @Test func onlyThatToolMoves() throws {
    var h = try allThree()
    try h.apply([.slip(1, from: .left, to: holder), .put(Self.holder, .back)])
    #expect(h[holder]?.place == .back && h[cable]?.place == .front)
  }

  @Test func aToolThatsBeenPutDownCantBePlaced() throws {
    refuses(try allThree(), .slip(2, from: cable, to: .left), .put(.cableNeedle, .back))
  }

  // MARK: yarn

  @Test(arguments: [Place.front, .back], [Side.rs, .ws])
  func theYarnGoesWhereItsBrought(_ place: Place, on side: Side) throws {
    var h = try ready(3, on: side)
    let before = h
    try h.apply([.yarn(place.turned), .yarn(place), .yarn(place)])  // across, back, and already there
    #expect(h.yarn == place)
    #expect(h.holdings == before.holdings && h.side == side)
  }

  @Test(arguments: [Place.leftHand, .rightHand, .resting])
  func theYarnIsOnlyInFrontOrBehind(_ place: Place) {
    refuses(Hands(castOn: 2), .yarn(place))
  }

  // MARK: placeMarker, slipMarker, removeMarker

  @Test func aMarkerIsPlacedBesideTheNewestLoop() throws {
    var h = Hands(castOn: 2)
    try h.apply(.placeMarker(.start))  // on a needle with nothing on it
    #expect(h[.right]?.things == [.marker(.start)])
    try h.apply([.work(.knit), .placeMarker(.center)])
    #expect(h[.right]?.things.map { $0.loop?.wale } == [nil, 1, nil])
    #expect(h[.right]?.things.first == .marker(.center) && h[.right]?.things.last == .marker(.start))
    #expect(h.right.count == 1 && wales(h.left) == [0])
  }

  /// Left [start, center], right [0]: two markers side by side, the center one next.
  private func twoTogether() throws -> Hands {
    var h = Hands(castOn: 1)
    try h.apply([.placeMarker(.start), .placeMarker(.center), .work(.knit), .turn])
    // Right was [0, center, start]; the turn makes it left [start, center, 0].
    try h.apply(.work(.knit))
    return h
  }

  @Test func oneMarkerIsSlippedAtATime() throws {
    var h = try twoTogether()
    try h.apply(.slipMarker)
    #expect(h[.left]?.things == [.marker(.start)])
    #expect(h[.right]?.things.first == .marker(.center) && h.right.count == 1)
    try h.apply(.slipMarker)
    #expect(h[.left]?.things.isEmpty == true)
    #expect(h[.right]?.things.prefix(2) == [.marker(.start), .marker(.center)])
  }

  @Test func oneMarkerIsRemovedAtATime() throws {
    var h = try twoTogether()
    let right = h[.right]
    try h.apply(.removeMarker)
    #expect(h[.left]?.things == [.marker(.start)])
    #expect(h[.right] == right)  // it's gone, not moved
  }

  @Test func aMarkerAlreadyPassedIsOutOfReach() throws {
    var h = Hands(castOn: 2)
    try h.apply([.work(.knit), .placeMarker(.center)])
    refuses(h, .slipMarker)
    refuses(h, .removeMarker)
  }

  @Test func markersKeepTheirPlaceThroughARow() throws {
    // The shawl's center stitch, 2 of 0...4, with a marker each side.
    var h = Hands(castOn: 5, markers: [2: .center, 3: .center])
    let row: [Move] = [
      .work(.knit, count: 2), .slipMarker, .work(.knit), .slipMarker, .work(.knit, count: 2), .turn,
    ]
    try h.apply(row)
    #expect(h[.left]?.things.map { $0.loop?.wale } == [4, 3, nil, 2, nil, 1, 0])
    try h.apply(row)
    #expect(h[.left]?.things.map { $0.loop?.wale } == [0, 1, nil, 2, nil, 3, 4])
  }

  // MARK: turn

  @Test func turningInTheMiddleOfARow() throws {
    // Left [0, 1], cable needle [2, 3], right [4, 5]: each needle changes hands and everything flips.
    var h = try allThree()
    try h.apply(.turn)
    #expect(wales(h.left) == [5, 4] && wales(h.right) == [1, 0])
    #expect(wales(h[cable]?.loops) == [3, 2])
    #expect(h[.left]?.tool.id == 1 && h[.right]?.tool.id == 0)
  }

  @Test(arguments: [Place.front, .back, .resting]) func aHeldToolTurnsWithTheWork(_ place: Place) throws {
    // In front becomes behind. One that's set down stays where it is.
    var h = try allThree()
    try h.apply([.put(.cableNeedle, place), .turn])
    #expect(h[cable]?.place == place.turned)
  }

  @Test(arguments: [Place.front, .back]) func theYarnTurnsWithTheWork(_ place: Place) throws {
    var h = Hands(castOn: 2)
    try h.apply([.yarn(place), .turn])
    #expect(h.yarn == place.turned && h.side == .ws)
    try h.apply(.turn)
    #expect(h.yarn == place && h.side == .rs)
  }

  // MARK: around

  @Test func goingAroundKeepsEverythingButTheNeedle() throws {
    var h = Hands(castOn: 4, markers: [0: .start])
    try h.apply([.slip(1, from: .left, to: cable), .work(.purl, count: 3), .slipMarker, .around])
    #expect(h[.left]?.things.map { $0.loop?.wale } == [nil, 0, 1, 2])  // the marker too, in the same order
    #expect(h[.right]?.things.isEmpty == true)
    #expect(wales(h[cable]?.loops) == [3])
    #expect(h.side == .rs && h.yarn == .front)  // she didn't turn: still where the purls left it
    #expect(h[.left]?.tool.id == 0)
  }

  @Test func everyRoundStartsWithTheSameStitch() throws {
    var h = Hands(castOn: 3)
    for round in 1...3 {
      try h.apply(.work(.knit, color: round))
      #expect(h.right == [Loop(stitch: .knit, color: round, wale: 2)])
      try h.apply([.work(.knit, count: 2, color: round), .around])
    }
    #expect(wales(h.left) == [0, 1, 2])
  }

  // MARK: several moves

  @Test func aListIsItsMovesInOrderUpToARefusal() throws {
    let moves: [Move] = [.work(.knit), .yarn(.front), .slip(1, from: .left, to: .right), .turn]
    var list = Hands(castOn: 4)
    var single = list
    try list.apply(moves)
    for move in moves { try single.apply(move) }
    #expect(list == single)
    var stopped = Hands(castOn: 2)
    #expect(throws: DesignError.unworkable) { try stopped.apply([.work(.knit), .removeMarker, .work(.knit)]) }
    #expect(stopped.left.count == 1)  // the third move never happened
  }
}
#endif
