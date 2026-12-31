// The fabric keeps its cables, bobbles and wraps: what a row holds, how it reads back as whole stitches, the
// face each place shows, and the yarn they add. Counts and places are worked by hand.
#if M10_5_S3
import Testing

@testable import PlyCore

@Suite("Fabric units") struct FabricUnitTests {
  private let k = Stitch.knit
  private let p = Stitch.purl
  private let mb5 = Stitch.bobble(Bobble())
  private let w3 = Stitch.wrap(Wrap())
  private let lpc = Stitch.cable(Cable(over: 2, under: 1, cross: .front, purled: true))
  private let rpc = Stitch.cable(Cable(over: 2, under: 1, cross: .back, purled: true))
  private let held = Stitch.cable(Cable(over: 2, middle: 1, under: 2, cross: .back, purled: true))

  private func unit(_ s: Stitch, broken: Bool = false) -> StitchUnit {
    StitchUnit(cols: 0..<(broken ? 1 : s.span), stitch: s, color: 0, broken: broken)
  }

  // MARK: what a unit puts in the row

  @Test func eachPlaceHoldsTheStitchItself() {
    #expect(unit(held).shown == times(5, [held]))
    #expect(unit(w3).shown == [w3, w3, w3])
    #expect(unit(mb5).shown == [mb5])
    #expect(unit(.kfb).shown == [p, k])  // still two plain stitches
    #expect(unit(.noStitch).shown.isEmpty)
  }

  @Test func aBrokenOneIsAKnit() {
    // Otherwise the leftovers could join up with the next repeat into a cable nobody made.
    #expect(unit(held, broken: true).shown == [k])
    #expect(unit(w3, broken: true).shown == [k])
  }

  // MARK: what each place looks like

  @Test func aCablesFacesAreWhereItsStrandsEndUp() {
    #expect(unit(lpc).faces == [k, k, p])  // the pair moved left, the purl passed to its right
    #expect(unit(rpc).faces == [p, k, k])
    #expect(unit(held).faces == [k, k, p, k, k])  // only the middle one is purled
    #expect(unit(.c4f).faces == times(4, [k]))
    // 3 over 1 with 2 held, purled: the top 3 end at the left, then the middle, then the lower 1.
    let uneven = Stitch.cable(Cable(over: 3, middle: 2, under: 1, cross: .front, purled: true))
    #expect(unit(uneven).faces == [k, k, k, p, p, k])
  }

  @Test func theRestLookPlain() {
    #expect(unit(mb5).faces == [k])  // the knit behind the ball
    #expect(unit(w3).faces == [k, k, k])
    #expect(unit(held, broken: true).faces == [k])
    #expect(unit(p).faces == [p] && unit(.cdd).faces == [.cdd])
    #expect(unit(.kfb).faces == [.kfb])  // one place, one face: `shown` would count it twice
  }

  @Test(arguments: StitchGroup.allCases.flatMap(\.stitches))
  func aFaceForEveryPlace(_ s: Stitch) {
    #expect(unit(s).faces.count == s.span)
  }

  // MARK: cutting a row into units

  @Test func columnsCountFromWhereTheRowStarts() {
    let units = StitchUnit.units(of: [p, .c2f, .c2f, .c2f], from: 10)
    #expect(
      units == [
        StitchUnit(cols: 10..<11, stitch: p, color: 0, broken: false),
        StitchUnit(cols: 11..<13, stitch: .c2f, color: 0, broken: false),
        StitchUnit(cols: 13..<14, stitch: .c2f, color: 0, broken: true),
      ])
    #expect(StitchUnit.units(of: [Stitch]()).isEmpty)
  }

  @Test func aFabricsRowReadsBackWhole() {
    let f = Fabric(rows: mainRows([[k], [p] + times(5, [held]) + [mb5, w3, w3, w3]]), gauge: testGauge)
    #expect(f.units(inRow: 1).map(\.cols) == [0..<1, 1..<6, 6..<7, 7..<10])
    #expect(f.units(inRow: 1).map(\.stitch) == [p, held, mb5, w3])
    #expect(f.units(inRow: 0) == [StitchUnit(cols: 0..<1, stitch: k, color: 0, broken: false)])
  }

  @Test func cablesMeetingAcrossRepeatsStayApart() throws {
    // The box is one C4F, so three repeats put 12 of its cells side by side: three cables.
    let c = try StitchChart(rows: [times(4, [.c4f])])
    let f = Fabric(rows: [Fabric.chartRow(0, of: c, repeats: 3).map { ColorStitch($0.stitch) }], gauge: testGauge)
    #expect(f.units(inRow: 0).map(\.cols) == [0..<4, 4..<8, 8..<12])
    #expect(f.units(inRow: 0).allSatisfy { !$0.broken })
  }

  @Test func brokenCellsDontJoinUpAcrossRepeats() throws {
    // 6 cells: a C4F and 2 left over. Twice: the 2 mustn't become part of the next one.
    let c = try StitchChart(rows: [times(6, [.c4f])])
    let row = Fabric.chartRow(0, of: c, repeats: 2)
    #expect(stitches(row) == times(2, times(4, [.c4f]) + [k, k]))
  }

  @Test func eachKeepsItsOwnColor() throws {
    let row = [1, 1, 2, 2].map { ColorStitch(.c2f, color: $0) }
    let f = Fabric(rows: [row], gauge: testGauge)
    #expect(f.units(inRow: 0).map(\.color) == [1, 2])
  }

  @Test func everyLibraryChartsRowsKeepTheirCount() throws {
    for entry in StitchLibrary.entries {
      for r in 0..<entry.chart.height {
        let row = Fabric.chartRow(r, of: entry.chart, repeats: 3)
        #expect(row.count == entry.chart.producedCount(row: r, repeats: 3), "\(entry.name), row \(r)")
      }
    }
  }

  // MARK: yarn (how much extra each takes is to confirm)

  private func use(_ rows: [[ColorStitch]], colors: Int = 1) -> [YarnUse] {
    var m = testMaterials()
    m.colors = Array(repeating: .natural, count: colors)
    return Fabric(rows: rows, gauge: m.gauge).yarn(materials: m)
  }

  @Test func aBobbleAddsTheStitchesWorkedOnIt() {
    let row = Fabric.inMain(times(4, [k]) + [mb5] + times(5, [k]))
    #expect(use([row])[0] == YarnUse(stitches: 24, materials: testMaterials()))  // 10 + 14
    #expect(use([row, row])[0].stitches == 48)
  }

  @Test func aWrapAddsTheYarnAroundItOnce() {
    // 5 stitches, and 12 stitch widths of yarn for the wrap, not 12 for each of its 3 cells.
    let y = use([Fabric.inMain([k, w3, w3, w3, k])])[0]
    #expect(y.stitches == 5 && y.carried == 12)
    let m = testMaterials()
    #expect(close(y.meters, m.gauge.meters(forStitches: 5) + m.gauge.meters(carrying: 12)))
  }

  @Test func theyTakeTheirOwnColorsYarn() {
    let b = ColorStitch(mb5, color: 1), w = ColorStitch(w3, color: 2), a = ColorStitch(k)
    let y = use([[a, b, w, w, w]], colors: 3)
    #expect(y.map(\.stitches) == [1, 15, 3])  // 1 + 14 for the bobble's
    // Each is also carried behind the row's other stitches, as before: 4, 4 and 2. The wrap adds 12.
    #expect(y.map(\.carried) == [4, 4, 14])
  }

  @Test func aColorTheYarnDoesntHaveIsSkipped() {
    let y = use([[ColorStitch(k), ColorStitch(mb5, color: 5), ColorStitch(k)]])
    #expect(y.count == 1 && y[0].stitches == 2)
  }

  @Test func cablesTakeNoMoreThanKnits() {
    #expect(use([Fabric.inMain(times(4, [.c4f]) + times(5, [held]))]) == use([Fabric.inMain(times(9, [k]))]))
  }
}
#endif
