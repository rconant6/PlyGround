// Measure: the measurement facts PlyCore relies on (the inch, the yard, the gauge spans). Step P9.

/// Measurement facts. A namespace with no cases: it can't be created, it only holds constants.
public enum Measure {
  /// The international inch, defined in 1959 as exactly 2.54 cm. Not a measured value.
  public static let cmPerInch = 2.54

  /// The international yard, also defined in 1959: exactly 0.9144 m. Yarn is sold by length
  /// per skein (one ball): metric labels give meters, imperial ones (US, older UK) give yards.
  public static let metersPerYard = 0.9144

  /// Gauge is how many stitches and rows fit in a fixed square of knitted fabric. Knitters
  /// count it over a swatch: metric patterns and ball bands say "18 sts = 10 cm"...
  public static let metricGaugeSpanCm = 10.0

  /// ...and imperial ones (US, older UK) say "18 sts = 4 in". That is each system's habit, not the same length.
  public static let imperialGaugeSpanInches = 4.0

  /// 4 in is 10.16 cm, 1.6% wider than 10 cm, so an imperial square holds 1.016 times as many
  /// stitches. Computed from the definitions above, never written as 1.016, so they can't disagree.
  public static let imperialSpanPerMetricSpan =
    imperialGaugeSpanInches * cmPerInch / metricGaugeSpanCm
}
