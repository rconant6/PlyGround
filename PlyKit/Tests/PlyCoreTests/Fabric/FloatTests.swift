// Step C2's tests (M4): long floats, found by Chart.issues(for:).
// The worked examples are on the M4 page, C2. 0 is A, 1 is B.
#if M4_C2
  import Testing

  @testable import PlyCore

  @Suite("Floats") struct FloatTests {
    /// One row of knits in these colors, left to right.
    private func row(_ colors: [Int]) throws -> Chart<ColorStitch> {
      try Chart(rows: [colors.map { ColorStitch(.knit, color: $0) }])
    }

    /// Only the float issues.
    private func floats(_ c: Chart<ColorStitch>, _ construction: Construction = .round)
      -> [ChartIssue]
    {
      c.issues(for: construction).filter {
        if case .longFloat = $0.kind { true } else { false }
      }
    }

    @Test func oneBInEightFloatsSeven() throws {
      // B is carried from col 7 round into the next repeat, across cols 0–6.
      let c = try row([0, 0, 0, 0, 0, 0, 0, 1])
      #expect(
        c.issues(for: .round) == [
          ChartIssue(row: 0, kind: .longFloat(color: 1, cols: [0, 1, 2, 3, 4, 5, 6]), delta: 7)
        ]
      )
    }

    @Test func fiveIsAllowedSixIsNot() throws {
      #expect(ChartIssue.longestFloat == 5)
      #expect(try floats(row([0, 0, 0, 0, 0, 1])).isEmpty)  // B floats 5
      let six = try floats(row([0, 0, 0, 0, 0, 0, 1]))
      #expect(six.map(\.delta) == [6])
    }

    @Test func anEvenlySpreadColorHasShortFloats() throws {
      // (A A A B) × 2: B floats 3, A floats 1.
      #expect(try floats(row([0, 0, 0, 1, 0, 0, 0, 1])).isEmpty)
    }

    @Test func oneColorIsNeverCarried() throws {
      #expect(try floats(row(Array(repeating: 1, count: 12))).isEmpty)  // all B
      #expect(try floats(row(Array(repeating: 0, count: 12))).isEmpty)  // all A
      // A stitch chart is all A: the M1–M3 issue lists don't change.
      #expect(try Chart<Stitch>(width: 12, height: 2).issues(for: .flat).isEmpty)
    }

    @Test func noStitchTakesNoRoom() throws {
      // A, four no-stitch, A, B: three stitches, so B floats 2.
      let c = try Chart(rows: [
        [ColorStitch(.knit)] + Array(repeating: ColorStitch(.noStitch), count: 4)
          + [ColorStitch(.knit), ColorStitch(.knit, color: 1)]
      ])
      #expect(floats(c).isEmpty)
    }

    @Test func colsAreChartColumns() throws {
      // B, no-stitch, then six A: B floats across the six As, cols 2–7; col 1 isn't a stitch.
      let c = try Chart(rows: [
        [ColorStitch(.knit, color: 1), ColorStitch(.noStitch)]
          + Array(repeating: ColorStitch(.knit), count: 6)
      ])
      #expect(
        floats(c) == [
          ChartIssue(row: 0, kind: .longFloat(color: 1, cols: [2, 3, 4, 5, 6, 7]), delta: 6)
        ]
      )
    }

    @Test func bothColorsCanFloatInOneRow() throws {
      // Seven A then seven B: A floats over the Bs, and B wraps round over the As. Color order.
      let c = try row(Array(repeating: 0, count: 7) + Array(repeating: 1, count: 7))
      #expect(
        floats(c) == [
          ChartIssue(row: 0, kind: .longFloat(color: 0, cols: Array(7...13)), delta: 7),
          ChartIssue(row: 0, kind: .longFloat(color: 1, cols: Array(0...6)), delta: 7),
        ]
      )
    }

    @Test func floatsGoBottomToTop() throws {
      let b = ColorStitch(.knit, color: 1)
      let a = ColorStitch(.knit)
      let c = try Chart(rows: [
        Array(repeating: a, count: 7) + [b],  // row 0: B floats
        Array(repeating: b, count: 7) + [a],  // row 1: A floats
      ])
      #expect(floats(c).map(\.row) == [0, 1])
      #expect(
        floats(c).map(\.kind) == [
          .longFloat(color: 1, cols: Array(0...6)), .longFloat(color: 0, cols: Array(0...6)),
        ]
      )
    }

    @Test func floatsComeAfterTheStitchChecks() throws {
      // A yo in row 0 makes it unbalanced, and B still floats 7 in it.
      let c = try Chart(rows: [
        [ColorStitch(.yo)] + Array(repeating: ColorStitch(.knit), count: 6)
          + [ColorStitch(.knit, color: 1)]
      ])
      #expect(
        c.issues(for: .round) == [
          ChartIssue(row: 0, kind: .unbalanced, delta: 1),
          ChartIssue(row: 0, kind: .longFloat(color: 1, cols: Array(0...6)), delta: 7),
        ]
      )
    }

    @Test(arguments: [Construction.flat, .round])
    func flatAndRoundAlike(construction: Construction) throws {
      // Two identical rows, so flat has no odd-height issue: one float per row.
      let one = Array(repeating: ColorStitch(.knit), count: 7) + [ColorStitch(.knit, color: 1)]
      let c = try Chart(rows: [one, one])
      #expect(c.issues(for: construction).map(\.delta) == [7, 7])
    }
  }
#endif
