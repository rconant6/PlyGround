// Shared helpers for PlyRender's tests.
import Metal
import PlyCore

/// 1 cm cells (10 sts and 10 rows per 10 cm), so every position in a geometry test is a round number.
let cmGauge = Gauge(stitchesPer10cm: 10, rowsPer10cm: 10)

/// A fabric made straight from rows, at `gauge` (default 1 cm cells), every stitch in A.
func fabric(_ rows: [[Stitch]], gauge: Gauge = cmGauge) -> Fabric {
  #if M4_C4
    Fabric(rows: rows.map(Fabric.inMain), gauge: gauge)
  #else
    Fabric(rows: rows, gauge: gauge)
  #endif
}

#if M4_C4
  /// A fabric of colored stitches (M4): each row's (stitch, color) pairs, left to right.
  func fabric(colored rows: [[ColorStitch]], gauge: Gauge = cmGauge) -> Fabric {
    Fabric(rows: rows, gauge: gauge)
  }
#endif

/// The Mac's own GPU. The GPU suite is skipped where there's none.
/// A function, not a global `let`, so no global holds a Metal object across isolation domains.
func systemDevice() -> MTLDevice? { MTLCreateSystemDefaultDevice() }

/// Two floats within a tolerance: camera math is Float.
func close(_ a: Float, _ b: Float, within tol: Float = 1e-4) -> Bool { abs(a - b) <= tol }

/// Two points within a tolerance, both ways.
func close(_ a: SIMD2<Float>, _ b: SIMD2<Float>, within tol: Float = 1e-4) -> Bool {
  close(a.x, b.x, within: tol) && close(a.y, b.y, within: tol)
}
