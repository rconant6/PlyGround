// What the knitter's hands hold, and what each small move does to it. Loops are listed as they sit, left to
// right as she sees them: the next loop to work is the last on the left needle, and the newest is the first on
// the right one. The counts and places are worked by hand; how each stitch is worked is common usage, to
// confirm with the knitter.
#if M10_6_H1
import Testing

@testable import PlyCore

@Suite("Hands") struct HandsTests {
  let k = Stitch.knit
  let p = Stitch.purl
  let cable = Held.tool(.cableNeedle)

  func wales(_ loops: [Loop]?) -> [Int?] { loops?.map(\.wale) ?? [] }

  /// Applies the moves and expects a refusal.
  func refuses(_ hands: Hands, _ moves: Move..., comment: Comment? = nil) {
    #expect(throws: DesignError.unworkable, comment) {
      var h = hands
      try h.apply(moves)
    }
  }

  // MARK: places and sides

  @Test func turningSwapsTheHandsAndTheFaces() {
    #expect(Place.leftHand.turned == .rightHand && Place.rightHand.turned == .leftHand)
    #expect(Place.front.turned == .back && Place.back.turned == .front)
    #expect(Place.resting.turned == .resting)  // on the table: turning the work doesn't move it
    #expect(Side.rs.turned == .ws && Side.ws.turned == .rs)
  }

  @Test func toolsHaveTheirPlainNames() {
    #expect(Tool.Kind.needle.name == "needle")
    #expect(Tool.Kind.doublePointed.name == "double-pointed needle")
    #expect(Tool.Kind.cableNeedle.name == "cable needle")
    #expect(Tool.Kind.stitchHolder.name == "stitch holder")
    #expect(Tool.Kind.wasteYarn.name == "waste yarn")
    #expect(Tool.cableNeedle.kind == .cableNeedle)
  }

  // MARK: what a stitch leaves (moved from the fabric)

  @Test func aStitchShowsItselfOverEveryPlaceItTakes() {
    #expect(k.shown == [k] && p.shown == [p] && Stitch.yo.shown == [.yo])
    #expect(Stitch.c4f.shown == times(4, [.c4f]))
    #expect(Stitch.wrap(Wrap()).shown == times(3, [.wrap(Wrap())]))
    #expect(Stitch.noStitch.shown.isEmpty)
    #expect(Stitch.kfb.shown == [p, k])  // the back loop's bump sits left of the knit, seen from the RS
  }

  @Test(arguments: StitchGroup.allCases.flatMap(\.stitches))
  func aStitchShowsAsManyAsItMakes(_ s: Stitch) {
    #expect(s.shown.count == s.span * s.produces)
  }

  // MARK: casting on

  @Test func castOnPutsEveryLoopOnTheLeftNeedle() {
    let h = Hands(castOn: 4)
    #expect(h.left == (0..<4).map { Loop(stitch: .knit, color: 0, wale: $0) })
    #expect(h.right.isEmpty)
    #expect(h.holdings.map(\.place) == [.leftHand, .rightHand])
    #expect(h.holdings.allSatisfy { $0.tool.kind == .needle })
    #expect(h.yarn == .back && h.side == .rs)
  }

  @Test func markersSitBetweenLoops() {
    // Keyed by the loop they come before; 3 is past the last one.
    let h = Hands(castOn: 3, markers: [0: .start, 2: .center, 3: .center])
    let things = h[.left]?.things ?? []
    #expect(things.count == 6)
    #expect(things.indices.filter { things[$0].loop == nil } == [0, 3, 5])
    #expect(things.first == .marker(.start))
    #expect(h.left.count == 3)  // a marker is not a loop
  }

  // MARK: working

  @Test func aKnitMovesOneLoopAcross() throws {
    var h = Hands(castOn: 3)
    try h.apply(.work(.knit))
    #expect(wales(h.left) == [0, 1])
    #expect(wales(h.right) == [2])  // the last on the left needle is worked first
    try h.apply(.work(.purl, count: 2, color: 1))
    #expect(h.left.isEmpty)
    #expect(wales(h.right) == [0, 1, 2])
    #expect(h.right.map(\.stitch) == [p, p, k])
    #expect(h.right.map(\.color) == [1, 1, 0])
  }

  @Test func aDecreaseTakesItsLoopsAndKeepsTheFirstReached() throws {
    var h = Hands(castOn: 5)
    try h.apply(.work(.k2tog))
    #expect(wales(h.left) == [0, 1, 2])
    #expect(h.right == [Loop(stitch: .k2tog, color: 0, wale: 4)])
    try h.apply(.work(.cdd))  // 3 into 1
    #expect(h.left.isEmpty && h.right.map(\.stitch) == [.cdd, .k2tog])
    #expect(wales(h.right) == [2, 4])
  }

  @Test func aYarnOverTakesNothing() throws {
    var h = Hands(castOn: 2)
    try h.apply(.work(.yo))
    #expect(h.left.count == 2)
    #expect(h.right == [Loop(stitch: .yo, color: 0, wale: nil)])
  }

  @Test func kfbLeavesTwoLoopsOnEitherSide() throws {
    var h = Hands(castOn: 1)
    try h.apply(.work(.kfb))
    #expect(h.right.map(\.stitch) == [p, k])
    // Worked on the WS and turned back, the fabric's front shows the same two.
    var ws = Hands(castOn: 1)
    try ws.apply([.slip(1, from: .left, to: .right), .turn, .work(.kfb), .turn])
    #expect(ws.left.map(\.stitch) == [p, k])
  }

  @Test func severalStitchesIntoOneLoop() throws {
    // A 5-stitch bobble's start: k1, yo, k1, yo, k1, all into the same loop.
    var h = Hands(castOn: 2)
    try h.apply(.workInOne([.knit, .yo, .knit, .yo, .knit], color: 2))
    #expect(wales(h.left) == [0])
    #expect(h.right.map(\.stitch) == [k, .yo, k, .yo, k])
    #expect(h.right.allSatisfy { $0.wale == 1 && $0.color == 2 })
  }

  @Test func passingOverLeavesTheNewest() throws {
    var h = Hands(castOn: 4)
    try h.apply([.work(.knit, count: 4), .passOver(2)])
    #expect(wales(h.right) == [0, 3])  // 0 is the newest; 1 and 2 went over it
  }

  @Test func theYarnFollowsTheStitch() throws {
    // To purl, the yarn is in front; to knit, behind. A stitch is named for its RS face, so on the WS a
    // `.knit` is purled.
    var h = Hands(castOn: 8)
    try h.apply(.work(.purl))
    #expect(h.yarn == .front)
    try h.apply(.work(.knit))
    #expect(h.yarn == .back)
    try h.apply(.work(.p2tog))
    #expect(h.yarn == .front)
    try h.apply(.turn)
    #expect(h.yarn == .back)  // the work turned around it
    try h.apply(.work(.knit))
    #expect(h.yarn == .front)
    try h.apply(.yarn(.back))
    #expect(h.yarn == .back)
  }

  // MARK: slipping and holding

  @Test func aSlippedLoopIsUnchanged() throws {
    var h = Hands(castOn: 3)
    try h.apply(.slip(2, from: .left, to: .right))
    #expect(wales(h.left) == [0] && wales(h.right) == [1, 2])
    try h.apply(.slip(1, from: .right, to: .left))
    #expect(wales(h.left) == [0, 1] && wales(h.right) == [2])
  }

  @Test func aCableNeedleComesAndGoes() throws {
    var h = Hands(castOn: 4)
    try h.apply(.slip(2, from: .left, to: cable))
    #expect(wales(h[cable]?.loops) == [2, 3])  // the same order they sat in
    #expect(h[cable]?.place == .front)  // until she puts it somewhere
    try h.apply(.put(.cableNeedle, .back))
    #expect(h[cable]?.place == .back)
    try h.apply(.work(.knit, count: 2))
    try h.apply(.work(.knit, count: 1, from: cable))
    #expect(wales(h[cable]?.loops) == [2])
    try h.apply(.work(.knit, count: 1, from: cable))
    #expect(h[cable] == nil)  // empty, so it's put down
    #expect(h.holdings.count == 2)
    #expect(wales(h.right) == [2, 3, 0, 1])
  }

  @Test func loopsGoBackFromTheCableNeedle() throws {
    // A cable with a middle: 3 slipped, then the last 1 (the leftmost) goes back.
    var h = Hands(castOn: 5)
    try h.apply(.slip(3, from: .left, to: cable))
    try h.apply(.work(.knit, count: 2))
    try h.apply(.slip(1, from: cable, to: .left))
    #expect(wales(h.left) == [2])
    #expect(wales(h[cable]?.loops) == [3, 4])
  }

  @Test func aHolderKeepsLoopsAside() throws {
    // What mitten thumbs and sleeves need: nothing written uses it yet.
    let holder = Tool(id: 7, kind: .stitchHolder)
    var h = Hands(castOn: 6)
    try h.apply([.slip(2, from: .left, to: .tool(holder)), .put(holder, .resting)])
    try h.apply([.work(.knit, count: 4), .turn])
    #expect(h[.tool(holder)]?.place == .resting)
    #expect(h[.tool(holder)]?.loops.count == 2)
    #expect(h.left.count == 4)
  }

  @Test func wrappingChangesNoLoop() throws {
    var h = Hands(castOn: 3)
    try h.apply(.slip(3, from: .left, to: cable))
    let before = h
    try h.apply(.wrap(.cableNeedle, turns: 2))
    #expect(h == before)
  }

  // MARK: markers

  @Test func markersArePlacedSlippedAndRemoved() throws {
    var h = Hands(castOn: 2, markers: [1: .center])
    try h.apply(.work(.knit))
    try h.apply(.slipMarker)
    #expect(h[.right]?.things.first == .marker(.center))
    try h.apply(.placeMarker(.start))
    #expect(h[.right]?.things.prefix(2) == [.marker(.start), .marker(.center)])
    try h.apply([.work(.knit), .turn, .work(.knit), .removeMarker])
    #expect(h[.left]?.things.count == 2)  // the center marker and the first loop
    #expect(h.right.count == 1)
  }

  // MARK: turning and going around

  @Test func turningReversesTheNeedles() throws {
    var h = Hands(castOn: 3)
    try h.apply([.work(.knit, count: 3), .turn])
    #expect(wales(h.left) == [2, 1, 0])  // the one worked last, 0, is reached first
    #expect(h.right.isEmpty)
    #expect(h.side == .ws)
  }

  @Test func turningTwiceChangesNothing() throws {
    var h = Hands(castOn: 5, markers: [2: .center])
    try h.apply([.slip(1, from: .left, to: cable), .work(.knit)])
    let before = h
    try h.apply([.turn, .turn])
    #expect(h[.left] == before[.left] && h[.right] == before[.right] && h[cable] == before[cable])
    #expect(h.side == before.side && h.yarn == before.yarn)
  }

  @Test func aNewRoundStartsWhereTheLastDid() throws {
    var h = Hands(castOn: 3)
    try h.apply([.work(.knit, count: 3), .around])
    #expect(wales(h.left) == [0, 1, 2])  // never turned, so the same order
    #expect(h.right.isEmpty && h.side == .rs)
  }

  // MARK: refusals, each `.unworkable`

  @Test func moreLoopsThanThereAre() {
    refuses(Hands(castOn: 1), .work(.k2tog))
    refuses(Hands(castOn: 2), .work(.knit, count: 3))
    refuses(Hands(castOn: 2), .work(.cdd))
    refuses(Hands(castOn: 0), .workInOne([.knit, .yo, .knit]))
    refuses(Hands(castOn: 2), .slip(3, from: .left, to: .right))
  }

  @Test func aMarkerInTheWay() {
    let h = Hands(castOn: 3, markers: [2: .center])  // one loop, then the marker
    refuses(h, .work(.k2tog))
    refuses(h, .slip(2, from: .left, to: .right))
    refuses(h, .work(.knit, count: 2))  // it has to be slipped first
    refuses(Hands(castOn: 1, markers: [1: .center]), .work(.knit))
  }

  @Test func aMarkerThatIsntNext() {
    refuses(Hands(castOn: 2), .slipMarker)
    refuses(Hands(castOn: 2), .removeMarker)
    refuses(Hands(castOn: 2, markers: [0: .start]), .slipMarker)
    refuses(Hands(castOn: 0), .slipMarker)
  }

  @Test func passingOverTooMany() {
    // The one that stays needs to be there too.
    refuses(Hands(castOn: 3), .work(.knit, count: 3), .passOver(3))
    refuses(Hands(castOn: 2, markers: [1: .center]), .work(.knit), .slipMarker, .work(.knit), .passOver(1))
  }

  @Test func goingAroundWithLoopsLeft() {
    refuses(Hands(castOn: 2), .work(.knit), .around)
    refuses(Hands(castOn: 1, markers: [0: .start]), .work(.knit), .around)  // the marker counts
  }

  @Test func aToolSheIsntHolding() {
    refuses(Hands(castOn: 4), .wrap(.cableNeedle, turns: 1))
    refuses(Hands(castOn: 4), .put(.cableNeedle, .front))
    refuses(Hands(castOn: 4), .work(.knit, from: cable))
    refuses(Hands(castOn: 4), .slip(1, from: cable, to: .left))
  }

  @Test func placesThatDontMakeSense() {
    let holding: Move = .slip(1, from: .left, to: cable)
    refuses(Hands(castOn: 2), holding, .put(.cableNeedle, .leftHand))
    refuses(Hands(castOn: 2), holding, .put(.cableNeedle, .rightHand))
    refuses(Hands(castOn: 2), .yarn(.leftHand))
    refuses(Hands(castOn: 2), .yarn(.resting))
  }

  @Test func slipsThatGoNowhere() {
    let other = Tool(id: 9, kind: .stitchHolder)
    refuses(Hands(castOn: 2), .slip(1, from: .left, to: .left))
    refuses(Hands(castOn: 2), .slip(1, from: .left, to: cable), .slip(1, from: cable, to: .tool(other)))
  }

  @Test func workingFromTheRightNeedle() {
    refuses(Hands(castOn: 2), .work(.knit), .work(.knit, from: .right))
  }

  @Test(arguments: [Stitch.c4f, .bobble(Bobble()), .wrap(Wrap()), .slip, .noStitch])
  func whatTakesMoreThanOneMove(_ s: Stitch) {
    #expect(!s.isOneMove)
    refuses(Hands(castOn: 8), .work(s))
  }

  @Test func theRestAreOneMove() {
    for s in Stitch.simple where s != .slip && s != .noStitch { #expect(s.isOneMove, "\(s)") }
    // Named for the RS: these three are the purls.
    #expect(Stitch.simple.filter(\.isPurled).count == 3)
    #expect(p.isPurled && Stitch.p2tog.isPurled && Stitch.ssp.isPurled)
  }
}
#endif
