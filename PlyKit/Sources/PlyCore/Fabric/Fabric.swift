//
//  Fabric.swift
//  PlyKit
//
//  Created by Randy Conant on 12/13/26.
//

/// The finished piece as seen from the right side: every stitch the knitter makes, row by row, at
/// the gauge's size. Knitting knowledge only: which stitch shows where. How it's drawn is PlyRender's.
public struct Fabric: Hashable, Sendable {
  public let rows: [[ColorStitch]]  // cast-on first; each row left -> right as seen from the RS; never .noStitch
  public let stitchCm: Double  // one stitch's width: 10 / stitchesPer10cm
  public let rowCm: Double  // one row's height: 10 / rowsPer10cm

  /// The most stitches in any row (the piece's width in stitches).
  public var widest: Int {
    rows.lazy.map(\.count).max() ?? 0
  }
  /// The number of stitches in the piece.
  public var stitchCount: Int { rows.reduce(0) { $0 + $1.count } }

  /// The widest row's width.
  public var widthCm: Double { Double(widest) * stitchCm }
  /// Every row's height, cast-on to top.
  public var heightCm: Double { Double(rows.count) * rowCm }

  /// Rows as they show from the RS (see `rows`), at the size the gauge gives a stitch.
  public init(rows: [[ColorStitch]], gauge: Gauge) {
    self.rows = rows
    self.rowCm = gauge.heightCm(ofRows: 1)
    self.stitchCm = gauge.stitchWidthCm
  }
  /// Stitches PlyCore writes itself (garter, rib, the crown), in A. Everything outside the chart is worked in
  /// the main color.
  public static func inMain(_ stitches: [Stitch]) -> [ColorStitch] {
    stitches.map({ ColorStitch($0) })
  }

  /// One chart row as it shows in the fabric: the left edge once,
  /// the box repeats times, the right edge once.
  /// No-stitch cells are left out: nothing is knit there.
  public static func chartRow(
    _ r: Int,
    of chart: Chart<some ChartCell>,
    repeats: Int,
  ) -> [ColorStitch] {
    let (left, box, right) = chart.regions

    func cells(_ cols: Range<Int>) -> [ColorStitch] {
      let units = chart.units(inRow: r, cols: cols)
      return units.flatMap { unit in unit.shown.map { ColorStitch($0, color: unit.color) } }
    }

    let repeated = cells(box)

    return cells(left)
      + Array(repeating: repeated, count: repeats).flatMap { $0 }
      + cells(right)
  }

  /// A round's stitches in worked order, turned to read left → right from the RS. A round is worked
  /// right to left as you look at the RS, so the first stitch worked is the rightmost one.
  public static func seenFromRS(round worked: [Stitch]) -> [Stitch] {
    worked.reversed()
  }
}

extension Fabric {
  /// Row r's stitches as units, each a place, or a whole cable or wrap: `cols` are places in the row, 0 at its
  /// left.
  public func units(inRow r: Int) -> [StitchUnit] {
    StitchUnit.units(of: rows[r])
  }
}
