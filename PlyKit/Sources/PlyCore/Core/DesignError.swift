/// The one error every PlyCore operation throws. The app words them (DesignError+Messages).
public enum DesignError: Error, Hashable, Sendable {
  /// Stitches or rows per 10 cm not in (0, 100], or a bad swatch.
  case invalidGauge
  /// Meters per skein not in 0.1...5000, or a YarnStructure's plies, twist or diameter out of range.
  case invalidYarn
  /// A measurement, border, rib or chart size out of range.
  case invalidSize
  /// A chart cell outside the grid.
  case outOfRange
  /// A file that isn't a design or progress, or a value that won't encode.
  case unreadable
  /// A file from a newer PlyKit.
  case unsupportedVersion(Int)
  /// A crown or spread that can't be knit: too short for its crown, or more changes than the stitches
  /// allow.
  case invalidShaping
  /// A hat whose cast-on the chart's repeat forces so far past the size asked that the crown can't fit under
  /// it. `rib` is the brim it must also divide by, if there is one; `castOn` the count they force; `fitting`
  /// the nearest repeat widths that would do.
  case repeatTooWide(stitches: Int, rib: Rib?, castOn: Int, fitting: [Int])
  /// A color component outside 0...1, a palette without 1 to 8 colors, or a cell whose color isn't in it.
  case invalidColor
  /// A box outside the chart, empty or all no-stitch, a round chart with edge columns, or a growing
  /// chart whose rows don't add whole repeats.
  case invalidRepeat
  /// A move hands can't make: too few loops, a marker in the way, or a tool not held.
  case unworkable
}
