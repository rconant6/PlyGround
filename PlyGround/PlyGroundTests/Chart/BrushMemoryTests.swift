// BrushMemory: the brush and the one before it, and what the Pencil's double-tap and squeeze do.
// PencilPreferredAction exists on macOS too, so these run with the Mac's app tests.
// Switched off until C1: delete the #if and #endif lines when you start it.
#if M7_C1
  import PlyCore
  import SwiftUI
  import Testing

  @testable import PlyGround

  @MainActor
  @Suite("Brush memory") struct BrushMemoryTests {
    private let purl = ChartBrush.stitch(.purl)
    private let red = ChartBrush.color(1)

    @Test func pickingABrushRemembersTheOneBefore() {
      var m = BrushMemory(purl)
      #expect(m.current == purl && m.previous == purl)
      m.pick(red)
      #expect(m.current == red && m.previous == purl)
      // Picking what's already in hand changes nothing: previous isn't lost.
      m.pick(red)
      #expect(m.current == red && m.previous == purl)
    }

    @Test func doubleTapOnSwitchPreviousSwapsTheTwo() {
      var m = BrushMemory(purl)
      m.pick(red)
      let opens = m.doubleTap(.switchPrevious)  // #expect can't call a mutating method
      #expect(opens == false)
      #expect(m.current == purl && m.previous == red)
      _ = m.doubleTap(.switchPrevious)
      #expect(m.current == red && m.previous == purl)
    }

    @Test func doubleTapOnSwitchEraserGoesToTheKnitStitchAndBack() {
      var m = BrushMemory(purl)
      m.pick(red)
      let opens = m.doubleTap(.switchEraser)  // #expect can't call a mutating method
      #expect(opens == false)
      #expect(m.current == .eraser && m.current == .stitch(.knit))
      // Again: back to the brush that was in hand, the color, not the purl before it.
      _ = m.doubleTap(.switchEraser)
      #expect(m.current == red)
    }

    @Test func theEraserKeepsTheCellsColor() {
      var cell = ColorStitch(.purl, color: 2)
      ChartBrush.eraser.apply(to: &cell)
      #expect(cell.stitch == .knit && cell.color == 2)
    }

    // PencilPreferredAction isn't Sendable, so it can't be a test argument: each test loops instead.
    @Test func thePaletteActionsOpenThePaletteAndLeaveTheBrush() {
      let actions: [PencilPreferredAction] = [
        .showColorPalette, .showInkAttributes, .showContextualPalette,
      ]
      for action in actions {
        var m = BrushMemory(purl)
        m.pick(red)
        let opens = m.doubleTap(action)  // #expect can't call a mutating method
        #expect(opens, "\(action)")
        #expect(m.current == red && m.previous == purl, "\(action)")
        #expect(BrushMemory.squeezeOpensPalette(action), "\(action)")
      }
    }

    @Test func ignoreAndShortcutChangeNothing() {
      let actions: [PencilPreferredAction] = [.ignore, .runSystemShortcut]
      for action in actions {
        var m = BrushMemory(purl)
        m.pick(red)
        let before = m
        let opens = m.doubleTap(action)  // #expect can't call a mutating method
        #expect(opens == false, "\(action)")
        #expect(m == before, "\(action)")
        #expect(BrushMemory.squeezeOpensPalette(action) == false, "\(action)")
      }
    }

    @Test func aSqueezeOnASwitchSettingDoesntOpenThePalette() {
      // Squeeze has its own setting; only a palette action opens the palette from it.
      #expect(BrushMemory.squeezeOpensPalette(.switchEraser) == false)
      #expect(BrushMemory.squeezeOpensPalette(.switchPrevious) == false)
    }
  }
#endif
