// Step G2's tests (M6): the figure has the measured head, neck and shoulders, its head profile
// is walked by honest arc length, and the mannequin mesh is the figure's size.
import Testing
import simd

@testable import PlyRender

#if M6_G2

  @Suite("Figure")
  struct FigureTests {
    private let figure = Figure.standard

    @Test func theBrimLineIsTheHeadsCircumference() {
      let p = figure.headPoint(arc: 0)
      #expect(close(p.radius, 56 / (2 * .pi)))
      #expect(close(p.y, figure.bandY))
      #expect(close(figure.neckRadius, 36 / (2 * .pi)))
    }

    @Test func goingUpTheHeadNarrowsAndRises() {
      var last = figure.headPoint(arc: 0)
      for k in 1...100 {
        let p = figure.headPoint(arc: figure.crownArc * Float(k) / 100)
        #expect(p.radius <= last.radius + 1e-5, "arc step \(k)")
        #expect(p.y >= last.y - 1e-5, "arc step \(k)")
        last = p
      }
    }

    @Test func arcLengthIsHonest() {
      // Two points 1 cm apart in arc are 1 cm apart in space: a chord can't be longer than its arc,
      // and the dome curves gently enough that it's barely shorter.
      var s: Float = 0
      while s + 1 <= figure.crownArc {
        let a = figure.headPoint(arc: s)
        let b = figure.headPoint(arc: s + 1)
        let d = simd_distance(SIMD2(a.radius, a.y), SIMD2(b.radius, b.y))
        #expect(d <= 1 + 1e-4 && d >= 0.98, "from \(s): \(d)")
        s += 0.5
      }
    }

    @Test func theCrownArcIsAboutAThirdOfTheHead() {
      // 0.35 × 56 = 19.6: what a fitted beanie covers from the brim line to the top.
      #expect(abs(figure.crownArc / figure.headCm - 0.35) < 0.35 * 0.02, "\(figure.crownArc)")
      let top = figure.headPoint(arc: figure.crownArc + 3)
      #expect(top.radius == 0 && close(top.y, figure.topY))
      let atCrown = figure.headPoint(arc: figure.crownArc)
      #expect(
        close(atCrown.radius, 0, within: 1e-3) && close(atCrown.y, figure.topY, within: 1e-3)
      )
    }

    @Test func theShouldersRoundOverFromTheNeck() {
      #expect(figure.torsoShare(y: 0) == 0)
      #expect(figure.torsoShare(y: 5) == 0)
      #expect(figure.torsoShare(y: -Figure.shoulderDrop) == 1)
      #expect(figure.torsoShare(y: -30) == 1)
      var last: Float = 0
      for k in 0...40 {
        let s = figure.torsoShare(y: -Float(k) * 0.25)
        #expect(s >= last && s <= 1)
        last = s
      }
      #expect(close(figure.torsoFrontZ(y: -20), figure.chestDepthCm / 2))
    }

    @Test func theMannequinIsTheFiguresSize() {
      let (lo, hi) = Mannequin.mesh(figure).bounds
      #expect(
        close(lo.x, -figure.shoulderCm / 2, within: 1e-3)
          && close(hi.x, figure.shoulderCm / 2, within: 1e-3)
      )
      #expect(
        close(lo.z, -figure.chestDepthCm / 2, within: 1e-3)
          && close(hi.z, figure.chestDepthCm / 2, within: 1e-3)
      )
      #expect(close(lo.y, -figure.torsoCm, within: 1e-3))
      #expect(close(hi.y, figure.topY, within: 1e-3))
    }

    @Test func aBiggerHeadIsWiderAndTaller() {
      let small = Figure(headCm: 50)
      let big = Figure(headCm: 60)
      #expect(small.headRadius < big.headRadius)
      #expect(small.topY < big.topY)
      // The rest of the figure is standard either way.
      #expect(small.neckCm == big.neckCm && small.shoulderCm == big.shoulderCm)
    }
  }

#endif
