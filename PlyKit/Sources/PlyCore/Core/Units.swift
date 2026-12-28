// Units: display units (metric or imperial). Converts what's stored (cm, gauge per 10 cm,
// meters) for showing, and back for storing. Built on Measure.
//
// PlyCore stores cm and owns every conversion. The app only chooses which Units to show
// and calls these functions; an app that converts by itself is outside PlyCore's guarantees.

/// Display units. The design is always stored in cm, gauge per 10 cm and yarn in meters;
/// these convert for showing and back for storing. Every `store` undoes its `show` with the
/// same constant, so a value shown and committed unchanged comes back as the same stored value.
/// The app saves the choice by raw value ("metric", "imperial"): renaming a case resets it.
/// metric: cm, meters, gauge per 10 cm. imperial: inches, yards, gauge per 4 in.
public enum Units: String, CaseIterable, Sendable {
  case metric, imperial

  // MARK: lengths: width, length

  /// cm → this unit
  public func show(_ cm: Double) -> Double {
    switch self {
    case .metric: cm
    case .imperial: cm / Measure.cmPerInch
    }
  }

  /// this unit → cm
  public func store(_ value: Double) -> Double {
    switch self {
    case .metric: value
    case .imperial: value * Measure.cmPerInch
    }
  }

  /// The unit's name after a length.
  public var lengthLabel: String {
    switch self {
    case .metric: "cm"
    case .imperial: "in"
    }
  }

  // MARK: gauge: stitches and rows per square

  /// The square a gauge is counted over, as the form labels it.
  public var gaugeSpan: String {
    switch self {
    case .metric: "10 cm"
    case .imperial: "4 in"
    }
  }

  /// Per 10 cm → per this unit's span. The 4 in square is wider, so it shows more stitches.
  public func showGauge(_ per10cm: Double) -> Double {
    switch self {
    case .metric: per10cm
    case .imperial: per10cm * Measure.imperialSpanPerMetricSpan
    }
  }

  /// Per this unit's span → per 10 cm (what Gauge stores).
  public func storeGauge(_ value: Double) -> Double {
    switch self {
    case .metric: value
    case .imperial: value / Measure.imperialSpanPerMetricSpan
    }
  }

  // MARK: yarn: meters per skein, total yardage
  // Inches mode pairs with yards, not feet: knitters never measure yarn in feet.

  /// meters → meters or yards
  public func showYarn(_ meters: Double) -> Double {
    switch self {
    case .metric: meters
    case .imperial: meters / Measure.metersPerYard
    }
  }

  /// meters or yards typed in the form → meters, for Yarn.metersPerSkein
  public func storeYarn(_ value: Double) -> Double {
    switch self {
    case .metric: value
    case .imperial: value * Measure.metersPerYard
    }
  }

  /// The unit's name after a yarn length.
  public var yarnLabel: String {
    switch self {
    case .metric: "m"
    case .imperial: "yd"
    }
  }
}
