//
//  CowlSpec.swift
//  PlyKit
//
//  Created by Randy Conant on 12/10/26.
//

/// A tube worked in the round: a garter border at each edge, the chart between.
public struct CowlSpec: TemplateSpec {

  public typealias Planned = CowlPlan

  public var circumferenceCm: Double  // finished size around
  public var heightCm: Double
  public var borderRidges: Int  // garter ridges at each edge; in round 1 ridge = knit + purl round

  static let okCircumference = 30.0...200  // snug ~50cm, to long double-wrap loop
  // sanity limits, not knitting rules: a narrow band to a deep, slouchy cowl
  static let okHeight = 5.0...60

  /// Public so a form's steppers use the same limits validate() checks.
  public static let okBorderRidges = 0...20
  /// A close cowl that sits on the collarbone. TODO: confirm with use
  public static let standard = CowlSpec(circumferenceCm: 60, heightCm: 25, borderRidges: 3)

  public var construction: Construction { .round }

  public func plan(body: Chart<some ChartCell>, materials: Materials) throws(DesignError) -> CowlPlan {
    try validate()
    try materials.validate()

    // A tube has no edges: the box must span every column, so the repeat runs all the way around.
    guard body.box.cols == 0..<body.width else { throw .invalidRepeat }
    let w = body.repeatStitches
    guard w > 0 else { throw .invalidRepeat }  // a repeat of no-stitch cells can't size

    let gauge = materials.gauge
    let castOn = RoundSizing.castOn(aroundCm: circumferenceCm, gauge: gauge, repeats: [w])
    let repeatsAround = castOn / w
    let borderRounds = 2 * borderRidges  // at each edge
    // ideal rounds for the asked height, minus both borders and the chart's set-up and finishing
    // rounds: Double until rounded to whole repeats of the box's rounds
    let ideal: Double =
      gauge.rows(forCm: heightCm)
      - Double(2 * borderRounds + body.setupRows + body.finishingRows)
    let repeatsUp = max(1, Int((ideal / Double(body.box.rows.count)).rounded()))
    // Int from here on: whole rounds are what get knitted
    let bodyRounds = body.bodyRowCount(passes: repeatsUp)
    let totalRounds = bodyRounds + 2 * borderRounds

    // the cowl as it will really come out, after rounding to whole repeats
    let knitCircumferenceCm = gauge.widthCm(ofStitches: castOn)
    let knitHeightCm = gauge.heightCm(ofRows: totalRounds)

    return CowlPlan(
      castOn: castOn,
      repeatsAround: repeatsAround,
      repeatsUp: repeatsUp,
      borderRounds: borderRounds,
      bodyRounds: bodyRounds,
      totalRounds: totalRounds,
      circumferenceCm: knitCircumferenceCm,
      heightCm: knitHeightCm,
    )
  }

  public func misses(plan: CowlPlan, chart: Chart<some ChartCell>, gauge: Gauge) -> [SizeMiss] {
    [
      SizeMiss(
        .around,
        askedCm: circumferenceCm,
        knitCm: plan.circumferenceCm,
        repeatWidths: RoundSizing.fitting(
          near: chart.repeatStitches,
          aroundCm: circumferenceCm,
          gauge: gauge,
        ),
      ),
      SizeMiss(.height, askedCm: heightCm, knitCm: plan.heightCm),
    ].compactMap { $0 }
  }

  public func pattern(plan: CowlPlan, chart: Chart<some ChartCell>) -> [PatternLine] {
    PatternWriter.cowl(spec: self, plan: plan, chart: chart)
  }

  public func validate() throws(DesignError) {
    guard Self.okCircumference.contains(self.circumferenceCm),
      Self.okHeight.contains(self.heightCm),
      Self.okBorderRidges.contains(self.borderRidges)
    else { throw .invalidSize }
  }

  public func fabric(plan: CowlPlan, chart: Chart<some ChartCell>, gauge: Gauge) -> Fabric {
    Fabric.cowl(spec: self, plan: plan, chart: chart, gauge: gauge)
  }
}
