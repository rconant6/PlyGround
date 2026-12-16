// Step D1's tests (M6): each template's mesh sits where it should on the standard figure, its
// texture coordinates stay in the fabric and read left to right, and the scene gathers it all.
// The pieces are PlyCore's real standard hat, cowl and scarf, in the default materials.
import PlyCore
import Testing
import simd

@testable import PlyRender

#if M6_D1

  @Suite("Drapes")
  struct DrapeTests {
    private let figure = Figure.standard
    private let ring = PieceMesh.columns + 1  // vertices in one ring, the seam's twin included

    /// Vertex j of ring (or grid row) k.
    private func at(_ m: Mesh, _ k: Int, _ j: Int, width: Int? = nil) -> ModelVertex {
      m.vertices[k * (width ?? ring) + j]
    }
    /// How far a point is from the body's axis, seen from above.
    private func radius(_ p: SIMD3<Float>, around center: SIMD2<Float> = .zero) -> Float {
      simd_distance(SIMD2(p.x, p.z), center)
    }

    // MARK: the hat

    @Test func theHatsBrimSitsOnTheBrimLineStretchedOntoTheHead() throws {
      let (fabric, plan) = try piece(.standard(.hat))
      let m = PieceMesh.make(fabric: fabric, plan: plan, figure: figure)
      // Negative ease: the brim is knitted smaller than the head, so it's the head's width, not its own.
      #expect(Double(fabric.rows[0].count) * fabric.stitchCm < Double(figure.headCm))
      for j in 0..<PieceMesh.columns {
        let p = at(m, 0, j).position
        #expect(close(p.y, figure.bandY, within: 1e-4))
        #expect(close(radius(p), figure.headRadius + PieceMesh.thickness, within: 1e-3))
      }
    }

    @Test func everyRingIsAtLeastAsWideAsTheHead() throws {
      let (fabric, plan) = try piece(.standard(.hat))
      let m = PieceMesh.make(fabric: fabric, plan: plan, figure: figure)
      for k in 0...fabric.rows.count {
        let s = Float(k) * Float(fabric.rowCm)
        let head = s <= figure.crownArc ? figure.headPoint(arc: s).radius : 0
        for j in stride(from: 0, to: PieceMesh.columns, by: 8) {
          #expect(radius(at(m, k, j).position) >= head + PieceMesh.thickness - 1e-3, "ring \(k)")
        }
      }
    }

    @Test func theHatClosesToAPointOnTop() throws {
      let (fabric, plan) = try piece(.standard(.hat))
      let m = PieceMesh.make(fabric: fabric, plan: plan, figure: figure)
      let top = at(m, fabric.rows.count + 1, 0).position
      #expect(close(top.x, 0) && close(top.z, 0))
      let below = m.vertices.prefix((fabric.rows.count + 1) * ring)
      #expect(below.allSatisfy { $0.position.y < top.y })
    }

    @Test func eachRingWrapsItsOwnRoundsStitches() throws {
      let (fabric, plan) = try piece(.standard(.hat))
      let m = PieceMesh.make(fabric: fabric, plan: plan, figure: figure)
      var lastV: Float = 2
      for k in 0..<fabric.rows.count {
        let start = at(m, k, 0).uv
        let end = at(m, k, PieceMesh.columns).uv
        // j = 0 is the round's right edge in the texture, j = columns its left: its stitches, centered.
        let span = Float(Double(fabric.rows[k].count) * fabric.stitchCm / fabric.widthCm)
        #expect(close(start.x - end.x, span, within: 1e-4), "round \(k)")
        #expect(close((start.x + end.x) / 2, 0.5, within: 1e-4))
        // v: 1 at the cast-on, falling toward the top.
        #expect(start.y < lastV)
        lastV = start.y
      }
      #expect(at(m, 0, 0).uv.y == 1)
    }

    // MARK: the cowl

    /// The cowl's center seen from above: pushed forward until its back touches the neck.
    private func cowlCenter(_ fabric: Fabric) -> SIMD2<Float> {
      let r = max(Float(fabric.widthCm) / (2 * .pi), figure.neckRadius + PieceMesh.thickness)
      return SIMD2(0, -(figure.neckRadius + PieceMesh.thickness) + r)
    }

    @Test func theCowlsBottomIsItsKnittedCircumference() throws {
      let (fabric, plan) = try piece(.standard(.cowl))
      let m = PieceMesh.make(fabric: fabric, plan: plan, figure: figure)
      var around: Float = 0
      for j in 0..<PieceMesh.columns {
        let a = at(m, 0, j).position
        let b = at(m, 0, j + 1).position
        around += simd_distance(SIMD2(a.x, a.z), SIMD2(b.x, b.z))
      }
      #expect(abs(around / Float(fabric.widthCm) - 1) < 0.01, "\(around) vs \(fabric.widthCm)")
    }

    @Test func theCowlHangsFromTheBackOfTheNeck() throws {
      let (fabric, plan) = try piece(.standard(.cowl))
      let m = PieceMesh.make(fabric: fabric, plan: plan, figure: figure)
      let back = at(m, 0, 0).position
      #expect(
        close(back.x, 0) && close(back.z, -(figure.neckRadius + PieceMesh.thickness), within: 1e-4)
      )
      #expect(close(back.y, 0))
      // No part of it comes inside the neck.
      #expect(
        m.vertices.allSatisfy {
          radius($0.position) >= figure.neckRadius + PieceMesh.thickness - 1e-3
        }
      )
      // The front is where it hangs lowest.
      let lowest = m.vertices.min { $0.position.y < $1.position.y }!
      #expect(close(lowest.position.y, at(m, 0, PieceMesh.columns / 2).position.y))
      #expect(at(m, 0, PieceMesh.columns / 2).position.z > 0)
    }

    @Test func aTallCowlIsGatheredIntoFoldsThatKeepItsLength() throws {
      let (fabric, plan) = try piece(.standard(.cowl))  // 25 cm: taller than the neck
      let m = PieceMesh.make(fabric: fabric, plan: plan, figure: figure)
      let rings = m.vertices.count / ring
      // Up the back (j = 0): it stands neckHeight + 2 high ...
      let bottom = at(m, 0, 0).position
      let top = at(m, rings - 1, 0).position
      #expect(close(top.y - bottom.y, Figure.neckHeight + 2, within: 1e-3))
      // ... and the fabric's whole height is still there, in and out of the folds.
      var length: Float = 0
      for k in 1..<rings {
        length += simd_distance(at(m, k - 1, 0).position, at(m, k, 0).position)
      }
      #expect(abs(length / Float(fabric.heightCm) - 1) < 0.01, "\(length) vs \(fabric.heightCm)")
      // The folds stand out from the cowl's circle.
      let center = cowlCenter(fabric)
      let widest = m.vertices.map { radius($0.position, around: center) }.max()!
      #expect(widest > radius(bottom, around: center) + 1)
    }

    @Test func aCowlTooSmallForTheNeckIsHeldAtTheNeckWithoutFolds() throws {
      // 30 cm around (PlyCore's smallest) on a 36 cm neck, 10 cm high: no taller than it's worn.
      var spec = CowlSpec.standard
      spec.circumferenceCm = 30
      spec.heightCm = 10
      let (fabric, plan) = try piece(.cowl(spec: spec))
      let m = PieceMesh.make(fabric: fabric, plan: plan, figure: figure)
      for v in m.vertices {
        #expect(close(radius(v.position), figure.neckRadius + PieceMesh.thickness, within: 1e-3))
      }
    }

    // MARK: the scarf

    @Test func theScarfsCenterlineIsItsKnittedLength() throws {
      let (fabric, plan) = try piece(.standard(.scarf))
      let m = PieceMesh.make(fabric: fabric, plan: plan, figure: figure)
      let width = 13  // 12 across, plus the far edge
      let rows = m.vertices.count / width
      var length: Float = 0
      for i in 1..<rows {
        length += simd_distance(
          at(m, i - 1, 6, width: width).position,
          at(m, i, 6, width: width).position,
        )
      }
      #expect(abs(length / Float(fabric.heightCm) - 1) < 0.01, "\(length) vs \(fabric.heightCm)")
    }

    @Test func theScarfsMiddleIsBehindTheNeck() {
      let (p, across, half) = PieceMesh.scarfPath(0, width: 20, figure: figure)
      #expect(close(p.x, 0) && p.z < -figure.neckRadius)
      // Bunched, its width standing up.
      #expect(close(across, SIMD3(0, 1, 0)) && half < 10)
    }

    @Test func bothEndsHangDownTheFront() throws {
      let (fabric, plan) = try piece(.standard(.scarf))
      let m = PieceMesh.make(fabric: fabric, plan: plan, figure: figure)
      let width = 13
      let rows = m.vertices.count / width
      for i in [0, rows - 1] {
        let p = at(m, i, 6, width: width).position
        #expect(p.y < -Figure.shoulderDrop && p.z > 0, "end \(i): \(p)")
      }
      // One end each side.
      #expect(at(m, 0, 6, width: width).position.x < 0)
      #expect(at(m, rows - 1, 6, width: width).position.x > 0)
    }

    @Test func theScarfStaysOutsideTheChest() throws {
      let (fabric, plan) = try piece(.standard(.scarf))
      let m = PieceMesh.make(fabric: fabric, plan: plan, figure: figure)
      // Over the collarbone, where it turns flat, and all the way down the hanging ends.
      for v in m.vertices where v.position.y < 0 && v.position.y > -figure.torsoCm {
        let share = figure.torsoShare(y: v.position.y)
        let a = figure.shoulderCm / 2 * share
        let d = figure.chestDepthCm / 2 * share
        let inside = pow(v.position.x / a, 2) + pow(v.position.z / d, 2) < 1
        #expect(!inside, "\(v.position)")
      }
    }

    @Test func theChestsSurfaceIsTheTorsosFront() {
      // Straight ahead it's torsoFrontZ; at the side, 0; past the shoulders or below the bust, no body.
      #expect(close(figure.chestZ(x: 0, y: -20)!, figure.torsoFrontZ(y: -20)))
      #expect(close(figure.chestZ(x: figure.shoulderCm / 2 - 1e-3, y: -20)!, 0, within: 0.2))
      #expect(figure.chestZ(x: figure.shoulderCm, y: -20) == nil)
      #expect(figure.chestZ(x: 0, y: -figure.torsoCm - 1) == nil)
      #expect(figure.chestZ(x: 0, y: 2) == nil)  // above the neck's base: no torso
    }

    // MARK: every template

    @Test(arguments: Template.Kind.allCases)
    func everyUVIsInTheFabric(kind: Template.Kind) throws {
      let (fabric, plan) = try piece(.standard(kind))
      let m = PieceMesh.make(fabric: fabric, plan: plan, figure: figure)
      for v in m.vertices {
        #expect(
          v.uv.x >= -1e-5 && v.uv.x <= 1 + 1e-5 && v.uv.y >= -1e-5 && v.uv.y <= 1 + 1e-5,
          "\(v.uv)",
        )
      }
    }

    @Test(arguments: [Template.Kind.hat, .cowl])
    func theFrontReadsLeftToRight(kind: Template.Kind) throws {
      // From the front, the viewer's right is +x: u has to grow that way too, as in the Fabric tab.
      let (fabric, plan) = try piece(.standard(kind))
      let m = PieceMesh.make(fabric: fabric, plan: plan, figure: figure)
      let a = at(m, 1, PieceMesh.columns / 2)
      let b = at(m, 1, PieceMesh.columns / 2 + 1)
      #expect((b.uv.x - a.uv.x) * (b.position.x - a.position.x) > 0)
    }

    // MARK: the scene

    @Test func theSceneFramesThePieceAndKeepsTheFabricsGeometry() throws {
      let (fabric, plan) = try piece(.standard(.hat))
      let scene = ModelScene(
        fabric: fabric,
        plan: plan,
        palette: Palette(colors: []),
        figure: figure,
      )
      let (lo, hi) = scene.piece.bounds
      #expect(scene.lo == lo && scene.hi == hi)
      #expect(scene.fabric.size == FabricGeometry(fabric: fabric).size)
      #expect(!scene.figure.vertices.isEmpty)
    }
  }

#endif
