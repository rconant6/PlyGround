//
//  ShawlSpec.swift
//  PlyKit
//
//  Created by Randy Conant on 12/21/26.
//

/// A top-down triangle shawl, flat: garter edges, the chart as one half, worked twice either side of a
/// center stitch. Sized by its depth: from the middle of the top edge to the point, once blocked.
public struct ShawlSpec: TemplateSpec {
  public typealias Planned = ShawlPlan
  public var depthCm: Double
  public var edgeStitches: Int  // garter stitches at each end of every row

  static let okDepth = 20.0...150  // a small shawlette to a large wrap (to confirm)
  // 0 lets the chart run to the row ends; more than 6 garter stitches reads as a border, not an edge (to confirm)
  public static let okEdgeStitches = 0...6
  // 60 cm deep: a mid-sized shawl; 2 garter stitches: the common edge on top-down patterns (to confirm)
  public static let standard = ShawlSpec(depthCm: 60, edgeStitches: 2)

  /// Public, because Swift's memberwise init is internal, and the app builds specs from its form.
  public init(depthCm: Double, edgeStitches: Int) {
    self.depthCm = depthCm
    self.edgeStitches = edgeStitches
  }

  public var construction: Construction { .flat }
  // The only template whose rows widen: the chart's increases must add whole repeats (ChartIssue checks it).
  public var growth: Growth { .growing }

  public func validate() throws(DesignError) {
    guard Self.okDepth.contains(depthCm), Self.okEdgeStitches.contains(edgeStitches) else {
      throw .invalidSize
    }
  }

  public func plan(body chart: Chart<some ChartCell>, materials: Materials) throws(DesignError)
    -> ShawlPlan
  {
    try validate()
    try materials.validate()
    let gauge = materials.gauge

    // The repeat. Over one pass of the box, each half grows by `grown` stitches, which must be whole
    // repeats: the next pass works the box that many more times. box.rows is half-open, so its last
    // row is upperBound - 1.
    let repeatWidth = chart.repeatStitches
    let boxBottom = chart.box.rows.lowerBound
    let boxTop = chart.box.rows.upperBound - 1
    let grown = chart.produced(inRow: boxTop) - chart.consumed(inRow: boxBottom)
    guard repeatWidth > 0, grown > 0, grown.isMultiple(of: repeatWidth) else {
      throw .invalidRepeat  // the chart's .growthNotWhole issue tells the knitter why
    }
    let added = grown / repeatWidth  // repeats each half gains per pass

    // The cast-on: edge, half, center, half, edge. One center stitch makes the spine.
    let castOnHalf = chart.castOnCount(repeats: 1)
    let castOn = 2 * castOnHalf + 2 * edgeStitches + 1

    // How far one row moves down the spine, once blocked. Each half is a triangle hinged at the
    // spine: a row adds one row's height and widens by `perRow` stitches, half of which goes to each
    // side of the slant, so one row is the hypotenuse of a small right triangle (to confirm against
    // a real blocked shawl).
    let boxHeight = chart.box.rows.count
    let perRow = Double(grown) / Double(boxHeight)  // stitches a half gains per row, on average
    let rowCm = gauge.heightCm(ofRows: 1)
    let outCm = perRow * gauge.stitchWidthCm / 2
    let stepCm = (rowCm * rowCm + outCm * outCm).squareRoot()

    // Passes: as many times through the box as fill the depth, after the setup and finishing rows.
    let rowsWanted = depthCm / stepCm
    let boxRowsWanted = rowsWanted - Double(chart.setupRows) - Double(chart.finishingRows)
    let passes = max(1, Int((boxRowsWanted / Double(boxHeight)).rounded()))
    let totalRows = chart.bodyRowCount(passes: passes)

    // The last row worked: the chart's top row if it has finishing rows, else the box's top. By the
    // last pass, each half holds the first pass's one repeat plus `added` for every pass after it.
    let lastRow = chart.finishingRows > 0 ? chart.height - 1 : boxTop
    let finalRepeats = 1 + added * (passes - 1)
    let finalHalf = chart.producedCount(row: lastRow, repeats: finalRepeats)
    let finalStitches = 2 * finalHalf + 2 * edgeStitches + 1

    // The size, blocked. A half is a right triangle with legs as tall as the knitting and half as
    // wide as its last row; its slanted side is the spine. The two halves meet at a right angle at
    // the top, so the top edge is twice the spine (to confirm).
    let heightCm = gauge.heightCm(ofRows: totalRows)
    let halfWidthCm = gauge.widthCm(ofStitches: finalHalf) / 2
    let spineCm = (heightCm * heightCm + halfWidthCm * halfWidthCm).squareRoot()

    return ShawlPlan(
      castOn: castOn,
      edgeStitches: edgeStitches,
      passes: passes,
      added: added,
      totalRows: totalRows,
      finalStitches: finalStitches,
      spineCm: spineCm,
      wingspanCm: 2 * spineCm,
    )
  }

  public func misses(plan: ShawlPlan, chart: Chart<some ChartCell>, gauge: Gauge) -> [SizeMiss] {
    // Only the depth is asked for, and it comes from whole passes of the rows: no repeat width helps.
    [SizeMiss(.depth, askedCm: depthCm, knitCm: plan.spineCm)].compactMap { $0 }
  }

  public func pattern(plan: ShawlPlan, chart: Chart<some ChartCell>) -> [PatternLine] {
    PatternWriter.shawl(spec: self, plan: plan, chart: chart)
  }

  public func fabric(plan: ShawlPlan, chart: Chart<some ChartCell>, gauge: Gauge) -> Fabric {
    Fabric.shawl(spec: self, plan: plan, chart: chart, gauge: gauge)
  }
}
