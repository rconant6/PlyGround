// ScarfSpec and ScarfPlan: the flat scarf template, sized from gauge and the chart. Step P6.

///  What the knitter asks for:
///   a flat scarf with a garter border around a charted body
public struct ScarfSpec: Hashable, Codable, Sendable {
  public var widthCm: Double
  public var lengthCm: Double
  public var edgeStitches: Int  // garter stitches at each side
  public var borderRidges: Int  // garter ridges at each end, 2 rows each
  public var gauge: Gauge
  public var yarn: Yarn

  private static let okWidth = 5.0...300
  private static let okLength = 5.0...400
  private static let okEdgeStitches = 0...20
  private static let okBorderRidges = 0...50

  public init(
    widthCm: Double = 20, lengthCm: Double = 150, edgeStitches: Int = 3,
    borderRidges: Int = 3, gauge: Gauge, yarn: Yarn
  ) {
    self.widthCm = widthCm
    self.lengthCm = lengthCm
    self.edgeStitches = edgeStitches
    self.borderRidges = borderRidges
    self.gauge = gauge
    self.yarn = yarn
  }

  /// Worsted at its typical gauge, 200 m skeins, and the init's defaults (20 × 150 cm, 3 edge sts, 3 ridges).
  public static let standard = ScarfSpec(
    gauge: YarnWeight.worsted.typicalGauge,
    yarn: Yarn(weight: .worsted, metersPerSkein: 200)
  )

  public func validate() throws(DesignError) {

    guard Self.okWidth.contains(self.widthCm),
      Self.okLength.contains(self.lengthCm),
      Self.okEdgeStitches.contains(self.edgeStitches),
      Self.okBorderRidges.contains(self.borderRidges)
    else { throw .invalidSize }

    try gauge.validate()
    try yarn.validate()
  }

  // Three kinds of number meet here:
  //   cm      (Double)  what she asked for: widthCm, lengthCm
  //   ideal   (Double)  cm through the gauge: a fractional stitch/row count, not yet knittable
  //   counts  (Int)     whole stitches, rows and repeats: what actually gets knitted
  // The flow is cm → ideal → round to whole repeats → counts → back to cm and meters.
  // Every Int ↔ Double crossing is explicit, so each rounding point is visible.
  public func plan(body: Chart) throws(DesignError) -> ScarfPlan {
    try validate()

    // ── Across ──
    // ideal stitches for the asked width, minus the garter edges: what the chart repeats fill
    let bodySts: Double = gauge.stitches(forCm: widthCm) - Double(2 * edgeStitches)
    // whole repeats of the chart's width, nearest; at least one so there's always a body
    let repeatsAcross: Int = max(1, Int((bodySts / Double(body.width)).rounded()))
    // Int from here on: the real cast-on is whole repeats plus the edges
    let castOn: Int = repeatsAcross * body.width + 2 * edgeStitches

    // ── Up ──
    // a garter ridge is 2 rows; this many rows at each end
    let borderRows: Int = 2 * borderRidges
    // ideal rows for the asked length, minus both borders
    let bodyRows: Double = gauge.rows(forCm: lengthCm) - Double(2 * borderRows)
    let repeatsUp: Int = max(1, Int((bodyRows / Double(body.height)).rounded()))
    let totalRows: Int = repeatsUp * body.height + 2 * borderRows

    // ── Back to cm and yarn ──
    // the scarf as it will really come out, after rounding to whole repeats
    let knitWidthCm: Double = gauge.widthCm(ofStitches: castOn)
    let knitLengthCm: Double = gauge.heightCm(ofRows: totalRows)
    // every stitch in the scarf; Int, so no rounding drift before the yardage math
    let meters: Double = gauge.meters(forStitches: castOn * totalRows)

    return ScarfPlan(
      castOn: castOn,
      repeatsAcross: repeatsAcross,
      repeatsUp: repeatsUp,
      borderRows: borderRows,
      chartHeight: body.height,
      totalRows: totalRows,
      widthCm: knitWidthCm,
      lengthCm: knitLengthCm,
      meters: meters,
      skeins: yarn.skeins(forMeters: meters)
    )
  }
}

/// What to knit: counts, the real size, and the yarn it takes
public struct ScarfPlan: Hashable, Sendable {
  public enum Row: Hashable, Sendable {
    case border
    case body(chartRow: Int)
  }

  public let castOn: Int
  public let repeatsAcross: Int
  public let repeatsUp: Int
  public let borderRows: Int  // at each end
  public let chartHeight: Int
  public let totalRows: Int
  public let widthCm: Double  // as knitted, after rounding
  public let lengthCm: Double
  public let meters: Double
  public let skeins: Int

  /// 'r' counts from the cast-on, from 0.
  public func row(at r: Int) -> Row {
    let bodyEnd = borderRows + repeatsUp * chartHeight
    guard r >= borderRows, r < bodyEnd else { return .border }
    return .body(chartRow: (r - borderRows) % chartHeight)
  }
}
