// Sizes that whole repeats push far from what was asked, and what would bring them closer.
import Testing

@testable import PlyCore

@Suite("Size misses") struct SizeMissTests {
  /// A plain chart `width` stitches wide, two rows.
  private func plain(_ width: Int) throws -> StitchChart { try StitchChart(width: width, height: 2) }

  private func derived(_ kind: Template.Kind, repeat width: Int) throws -> Derived {
    Template.standard(kind).derive(chart: try plain(width), materials: worsted)
  }

  @Test(arguments: Template.Kind.allCases)
  func standardSizesDontMiss(kind: Template.Kind) {
    let d = Template.standard(kind).derive(chart: sampleChart(for: kind), materials: worsted)
    #expect(d.misses.isEmpty, "\(kind)")
  }

  @Test func aWideRepeatMakesTheHatTooBig() throws {
    // 50.4 cm asked is 90.7 stitches; 31 and the brim's 4 meet at 124, which is 68.9 cm.
    let misses = try derived(.hat, repeat: 31).misses
    let miss = try #require(misses.first { $0.dimension == .around })
    #expect(close(miss.askedCm, 50.4) && close(miss.knitCm, 68.89))
    #expect(close(miss.percent, 36.7, within: 0.1))
    // 23 × 4 = 92 stitches, and 44 × 2 = 88: both within 5%.
    #expect(miss.repeatWidths == [23, 44])
    #expect(miss.edgeStitches == nil)  // a tube has no edges
  }

  @Test(arguments: Template.Kind.allCases.filter { $0 != .shawl }, [31, 45, 64])
  func everySuggestedWidthFits(kind: Template.Kind, width: Int) throws {
    // What a miss suggests must not miss when it's tried.
    for miss in try derived(kind, repeat: width).misses {
      for w in miss.repeatWidths {
        let again = try derived(kind, repeat: w).misses
        #expect(!again.contains { $0.dimension == miss.dimension }, "\(kind) \(width) → \(w)")
      }
    }
  }

  @Test func edgeStitchesMakeUpAScarfsWidth() throws {
    // 30 cm is 54 stitches. Less 3 each side, one 36-stitch repeat leaves 12 over: 6 more each side.
    var s = ScarfSpec.standard
    s.widthCm = 30
    let chart = try plain(36)
    let miss = try #require(
      Template.scarf(spec: s).derive(chart: chart, materials: worsted).misses.first
    )
    #expect(miss.dimension == .width && miss.percent < 0)
    #expect(miss.edgeStitches == 9)
    s.edgeStitches = 9
    #expect(Template.scarf(spec: s).derive(chart: chart, materials: worsted).misses.isEmpty)
  }

  @Test func aRepeatWiderThanTheScarfHasNoEdgesToOffer() throws {
    // 64 + 6 stitches is 38.9 cm for the 20 asked: no edge makes it narrower.
    let miss = try #require(try derived(.scarf, repeat: 64).misses.first)
    #expect(close(miss.knitCm, 38.89))
    #expect(miss.edgeStitches == nil && !miss.repeatWidths.isEmpty)
  }

  @Test func aTallBoxMissesTheLength() throws {
    // 40 rows at a time on a cowl 25 cm (60 rounds) high, less 12 of border: 52 rounds, 21.7 cm.
    let d = Template.standard(.cowl).derive(
      chart: try StitchChart(width: 2, height: 40), materials: worsted,
    )
    #expect(d.misses.map(\.dimension) == [.height])
    #expect(d.misses.first?.repeatWidths == [])
  }

  @Test func fivePercentIsAllowed() {
    #expect(SizeMiss(.width, askedCm: 100, knitCm: 105) == nil)
    #expect(SizeMiss(.width, askedCm: 100, knitCm: 95) == nil)
    #expect(SizeMiss(.width, askedCm: 100, knitCm: 106)?.percent == 6)
    #expect(SizeMiss(.width, askedCm: 100, knitCm: 94)?.percent == -6)
  }

  // MARK: a repeat no hat can take

  @Test func aRepeatThatForcesTooTallACrownSaysSo() throws {
    // 63 and k2, p2 only meet at 252 stitches: a crown taller than the hat.
    let expected = DesignError.repeatTooWide(stitches: 63, rib: .k2p2, castOn: 252, fitting: [47])
    guard case .failure(.repeatTooWide(let stitches, let rib, let castOn, let fitting)) =
      try derived(.hat, repeat: 63).plan
    else { Issue.record("not \(expected)"); return }
    #expect(stitches == 63 && rib == .k2p2 && castOn == 252)
    #expect(!fitting.isEmpty)
    for w in fitting { #expect(try derived(.hat, repeat: w).misses.isEmpty, "\(w)") }
  }

  @Test func aHatTooShortForAnyRepeatStillSaysThat() throws {
    // Both wrong: no repeat makes a 12 cm hat with a 5 cm brim work, so the height is what to change.
    var s = HatSpec.standard
    s.heightCm = 12
    let d = Template.hat(spec: s).derive(chart: try plain(63), materials: worsted)
    #expect(d.plan == .failure(.invalidShaping))
  }
}
