//
//  HatSpec.swift
//  PlyKit
//
//  Created by Randy Conant on 12/12/26.
//

/// A beanie: rib brim, chart body, wedge crown, all in the round.
public struct HatSpec: TemplateSpec {

  public typealias Planned = HatPlan

  public var headCm: Double  // the head's circumference, around the forehead
  public var easePercent: Int  // negative: knit smaller than the head so it grips
  public var heightCm: Double  // brim edge to crown top, as worn
  public var brimCm: Double  // 0 = no brim
  public var rib: Rib
  public var crownSections: Int  // wedges the crown decreases in

  static let okHead = 30.0...70  // newborn (~33 cm) to a large adult (~64 cm)
  public static let okEase = -25...0  // hats aren't knit bigger than the head
  // sanity limits, not knitting rules
  static let okHeight = 10.0...35
  static let okBrim = 0.0...15
  public static let okSections = 4...12
  /// An adult's beanie: a 56 cm head, 10% negative ease, a k2, p2 brim and 8 crown wedges (to confirm).
  public static let standard = HatSpec(
    headCm: 56,
    easePercent: -10,
    heightCm: 21,
    brimCm: 5,
    rib: .k2p2,
    crownSections: 8,
  )

  public var construction: Construction { .round }
  /// The circumference to knit: the head's, less the ease.
  public var targetCm: Double { headCm * (1 + Double(easePercent) / 100.0) }

  public func plan(body: Chart<some ChartCell>, materials: Materials) throws(DesignError) -> HatPlan {
    try validate()
    try materials.validate()
    let g = materials.gauge

    // A tube has no edges: the box must span every column, so the repeat runs all the way around.
    guard body.box.cols == 0..<body.width else { throw .invalidRepeat }
    let w = body.repeatStitches
    guard w > 0 else { throw .invalidRepeat }  // a repeat of no-stitch cells can't size

    let repeats = brimCm > 0 ? [w, rib.repeatWidth] : [w]
    let castOn = RoundSizing.castOn(aroundCm: targetCm, gauge: g, repeats: repeats)
    let brimRounds = Int(g.rows(forCm: brimCm).rounded())

    let crown = try HatSpec.makeCrown(from: castOn, sections: crownSections)
    let crownCm = g.heightCm(ofRows: crown.rounds)

    let underCrownCm = heightCm - g.heightCm(ofRows: brimRounds)
    let bodyCm = underCrownCm - crownCm
    guard bodyCm > 0 else {
      // Is it the height, or the repeat? The stitches the size alone asks for would leave room for a body
      // only if it's the repeat that made the crown so tall.
      let ideal = Int(g.stitches(forCm: targetCm).rounded())
      if castOn > ideal, let own = try? HatSpec.makeCrown(from: ideal, sections: crownSections),
        underCrownCm - g.heightCm(ofRows: own.rounds) > 0
      {
        throw .repeatTooWide(
          stitches: w,
          rib: brimCm > 0 ? rib : nil,
          castOn: castOn,
          fitting: fittingRepeats(near: w, gauge: g),
        )
      }
      throw .invalidShaping
    }
    // the box's rounds repeat to fill the body; set-up and finishing rounds are worked once each
    let ideal = g.rows(forCm: bodyCm) - Double(body.setupRows + body.finishingRows)
    let repeatsUp = max(1, Int((ideal / Double(body.box.rows.count)).rounded()))
    let bodyRounds = body.bodyRowCount(passes: repeatsUp)
    let totalRounds = brimRounds + bodyRounds + crown.rounds
    let circumferenceCm = g.widthCm(ofStitches: castOn)
    let heightCm = g.heightCm(ofRows: totalRounds)

    return HatPlan(
      castOn: castOn,
      brimRounds: brimRounds,
      repeatsAround: castOn / w,
      repeatsUp: repeatsUp,
      bodyRounds: bodyRounds,
      totalRounds: totalRounds,
      crown: crown,
      circumferenceCm: circumferenceCm,
      heightCm: heightCm,
      crownCm: crownCm,
    )
  }

  /// The repeat widths nearest `width` that this head and brim suit.
  private func fittingRepeats(near width: Int, gauge: Gauge) -> [Int] {
    RoundSizing.fitting(
      near: width,
      aroundCm: targetCm,
      gauge: gauge,
      rib: brimCm > 0 ? rib.repeatWidth : 1,
    )
  }

  public func misses(plan: HatPlan, chart: Chart<some ChartCell>, gauge: Gauge) -> [SizeMiss] {
    [
      SizeMiss(
        .around,
        askedCm: targetCm,
        knitCm: plan.circumferenceCm,
        repeatWidths: fittingRepeats(near: chart.repeatStitches, gauge: gauge),
      ),
      SizeMiss(.height, askedCm: heightCm, knitCm: plan.heightCm),
    ].compactMap { $0 }
  }

  public func pattern(plan: HatPlan, chart: Chart<some ChartCell>) -> [PatternLine] {
    PatternWriter.hat(spec: self, plan: plan, chart: chart)
  }

  public func validate() throws(DesignError) {
    guard Self.okHead.contains(self.headCm),
      Self.okEase.contains(self.easePercent),
      Self.okHeight.contains(self.heightCm),
      Self.okBrim.contains(self.brimCm),
      Self.okSections.contains(self.crownSections)
    else { throw .invalidSize }
    try rib.validate()  // the rib checks its own counts (k0 p2 has no knit column)
  }

  /// The crown from n stitches: a setup round down to a multiple of s when n isn't one, then decrease and plain
  /// rounds in turn, ending on a decrease. Throws .invalidShaping with fewer than 2 stitches a section.
  private static func makeCrown(from n: Int, sections s: Int) throws(DesignError) -> HatPlan.Crown {
    let start = n - n % s
    let setup = start == n ? nil : try EvenSpread(from: n, to: start, construction: .round)
    let k = start / s
    guard k >= 2 else { throw .invalidShaping }
    let decreaseRounds = k - 1
    let plainRounds = k - 2
    let rounds = (setup == nil ? 0 : 1) + decreaseRounds + plainRounds

    var stitchesMade = (setup == nil ? 0 : start)
    for j in stride(from: k - 1, through: 1, by: -1) {
      stitchesMade += s * j
      if j > 1 { stitchesMade += s * j }
    }

    return HatPlan.Crown(
      setup: setup,
      sections: s,
      perSection: k,
      rounds: rounds,
      stitchesMade: stitchesMade,
    )
  }

  public func fabric(plan: HatPlan, chart: Chart<some ChartCell>, gauge: Gauge) -> Fabric {
    Fabric.hat(spec: self, plan: plan, chart: chart, gauge: gauge)
  }
}
