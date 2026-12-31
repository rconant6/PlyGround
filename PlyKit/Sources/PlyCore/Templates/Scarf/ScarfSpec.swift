// ScarfSpec: the flat scarf template, sized from gauge and the chart into a ScarfPlan.

/// What the knitter asks for: a flat scarf with a garter border around a charted body.
public struct ScarfSpec: TemplateSpec {
  public var widthCm: Double
  public var lengthCm: Double
  public var edgeStitches: Int  // garter stitches at each side
  public var borderRidges: Int  // garter ridges at each end, 2 rows each

  // sanity limits, not knitting rules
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

  /// Three kinds of number meet here:
  /// - cm (Double): what she asked for, widthCm and lengthCm
  /// - ideal (Double): cm through the gauge, a fractional stitch or row count, not yet knittable
  /// - counts (Int): whole stitches, rows and repeats, what actually gets knitted
  ///
  /// The flow is cm → ideal → round to whole repeats → counts → back to cm.
  /// Every Int ↔ Double crossing is explicit, so each rounding point is visible.
  public func plan(body: Chart<some ChartCell>, materials: Materials) throws(DesignError)
    -> ScarfPlan
  {
    try validate()
    try materials.validate()

    let w = body.repeatStitches
    guard w > 0 else { throw .invalidRepeat }

    // ── Across ──
    // ideal stitches for the asked width, minus the garter edges and the chart's own edge columns
    // (worked once per row): what the box's repeats fill
    let edges = body.castOnCount(repeats: 0)
    let bodySts: Double =
      materials.gauge.stitches(forCm: widthCm) - Double(2 * edgeStitches + edges)
    // whole repeats of the box's stitches, nearest; at least one so there's always a body
    let repeatsAcross: Int = max(1, Int((bodySts / Double(w)).rounded()))
    // Int from here on: the real cast-on is whole repeats plus the edges
    let castOn: Int = body.castOnCount(repeats: repeatsAcross) + 2 * edgeStitches

    // ── Up ──
    // a garter ridge is 2 rows; this many rows at each end
    let borderRows: Int = 2 * borderRidges
    // ideal rows for the asked length, minus both borders and the chart's set-up and finishing rows
    // (worked once each): what the box's rows repeat to fill
    let ideal: Double =
      materials.gauge.rows(forCm: lengthCm)
      - Double(2 * borderRows + body.setupRows + body.finishingRows)
    let repeatsUp: Int = max(1, Int((ideal / Double(body.box.rows.count)).rounded()))
    let bodyRows = body.bodyRowCount(passes: repeatsUp)
    let totalRows = bodyRows + 2 * borderRows

    // ── Back to cm ──
    // the scarf as it will really come out, after rounding to whole repeats
    let knitWidthCm: Double =
      materials.gauge.widthCm(ofStitches: castOn)
    let knitLengthCm: Double =
      materials.gauge.heightCm(ofRows: totalRows)

    return ScarfPlan(
      castOn: castOn,
      repeatsAcross: repeatsAcross,
      repeatsUp: repeatsUp,
      borderRows: borderRows,
      bodyRows: bodyRows,
      totalRows: totalRows,
      widthCm: knitWidthCm,
      lengthCm: knitLengthCm,
    )
  }

  public func misses(plan: ScarfPlan, chart: Chart<some ChartCell>, gauge: Gauge) -> [SizeMiss] {
    let w = chart.repeatStitches
    let ideal = gauge.stitches(forCm: widthCm)
    let chartEdges = chart.castOnCount(repeats: 0)
    let room = ideal - Double(chartEdges + 2 * edgeStitches)  // what the repeats fill

    func isClose(_ stitches: Int) -> Bool {
      SizeMiss.isClose(askedCm: widthCm, knitCm: gauge.widthCm(ofStitches: stitches))
    }
    // A repeat of `width` instead: rounded to whole repeats as plan() rounds them.
    let widths = RepeatFit.widths(near: w) { width in
      let across = max(1, Int((room / Double(width)).rounded()))
      return isClose(across * width + chartEdges + 2 * edgeStitches)
    }
    // Or this repeat, as many times as fit inside the width, with garter making up the rest.
    let across = Int(room / Double(w))
    let edges = edgeStitches + Int(((room - Double(across * w)) / 2).rounded())
    let edgesFit =
      across >= 1 && Self.okEdgeStitches.contains(edges)
      && isClose(across * w + chartEdges + 2 * edges)

    return [
      SizeMiss(
        .width,
        askedCm: widthCm,
        knitCm: plan.widthCm,
        repeatWidths: widths,
        edgeStitches: edgesFit ? edges : nil,
      ),
      SizeMiss(.length, askedCm: lengthCm, knitCm: plan.lengthCm),
    ].compactMap { $0 }
  }

  public func pattern(plan: ScarfPlan, chart: Chart<some ChartCell>) -> [PatternLine] {
    PatternWriter.scarf(spec: self, plan: plan, chart: chart)
  }

  public func fabric(plan: ScarfPlan, chart: Chart<some ChartCell>, gauge: Gauge) -> Fabric {
    Fabric.scarf(spec: self, plan: plan, chart: chart, gauge: gauge)
  }
}
