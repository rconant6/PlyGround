//
//  KnitGuide.swift
//  PlyKit
//
//  Created by Randy Conant on 12/22/26.
//

/// Every row of the piece in the order it's knit, worked out from the pattern's lines and the fabric.
/// The same for every template: it reads only which rows each line covers, never the words.
public struct KnitGuide: Hashable, Sendable {
  public let rows: [KnitRow]  // rows[i] is row i + 1
  /// Notes before the first row (the color key, the cast-on, the join), as indices into the lines.
  public let lead: [Int]
  /// Notes after the last row (the bind-off, the crown's finish), as indices into the lines.
  public let tail: [Int]

  /// How many rows the piece has.
  public var count: Int { rows.count }

  /// The row numbered `number`, or nil outside 1...count.
  public func row(_ number: Int) -> KnitRow? {
    rows.indices.contains(number - 1) ? rows[number - 1] : nil
  }

  /// The lines the knitter is reading at `row` (the row to knit next), as indices into the lines: the
  /// row's line and, on a later pass, the repeat line. At row 1, the notes before it too (the cast-on);
  /// past the last row, the notes after it (the bind-off).
  public func lines(atRow row: Int) -> [Int] {
    guard let r = self.row(row) else { return row > count ? tail : lead }
    let own = [r.line] + (r.repeatLine.map { [$0] } ?? [])
    return row == 1 ? lead + own : own
  }

  /// `lines` and `fabric` are one plan's: the lines give each row its words, the fabric its stitch count.
  public init(lines: [PatternLine], fabric: Fabric, construction: Construction) {
    let counted = lines.indices.filter { lines[$0].rows != nil }
    guard let first = counted.first, let last = counted.last else {
      self.rows = []
      self.lead = Array(lines.indices)
      self.tail = []
      return
    }
    self.lead = Array(lines.indices[..<first])
    self.tail = Array(lines.indices[(last + 1)...])

    // Each row a plain line covers, to that line. A repeat line's rows are found from these.
    var lineFor: [Int: Int] = [:]
    let repeats = counted.filter { lines[$0].repeating != nil }
    for i in counted where lines[i].repeating == nil {
      for n in lines[i].rows! { lineFor[n] = i }
    }
    let count = counted.map { lines[$0].rows!.upperBound }.max()!

    // The repeat line whose box holds row n, as a box row's first pass, if any.
    func box(holding n: Int) -> Int? {
      repeats.first { lines[$0].repeating!.contains(n) }
    }

    var rows: [KnitRow] = []
    rows.reserveCapacity(count)
    for n in 1...count {
      let line: Int
      var repeatLine: Int? = nil
      var pass: Int? = nil
      var passes: Int? = nil

      if let i = lineFor[n] {
        line = i
        if let k = box(holding: n) {
          pass = 1
          passes = 1 + lines[k].rows!.count / lines[k].repeating!.count
        }
      } else if let k = repeats.first(where: { lines[$0].rows!.contains(n) }) {
        // A later pass: the same box row, one or more passes on.
        let box = lines[k].repeating!, added = lines[k].rows!
        let h = box.count
        let offset = n - added.lowerBound
        guard let i = lineFor[box.lowerBound + offset % h] else { continue }
        line = i
        repeatLine = k
        pass = 2 + offset / h
        passes = 1 + added.count / h
      } else {
        continue  // a row no line covers: the writers' tests rule this out
      }

      // The fabric has a row per pattern row (a test checks it for every template); 0 if it ever doesn't.
      let stitches = fabric.rows.indices.contains(n - 1) ? fabric.rows[n - 1].count : 0
      rows.append(
        KnitRow(
          number: n,
          side: construction.side(ofRow: n - 1),
          line: line,
          repeatLine: repeatLine,
          pass: pass,
          passes: passes,
          chartRow: lines[line].chartRow,
          stitches: stitches,
        )
      )
    }
    self.rows = rows
  }
}
