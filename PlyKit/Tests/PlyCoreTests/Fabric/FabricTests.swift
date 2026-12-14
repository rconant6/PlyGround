// Step K1's tests (M3): how stitches show from the right side, and the Fabric value.
// The worked examples are on the M3 page, K1.
#if M3_K1
  import Testing
  @testable import PlyCore

  @Suite("Fabric") struct FabricTests {
    private let k = Stitch.knit
    private let p = Stitch.purl

    // MARK: Stitch.lean

    @Test func decreasesLeanTheirOwnWay() {
      #expect(Stitch.k2tog.lean == .right)
      #expect(Stitch.ssk.lean == .left)
    }

    @Test(arguments: [Stitch.knit, .purl, .yo, .noStitch])
    func nothingElseLeans(stitch: Stitch) {
      #expect(stitch.lean == nil)
    }

    // MARK: Side.rsFace

    @Test func theRightSideShowsWhatWasWorked() {
      #expect(Side.rs.rsFace(ofWorked: .knit) == .knit)
      #expect(Side.rs.rsFace(ofWorked: .purl) == .purl)
    }

    @Test func theWrongSideShowsTheOpposite() {
      // The same loop seen from the other side: a WS knit is a bump from the front.
      #expect(Side.ws.rsFace(ofWorked: .knit) == .purl)
      #expect(Side.ws.rsFace(ofWorked: .purl) == .knit)
    }

    // MARK: Rib.worked

    @Test func k2p2WorksKnitsThenPurls() {
      #expect(Rib.k2p2.worked(count: 8) == [k, k, p, p, k, k, p, p])
    }

    @Test func anUnevenRibRepeatsItsOwnWidth() {
      #expect(Rib(knit: 1, purl: 3).worked(count: 8) == [k, p, p, p, k, p, p, p])
    }

    // MARK: Fabric.seenFromRS

    @Test func aRoundReadsBackwardsFromTheFront() {
      // Worked right to left, so the first stitch worked is the rightmost.
      #expect(Fabric.seenFromRS(round: Rib.k2p2.worked(count: 8)) == [p, p, k, k, p, p, k, k])
      #expect(Fabric.seenFromRS(round: [k, k, .k2tog]) == [.k2tog, k, k])
    }

    // MARK: EvenSpread.worked

    @Test func anEvenDecreaseMakesItsCount() throws {
      // 100 → 90 in the round is *k8, k2tog; rep from * around.
      let w = try EvenSpread(from: 100, to: 90, construction: .round).worked
      #expect(w.count == 90)
      #expect(w.filter { $0 == .k2tog }.count == 10)
      #expect(w == times(10, times(8, [k]) + [.k2tog]))
    }

    @Test func aMixedDecreaseStillMakesItsCount() throws {
      // 100 → 93: gaps of 12 and 13, but always 93 stitches and 7 k2togs.
      let w = try EvenSpread(from: 100, to: 93, construction: .round).worked
      #expect(w.count == 93)
      #expect(w.filter { $0 == .k2tog }.count == 7)
    }

    @Test func anIncreaseMakesKnits() throws {
      // m1 is drawn as a plain knit until M5 (to confirm).
      let w = try EvenSpread(from: 90, to: 100, construction: .round).worked
      #expect(w == times(100, [k]))
    }

    @Test func noChangeIsAllKnit() throws {
      #expect(try EvenSpread(from: 40, to: 40, construction: .flat).worked == times(40, [k]))
    }

    // MARK: Fabric.chartRow

    @Test func seedRowsRepeatAcross() {
      #expect(Fabric.chartRow(0, of: .seed, repeats: 3) == [k, p, k, p, k, p])
      #expect(Fabric.chartRow(1, of: .seed, repeats: 2) == [p, k, p, k])
    }

    @Test func noStitchTakesNoRoom() throws {
      // A chart cell already shows the RS, so the rest go in unchanged, on either side.
      let lace = try Chart(rows: [[.yo, .knit, .ssk, .noStitch]])
      #expect(Fabric.chartRow(0, of: lace, repeats: 2) == [.yo, k, .ssk, .yo, k, .ssk])
    }

    // MARK: Fabric's size

    @Test func cellsComeFromTheGauge() {
      // 20 sts and 25 rows per 10 cm: a stitch is 0.5 cm wide, a row 0.4 cm tall.
      let f = Fabric(rows: [[k, k, k], [k]], gauge: Gauge(stitchesPer10cm: 20, rowsPer10cm: 25))
      #expect(close(f.stitchCm, 0.5, within: 1e-9))
      #expect(close(f.rowCm, 0.4, within: 1e-9))
      #expect(f.widest == 3)
      #expect(f.stitchCount == 4)
      #expect(close(f.widthCm, 1.5, within: 1e-9))
      #expect(close(f.heightCm, 0.8, within: 1e-9))
    }

    @Test func anEmptyFabricHasNoSize() {
      let f = Fabric(rows: [], gauge: testGauge)
      #expect(f.widest == 0)
      #expect(f.stitchCount == 0)
      #expect(f.widthCm == 0 && f.heightCm == 0)
    }
  }
#endif
