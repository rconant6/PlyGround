// Gauge: stitches and rows per 10 cm, swatch math, yardage.

/// Stitches and rows in 10 cm of fabric: everything sizes from this.
public struct Gauge: Hashable, Codable, Sendable {
  public var stitchesPer10cm: Double
  public var rowsPer10cm: Double

  /// Yarn in one stitch's loop ÷ the stitch's width: a stitch takes about six times its own width in yarn.
  /// An estimate. TODO: calibrate
  public static let loopFactor = 6.0
  /// 10% more yarn than the stitches need, so a project doesn't run short (to confirm).
  public static let yardageBuffer = 1.10

  /// Memberwise, unchecked: call `validate()` before trusting it.
  /// (Writing any init yourself removes the free memberwise one, and it
  /// would be `internal` anyway; a `public` type needs a `public` init.)
  public init(stitchesPer10cm: Double, rowsPer10cm: Double) {
    self.stitchesPer10cm = stitchesPer10cm
    self.rowsPer10cm = rowsPer10cm
  }

  /// From a measured swatch: counts over a width and height in cm. Throws .invalidGauge for a
  /// count or size that isn't above 0, or a gauge out of range.
  public init(
    swatchStitches: Double,
    swatchRows: Double,
    widthCm: Double,
    heightCm: Double,
  ) throws(DesignError) {
    let inputs = [swatchStitches, swatchRows, widthCm, heightCm]
    guard inputs.allSatisfy({ $0.isFinite && $0 > 0 }) else { throw .invalidGauge }

    self.init(
      stitchesPer10cm: swatchStitches / widthCm * 10,
      rowsPer10cm: swatchRows / heightCm * 10,
    )
    try validate()
  }

  /// Both values finite and in (0, 100]: 100 is far finer than lace, about 36 stitches per 10 cm.
  public func validate() throws(DesignError) {
    let ok = 0.0...100.0
    guard ok.contains(stitchesPer10cm), stitchesPer10cm > 0,
      ok.contains(rowsPer10cm), rowsPer10cm > 0
    else { throw .invalidGauge }
  }

  /// Stitches across `cm`. Unrounded; the templates decide how to round.
  public func stitches(forCm cm: Double) -> Double { cm * stitchesPer10cm / 10 }
  /// Rows up `cm`, unrounded.
  public func rows(forCm cm: Double) -> Double { cm * rowsPer10cm / 10 }

  /// The width of n stitches side by side.
  public func widthCm(ofStitches n: Int) -> Double { Double(n) * 10 / stitchesPer10cm }
  /// The height of n rows.
  public func heightCm(ofRows n: Int) -> Double { Double(n) * 10 / rowsPer10cm }

  /// Centimeters per stitch.
  public var stitchWidthCm: Double { 10 / stitchesPer10cm }

  /// Yarn for `n` stitches, in meters, with the buffer.
  public func meters(forStitches n: Int) -> Double {
    Double(n) * stitchWidthCm * Self.loopFactor / 100 * Self.yardageBuffer
  }
  /// Yarn carried behind `n` stitches, in meters, with the buffer. A float lies flat behind the stitches it
  /// skips, about one stitch width each; its slack is in the buffer (to confirm).
  public func meters(carrying n: Int) -> Double {
    Double(n) * stitchWidthCm / 100 * Self.yardageBuffer
  }
}
