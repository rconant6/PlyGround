// DesignError: the one error every PlyCore operation throws.

public enum DesignError: Error, Hashable, Sendable {
  case invalidGauge  // stitches or rows per 10 cm not in (0, 100], or bad swatch
  case invalidYarn  // meters per skein not in (0, 5000], or a YarnStructure's plies, twist or diameter out of range
  case invalidSize  // a measurement, border or chart size out of range
  case outOfRange  // a chart cell outside the grid
  case unreadable  // a file that isn't a design
  case unsupportedVersion(Int)  // a file from a newer PlyKit
  case invalidShaping  // a crown or spread that can't be knit: too short for crown or more changes than the stitches allow
  case invalidColor  // a color that is outside of sRGB values of 0...1
  case invalidRepeat  // a box outside the chart or empty, a round chart with edge columns, // or a growing chart whose rows don't add whole repeats
}
