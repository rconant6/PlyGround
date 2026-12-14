// Step C5's tests (M4): colorwork rows, letters, and the color key.
// The worked examples are on the M4 page, C5. Wording to confirm with the knitter. 0 is A, 1 is B.
#if M4_C5
  import Testing

  @testable import PlyCore

  @Suite("Colorwork wording") struct ColorPatternTests {
    private let navy = YarnColor(name: "Navy", red: 0.15, green: 0.20, blue: 0.38)

    /// One chart row of (stitch, color) pairs, left to right.
    private func row(_ cells: [(Stitch, Int)]) throws -> Chart<ColorStitch> {
      try Chart(rows: [cells.map { ColorStitch($0.0, color: $0.1) }])
    }

    // MARK: letters

    @Test func lettersCountFromA() {
      #expect(PatternWriter.letter(0) == "A")
      #expect(PatternWriter.letter(1) == "B")
      #expect(PatternWriter.letter(7) == "H")
    }

    // MARK: rows

    @Test func aRoundReadsRightToLeftWithColors() throws {
      let c = try row([(.knit, 0), (.knit, 0), (.knit, 1)])
      #expect(
        PatternWriter.row(0, of: c, label: 1, edgeStitches: 0, construction: .round)
          == "Rnd 1: *k1 B, k2 A; rep from * around."
      )
    }

    @Test func flatEdgesAreTaggedA() throws {
      let c = try row([(.knit, 0), (.knit, 0), (.knit, 1)])
      #expect(
        PatternWriter.row(0, of: c, label: 1, edgeStitches: 3)
          == "Row 1 (RS): k3 A, *k1 B, k2 A; rep from * to last 3 sts, k3 A."
      )
    }

    @Test func aWrongSideRowPurlsLeftToRight() throws {
      let c = try Chart(rows: [
        Array(repeating: ColorStitch(.knit), count: 3),
        [ColorStitch(.knit), ColorStitch(.knit), ColorStitch(.knit, color: 1)],
      ])
      #expect(
        PatternWriter.row(1, of: c, label: 2, edgeStitches: 0)
          == "Row 2 (WS): *p2 A, p1 B; rep from * to end."
      )
    }

    @Test func aRowAllInBIsTagged() throws {
      let c = try row([(.knit, 1), (.knit, 1), (.knit, 1)])
      #expect(
        PatternWriter.row(0, of: c, label: 5, edgeStitches: 0, construction: .round)
          == "Rnd 5: *k3 B; rep from * around."
      )
    }

    @Test func repeatedStitchesCarryTheirColorInside() throws {
      // Left to right k2tog B, k2tog B, k A, k A; a round reads it from the right.
      let c = try row([(.k2tog, 1), (.k2tog, 1), (.knit, 0), (.knit, 0)])
      #expect(
        PatternWriter.row(0, of: c, label: 1, edgeStitches: 0, construction: .round)
          == "Rnd 1: *k2 A, [k2tog B] 2 times; rep from * around."
      )
    }

    @Test func aChangeOfColorStartsANewRun() throws {
      let c = try row([(.k2tog, 1), (.k2tog, 0), (.yo, 1), (.yo, 0)])
      #expect(
        PatternWriter.row(0, of: c, label: 1, edgeStitches: 0, construction: .round)
          == "Rnd 1: *yo A, yo B, k2tog A, k2tog B; rep from * around."
      )
    }

    @Test func aNoStitchInBDoesntColorTheRow() throws {
      // It isn't worked, so the row is all A and reads as before.
      let c = try row([(.knit, 0), (.knit, 0), (.noStitch, 1)])
      #expect(
        PatternWriter.row(0, of: c, label: 1, edgeStitches: 0, construction: .round)
          == "Rnd 1: *k2; rep from * around."
      )
    }

    @Test func runsMergeOnlyTheSameColor() {
      let cells = [ColorStitch(.knit), ColorStitch(.knit), ColorStitch(.knit, color: 1)]
      #expect(
        PatternWriter.runs(of: cells, on: .rs, colored: true).map(\.text) == ["k2 A", "k1 B"]
      )
      #expect(PatternWriter.runs(of: cells, on: .rs, colored: false).map(\.text) == ["k3"])
    }

    @Test(arguments: [Construction.flat, .round], [0, 1])
    func aChartInAReadsAsBefore(construction: Construction, r: Int) {
      let stitches = Chart<Stitch>.seed
      #expect(
        PatternWriter.row(
          r,
          of: Chart<ColorStitch>(stitches),
          label: r + 1,
          edgeStitches: 3,
          construction: construction,
        )
          == PatternWriter.row(
            r,
            of: stitches,
            label: r + 1,
            edgeStitches: 3,
            construction: construction,
          )
      )
    }

    // MARK: the color key

    @Test func theKeyListsAAndEveryColorUsed() {
      let colors: [YarnColor] = [.natural, navy]
      #expect(
        PatternWriter.colorKey(colors, used: [0, 1]) == ["Colors: A Natural (main), B Navy."]
      )
      #expect(
        PatternWriter.colorKey(colors, used: [1]) == ["Colors: A Natural (main), B Navy."]
      )
    }

    @Test func noKeyWhenTheChartIsAllA() {
      #expect(PatternWriter.colorKey([.natural, navy], used: [0]) == [])
      #expect(PatternWriter.colorKey([.natural], used: []) == [])
    }

    @Test func theKeySkipsUnusedColorsAndEmptyNames() {
      let unnamed = YarnColor(name: "", red: 0.5, green: 0.5, blue: 0.5)
      #expect(
        PatternWriter.colorKey([.natural, navy, unnamed], used: [0, 2])
          == ["Colors: A Natural (main), C."]
      )
    }

    // MARK: through derive

    @Test func aTwoColorHatOpensWithTheKey() throws {
      var m = worsted
      m.colors = [.natural, navy]
      let a = ColorStitch(.knit)
      let b = ColorStitch(.knit, color: 1)
      let checks = try Chart(rows: [[a, b], [b, a]])
      let lines = Template.standard(.hat).derive(chart: checks, materials: m).pattern
      #expect(lines.first == "Colors: A Natural (main), B Navy.")
      #expect(lines.dropFirst().first == "Cast on 92 sts.")
      #expect(lines.contains("Rnd 13: *k1 B, k1 A; rep from * around."))
    }

    @Test(arguments: Template.Kind.allCases)
    func aDesignInAHasNoKey(kind: Template.Kind) {
      let d = Template.standard(kind).derive(chart: Chart<ColorStitch>.seed, materials: worsted)
      #expect(!d.pattern.contains { $0.hasPrefix("Colors:") })
      #expect(
        d.pattern
          == Template.standard(kind).derive(chart: Chart<Stitch>.seed, materials: worsted)
          .pattern
      )
    }
  }
#endif
