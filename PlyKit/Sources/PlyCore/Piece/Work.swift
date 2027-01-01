//
//  Work.swift
//  PlyKit
//
//  Created by Randy Conant on 12/31/26.
//

/// One part of a row.
public enum Work: Hashable, Sendable {
  case stitch(Stitch, color: Int = 0, count: Int = 1)  // by its RS name: .knit on a WS row is worked as a purl
  case plain(Int)  // n knitted as she faces them, on either side
  case group([Work], Times)  // worked over and over
  case marker  // slip the marker

  public enum Times: Hashable, Sendable {
    case exactly(Int)  // "[…] 3 times"
    case toFill(Int, gains: Int = 0)  // "*…; rep from *": the count now, and how many more on each later pass

    public func count(pass: Int) -> Int {
      return switch self {
      case .exactly(let n): n
      case .toFill(let n, let g): n + g * pass
      }
    }
  }

  public func takes(pass: Int) -> Int {
    switch self {
    case .stitch(let s, _, let n): s.consumes * s.span * n
    case .plain(let n): n
    case .group(let work, let times):
      times.count(pass: pass)
        * work.map { $0.takes(pass: pass) }
        .reduce(0, +)
    case .marker: 0
    }
  }
  public func makes(pass: Int) -> Int {
    switch self {
    case .stitch(let s, _, let n): s.produces * s.span * n
    case .plain(let n): n
    case .group(let work, let times):
      times.count(pass: pass)
        * work.map { $0.makes(pass: pass) }
        .reduce(0, +)
    case .marker: 0
    }
  }
  var reversed: Work {
    switch self {
    case .group(let w, let t): .group(w.map { $0.reversed }.reversed(), t)
    default: self
    }
  }
  var isColored: Bool {
    switch self {
    case .stitch(_, let c, _): c != 0
    case .group(let w, _): w.contains(where: { $0.isColored })
    default: false
    }
  }
  var gains: Int {
    switch self {
    case .group(_, .toFill(_, let g)): g
    default: 0
    }
  }
  func seen(on side: Side, pass: Int) -> [ColorStitch] {
    switch self {
    case .stitch(let s, let c, let n):
      Array(repeating: s.shown.map { ColorStitch($0, color: c) }, count: n).flatMap { $0 }
    case .plain(let n):
      Array(repeating: ColorStitch(side.rsFace(ofWorked: .knit)), count: n)
    case .group(let w, let t):
      // Parts are stored right to left, so reverse them to read left to right.
      Array(
        repeating: w.reversed().flatMap { $0.seen(on: side, pass: pass) },
        count: t.count(pass: pass),
      ).flatMap { $0 }
    case .marker: []
    }
  }
  func moves(on side: Side, pass: Int) -> [Move] {
    switch self {
    case .stitch(let s, let c, let n): s.moves(on: side, count: n, color: c)
    case .plain(let n): [.work(side.rsFace(ofWorked: .knit), count: n)]
    case .group(let w, let t):
      Array(
        repeating: w.flatMap { $0.moves(on: side, pass: pass) },
        count: t.count(pass: pass),
      )
      .flatMap { $0 }
    case .marker: [.slipMarker]
    }
  }
}
