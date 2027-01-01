//
//  Hands.swift
//  PlyKit
//
//  Created by Randy Conant on 12/31/26.
//

/// What knitter is holding: tools, the loops and markers on them, the yarn, and which face the knitter sees.
public struct Hands: Hashable, Sendable {
  public struct Holding: Hashable, Sendable {
    public let tool: Tool
    public internal(set) var place: Place  // internal(set): read anywhere, changed only in PlyCore
    public internal(set) var things: [OnTool]  // left to right as knitter faces them
    public var loops: [Loop] {
      things.compactMap(\.loop)
    }
  }

  public private(set) var holdings: [Holding]
  public private(set) var yarn: Place  // starts at .back
  public private(set) var side: Side  // starts at .rs

  /// Just cast on and turned: every loop is on the left needle, ready to work.
  /// `markers` is keyed by the loop each one sits to the left of; `stitches` itself puts one after the last loop.
  public init(castOn stitches: Int, markers: [Int: Marker] = [:]) {
    var things: [OnTool] = []
    for i in 0..<stitches {
      if let marker = markers[i] { things.append(.marker(marker)) }
      things.append(.loop(Loop(stitch: .knit, color: 0, wale: i)))
    }
    if let marker = markers[stitches] { things.append(.marker(marker)) }

    let left = Holding(tool: Tool(id: 0, kind: .needle), place: .leftHand, things: things)
    let right = Holding(tool: Tool(id: 1, kind: .needle), place: .rightHand, things: [])
    self.holdings = [left, right]
    self.yarn = .back
    self.side = .rs
  }
  public subscript(held: Held) -> Holding? {
    guard let index = index(of: held) else { return nil }
    return holdings[index]
  }
  public var left: [Loop] {
    guard let index = index(of: .left) else { return [] }
    return holdings[index].loops
  }
  public var right: [Loop] {
    guard let index = index(of: .right) else { return [] }
    return holdings[index].loops
  }

  /// Does one move, or throws `.unworkable` if real hands couldn't.
  /// A throw can leave the hands half changed, so to carry on after one, apply the move to a copy.
  ///
  /// The needles' tips meet in the middle: the next loop to work is the last thing on the left needle, and the
  /// newest loop made is the first thing (index 0) on the right.
  public mutating func apply(_ move: Move) throws(DesignError) {
    switch move {
    case .work(let s, let cnt, let color, let from):
      guard s.isOneMove, from != .right else { throw .unworkable }
      for _ in 0..<cnt {
        let taken = try take(s.consumes, from: from)
        try make(s.shown, color: color, wale: taken.first?.wale)  // a yo takes none, so nil
      }
      // A purl leaves the yarn in front. On a WS row an RS purl is worked as a knit, so it's the other way round.
      yarn = s.isPurled == (side == .rs) ? .front : .back
      putAwayEmpty()
    case .slip(let n, let from, let to):
      try slip(n, from: from, to: to)
    // The other face: left and right swap, so every tool's order flips, and front becomes back.
    case .turn:
      for i in 0..<holdings.count {
        holdings[i].place = holdings[i].place.turned
        holdings[i].things.reverse()
      }
      yarn = yarn.turned
      side = side.turned
    case .workInOne(let stitches, let color):
      let t = try take(1, from: .left)
      for stitch in stitches {
        try make(stitch.shown, color: color, wale: t[0].wale)
      }
    // Index 0 is the newest loop, which stays. 1...n are lifted over it and off.
    case .passOver(let n):
      guard n > 0, let right = index(of: .right),
        holdings[right].things.count > n,
        holdings[right].things[0...n].allSatisfy({ $0.loop != nil })
      else { throw .unworkable }
      holdings[right].things.removeSubrange(1...n)
    // The yarn goes around the loops, but none of them changes.
    case .wrap(let t, _):
      guard index(of: .tool(t)) != nil else { throw .unworkable }
    case .put(let t, let p):
      guard let i = index(of: .tool(t)),
        p != .leftHand, p != .rightHand
      else { throw .unworkable }
      holdings[i].place = p
    case .yarn(let p):
      guard p == .front || p == .back else { throw .unworkable }
      yarn = p
    case .placeMarker(let m):
      guard let i = index(of: .right) else { throw .unworkable }
      holdings[i].things.insert(.marker(m), at: 0)
    case .removeMarker:
      _ = try takeMarker()
    case .slipMarker:
      let m = try takeMarker()
      guard let i = index(of: .right) else { throw .unworkable }
      holdings[i].things.insert(m, at: 0)
    // In the round there's no turn: the loops just made are the next round's to work, same order, same side.
    case .around:
      guard let l = index(of: .left), let r = index(of: .right), holdings[l].things.isEmpty
      else { throw .unworkable }
      holdings[l].things = holdings[r].things
      holdings[r].things.removeAll()
    }
  }
  public mutating func apply(_ moves: [Move]) throws(DesignError) {
    for move in moves {
      try apply(move)
    }
  }

  private func index(of held: Held) -> Int? {
    switch held {
    case .left: holdings.firstIndex(where: { $0.place == .leftHand })
    case .right: holdings.firstIndex(where: { $0.place == .rightHand })
    case .tool(let t): holdings.firstIndex(where: { $0.tool == t })
    }
  }
  /// Takes the next `n` loops off a tool, in the order the knitter reaches them (right to left).
  /// A marker among them stops it, as it does on a real needle.
  private mutating func take(_ n: Int, from held: Held) throws(DesignError) -> [Loop] {
    guard let i = index(of: held), holdings[i].things.count >= n else { throw .unworkable }

    let last = holdings[i].things.suffix(n)
    let loops = last.compactMap(\.loop)
    guard last.count == loops.count else { throw .unworkable }
    holdings[i].things.removeLast(n)

    return Array(loops.reversed())
  }
  /// Puts new loops on the right needle. `shown` is left to right from the RS, so the WS sees it reversed.
  private mutating func make(_ shown: [Stitch], color: Int, wale: Int?) throws(DesignError) {
    guard let i = index(of: .right) else { throw .unworkable }

    let facing = side == .rs ? shown : shown.reversed()
    let loops = facing.map { OnTool.loop(Loop(stitch: $0, color: color, wale: wale)) }
    holdings[i].things.insert(contentsOf: loops, at: 0)
  }
  /// Moves `n` loops between tools without working them. They keep their order, since slipping twists nothing.
  private mutating func slip(_ n: Int, from: Held, to: Held) throws(DesignError) {
    // A tool that isn't in use yet is picked up, and held in front until a `put` says otherwise.
    if case .tool(let tool) = to, index(of: to) == nil {
      holdings.append(Holding(tool: tool, place: .front, things: []))
    }
    guard
      let a = index(of: from),
      let b = index(of: to),
      a != b,
      holdings[a].things.count >= n
    else { throw .unworkable }

    // Loops leave from the end facing the other tool: the right end going right, the left end going left.
    let rightward = from == .left || to == .right
    let leftward = from == .right || to == .left
    guard rightward || leftward else { throw .unworkable }  // two tools, neither in a hand

    let moving = rightward ? holdings[a].things.suffix(n) : holdings[a].things.prefix(n)
    guard moving.allSatisfy({ $0.loop != nil }) else { throw .unworkable }

    if rightward {
      holdings[a].things.removeLast(n)
      holdings[b].things.insert(contentsOf: moving, at: 0)
    } else {
      holdings[a].things.removeFirst(n)
      holdings[b].things.append(contentsOf: moving)
    }

    putAwayEmpty()
  }
  /// Takes the marker that's next on the left needle, and refuses if a loop is next.
  private mutating func takeMarker() throws(DesignError) -> OnTool {
    guard let index = index(of: .left), let last = holdings[index].things.last,
      last.loop == nil
    else { throw .unworkable }
    holdings[index].things.removeLast()
    return last
  }
  /// Puts down any extra tool with nothing left on it. The two needles stay in hand even when empty.
  private mutating func putAwayEmpty() {
    holdings.removeAll {
      $0.things.isEmpty && $0.place != .leftHand && $0.place != .rightHand
    }
  }
}
