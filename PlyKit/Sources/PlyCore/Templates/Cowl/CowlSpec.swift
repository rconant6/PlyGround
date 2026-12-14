//
//  CowlSpec.swift
//  PlyKit
//
//  Created by Randy Conant on 12/10/26.
//

/// A tube worked in the round: a garter border at each edge, the chart between
public struct CowlSpec: TemplateSpec {

  public typealias Planned = CowlPlan

  public var circumferenceCm: Double  // finished size around
  public var heightCm: Double
  public var borderRidges: Int  // garter ridges at each edge; in round 1 ridge = knit + purl round

  static let okCircumference = 30.0...200  // snug ~50cm, to long double-wrap loop
  static let okHeight = 5.0...60

  public static let okBorderRidges = 0...20
  // a close cowl that sits on a collarbone TODO: confirm with use
  public static let standard = CowlSpec(circumferenceCm: 60, heightCm: 25, borderRidges: 3)

  public var construction: Construction { .round }

  public func plan(body: Chart<some ChartCell>, materials: Materials) throws(DesignError) -> CowlPlan {
    try validate()
    try materials.validate()

    let gauge = materials.gauge
    let castOn = RoundSizing.castOn(aroundCm: circumferenceCm, gauge: gauge, repeats: [body.width])
    let repeatsAround = castOn / body.width
    let borderRounds = 2 * borderRidges  // at each edge
    // ideal rounds for the asked height, minus both borders: Double until rounded to whole repeats
    let bodyRounds: Double = gauge.rows(forCm: heightCm) - Double(2 * borderRounds)
    let repeatsUp = max(1, Int((bodyRounds / Double(body.height)).rounded()))
    // Int from here on: whole rounds are what get knitted
    let totalRounds = repeatsUp * body.height + 2 * borderRounds

    // the cowl as it will really come out, after rounding to whole repeats
    let knitCircumferenceCm = gauge.widthCm(ofStitches: castOn)
    let knitHeightCm = gauge.heightCm(ofRows: totalRounds)
    let yarn = YarnUse(stitches: castOn * totalRounds, materials: materials)

    return CowlPlan(
      castOn: castOn,
      repeatsAround: repeatsAround,
      repeatsUp: repeatsUp,
      borderRounds: borderRounds,
      chartHeight: body.height,
      totalRounds: totalRounds,
      circumferenceCm: knitCircumferenceCm,
      heightCm: knitHeightCm,
      yarn: yarn,
    )
  }

  public func pattern(plan: CowlPlan, chart: Chart<some ChartCell>) -> [String] {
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
