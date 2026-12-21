// Shared helpers for PlyRender's tests.
import Metal
import PlyCore

/// 1 cm cells (10 sts and 10 rows per 10 cm), so every position in a geometry test is a round number.
let cmGauge = Gauge(stitchesPer10cm: 10, rowsPer10cm: 10)

/// A fabric made straight from rows, at `gauge` (default 1 cm cells), every stitch in A.
func fabric(_ rows: [[Stitch]], gauge: Gauge = cmGauge) -> Fabric {
  Fabric(rows: rows.map(Fabric.inMain), gauge: gauge)
}

/// A fabric of colored stitches (M4): each row's (stitch, color) pairs, left to right.
func fabric(colored rows: [[ColorStitch]], gauge: Gauge = cmGauge) -> Fabric {
  Fabric(rows: rows, gauge: gauge)
}

/// The Mac's own GPU. The GPU suite is skipped where there's none.
/// A function, not a global `let`, so no global holds a Metal object across isolation domains.
func systemDevice() -> MTLDevice? { MTLCreateSystemDefaultDevice() }

/// Two floats within a tolerance: camera math is Float.
func close(_ a: Float, _ b: Float, within tol: Float = 1e-4) -> Bool { abs(a - b) <= tol }

/// Two points within a tolerance, both ways.
func close(_ a: SIMD2<Float>, _ b: SIMD2<Float>, within tol: Float = 1e-4) -> Bool {
  close(a.x, b.x, within: tol) && close(a.y, b.y, within: tol)
}

/// Two 3D points within a tolerance, in every lane.
func close(_ a: SIMD3<Float>, _ b: SIMD3<Float>, within tol: Float = 1e-4) -> Bool {
  close(a.x, b.x, within: tol) && close(a.y, b.y, within: tol) && close(a.z, b.z, within: tol)
}

/// Why a test's design couldn't be knitted: a broken test, not a failing claim.
struct NoPiece: Error {}

/// A real piece, sized by PlyCore: the template's fabric and plan, in the default materials and chart.
/// M6's drape and renderer tests use these, so they test what the app will show.
func piece(_ template: Template) throws -> (fabric: Fabric, plan: Plan) {
  let derived = Design(template: template).derive()
  guard case .success(let plan) = derived.plan, let fabric = derived.fabric else { throw NoPiece() }
  return (fabric, plan)
}

/// The templates the figure can wear. M5's shawl has no model yet (ModelPane says so), so it's left out.
var drapedKinds: [Template.Kind] {
  #if M5_T1
    Template.Kind.allCases.filter { $0 != .shawl }
  #else
    Template.Kind.allCases
  #endif
}
