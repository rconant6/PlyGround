// ScarfSpec: the flat scarf template, sized from gauge and the chart into a ScarfPlan. Step P6.

///  What the knitter asks for:
///   a flat scarf with a garter border around a charted body
public struct ScarfSpec: TemplateSpec {
  public var widthCm: Double
  public var lengthCm: Double
  public var edgeStitches: Int  // garter stitches at each side
  public var borderRidges: Int  // garter ridges at each end, 2 rows each

  private static let okWidth = 5.0...300
  private static let okLength = 5.0...400
  /// Public so a form's steppers use the same limits validate() checks.
  public static let okEdgeStitches = 0...20
  public static let okBorderRidges = 0...50

  public var construction: Construction { .flat }

  public init(
    widthCm: Double = 20,
    lengthCm: Double = 150,
    edgeStitches: Int = 3,
    borderRidges: Int = 3,
  ) {
    self.widthCm = widthCm
    self.lengthCm = lengthCm
    self.edgeStitches = edgeStitches
    self.borderRidges = borderRidges
  }

  /// The init's defaults: 20 × 150 cm, 3 edge stitches, 3 ridges.
  public static let standard = ScarfSpec()

  public func validate() throws(DesignError) {

    guard Self.okWidth.contains(self.widthCm),
      Self.okLength.contains(self.lengthCm),
      Self.okEdgeStitches.contains(self.edgeStitches),
      Self.okBorderRidges.contains(self.borderRidges)
    else { throw .invalidSize }
  }

  // Three kinds of number meet here:
  //   cm      (Double)  what she asked for: widthCm, lengthCm
  //   ideal   (Double)  cm through the gauge: a fractional stitch/row count, not yet knittable
  //   counts  (Int)     whole stitches, rows and repeats: what actually gets knitted
  // The flow is cm → ideal → round to whole repeats → counts → back to cm and meters.
  // Every Int ↔ Double crossing is explicit, so each rounding point is visible.
  public func plan(body: Chart<some ChartCell>, materials: Materials) throws(DesignError) -> ScarfPlan {
    try validate()
    try materials.validate()

    // ── Across ──
    // ideal stitches for the asked width, minus the garter edges: what the chart repeats fill
    let bodySts: Double =
      materials.gauge.stitches(forCm: widthCm) - Double(2 * edgeStitches)
    // whole repeats of the chart's width, nearest; at least one so there's always a body
    let repeatsAcross: Int = max(1, Int((bodySts / Double(body.width)).rounded()))
    // Int from here on: the real cast-on is whole repeats plus the edges
    let castOn: Int = repeatsAcross * body.width + 2 * edgeStitches

    // ── Up ──
    // a garter ridge is 2 rows; this many rows at each end
    let borderRows: Int = 2 * borderRidges
    // ideal rows for the asked length, minus both borders
    let bodyRows: Double =
      materials.gauge.rows(forCm: lengthCm) - Double(2 * borderRows)
    let repeatsUp: Int = max(1, Int((bodyRows / Double(body.height)).rounded()))
    let totalRows: Int = repeatsUp * body.height + 2 * borderRows

    // ── Back to cm and yarn ──
    // the scarf as it will really come out, after rounding to whole repeats
    let knitWidthCm: Double =
      materials.gauge.widthCm(ofStitches: castOn)
    let knitLengthCm: Double =
      materials.gauge.heightCm(ofRows: totalRows)
    let yarn = YarnUse(stitches: castOn * totalRows, materials: materials)

    return ScarfPlan(
      castOn: castOn,
      repeatsAcross: repeatsAcross,
      repeatsUp: repeatsUp,
      borderRows: borderRows,
      chartHeight: body.height,
      totalRows: totalRows,
      widthCm: knitWidthCm,
      lengthCm: knitLengthCm,
      yarn: yarn,
    )
  }

  public func pattern(plan: ScarfPlan, chart: Chart<some ChartCell>) -> [String] {
    PatternWriter.scarf(spec: self, plan: plan, chart: chart)
  }

  public func fabric(plan: ScarfPlan, chart: Chart<some ChartCell>, gauge: Gauge) -> Fabric {
    Fabric.scarf(spec: self, plan: plan, chart: chart, gauge: gauge)
  }
}
