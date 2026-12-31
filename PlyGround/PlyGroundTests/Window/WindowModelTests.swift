// WindowModel: one window's state, and the two pieces of the app it leans on: the brush's own
// methods, and a step through a document.
import Foundation
import PlyCore
import Testing

@testable import PlyGround

@MainActor
@Suite("Window model") struct WindowModelTests {
  private func model(zoom: Double = 1) -> WindowModel { WindowModel(document: KnitDocument(), zoom: zoom) }

  @Test func theTabsAndTheirRawValues() {
    // Windows are restored by raw value; the order is the tabs' and ⌘1 to ⌘4's.
    #expect(Center.allCases.map(\.rawValue) == ["chart", "fabric", "model", "knit"])
    #expect(Center.allCases.map(\.name) == ["Chart", "Fabric", "Model", "Knit"])
  }

  @Test func aNewWindow() {
    let w = model()
    #expect(w.center == .chart && w.showSetup)
    #expect(w.brush.current == .stitch(.purl))  // the editor's first brush, as before
    #expect(w.zoom == 1)
    #expect(!w.confirmRestart && !w.exporting && w.sheet == nil && w.undo == nil)
  }

  @Test func exportAsksOnlyWhenTheChartHasMistakes() throws {
    let fine = model()
    fine.export()
    #expect(fine.exporting && !fine.confirmExport)

    var design = Design()
    try design.chart.place(.yo, col: 0, row: 0)
    let broken = WindowModel(document: KnitDocument(design: design))
    broken.export()
    #expect(!broken.exporting && broken.confirmExport)
  }

  @Test(arguments: [(0.0, 0.5), (-2, 0.5), (0.5, 0.5), (1.5, 1.5), (3, 3), (99, 3)])
  func zoomIsHeldInRange(asked: Double, held: Double) {
    // 0.5 to 3: 12 to 72 points a cell around the base 24, the pinch's limits since M7.
    #expect(WindowModel.held(asked) == held)
    #expect(model(zoom: asked).zoom == held)  // a saved setting can be out of range
    let w = model()
    w.setZoom(asked)
    #expect(w.zoom == held)
  }

  @Test func zoomingInAndOut() {
    let w = model()
    w.zoomIn()
    #expect(w.zoom == 1.25)
    w.zoomOut()
    #expect(w.zoom == 1)
  }

  @Test func zoomStopsAtItsLimitsAndSaysSo() {
    let w = model()
    #expect(w.canZoomIn && w.canZoomOut)
    for _ in 1...20 { w.zoomIn() }
    #expect(w.zoom == 3 && !w.canZoomIn && w.canZoomOut)
    for _ in 1...20 { w.zoomOut() }
    #expect(w.zoom == 0.5 && w.canZoomIn && !w.canZoomOut)
  }

  @Test func theUndoManagerIsntKeptAlive() {
    // The window owns it. A closed window's model mustn't hold on to its undo history.
    let w = model()
    autoreleasepool {
      let undo = UndoManager()
      w.undo = undo
      #expect(w.undo === undo)
    }
    #expect(w.undo == nil)
  }
}

@MainActor
@Suite("Brush commands") struct BrushCommandTests {
  @Test func previousSwapsTheTwo() {
    var m = BrushMemory(.stitch(.purl))
    m.pick(.color(1))
    m.swapPrevious()
    #expect(m.current == .stitch(.purl) && m.previous == .color(1))
    m.swapPrevious()
    #expect(m.current == .color(1) && m.previous == .stitch(.purl))
  }

  @Test func theEraserGoesToKnitAndBack() {
    var m = BrushMemory(.stitch(.purl))
    m.pick(.color(1))
    m.toggleEraser()
    #expect(m.current == .eraser)
    m.toggleEraser()
    #expect(m.current == .color(1))  // the brush in hand before, not the purl before that
  }
}

@MainActor
@Suite("Stepping through a document") struct DocumentStepTests {
  private func withStore(_ body: (ProgressStore) throws -> Void) throws {
    let folder = FileManager.default.temporaryDirectory
      .appending(path: UUID().uuidString, directoryHint: .isDirectory)
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: folder) }
    try body(ProgressStore(folder: folder))
  }

  @Test func aStepMovesARowAndStaysInThePiece() throws {
    try withStore { store in
      let doc = KnitDocument()
      let id = doc.design.id
      store.step(-1, through: doc)
      #expect(store.progress(for: id).row == 1)  // nothing before row 1
      store.step(1, through: doc)
      store.step(1, through: doc)
      #expect(store.progress(for: id).row == 3)
      store.step(-1, through: doc)
      #expect(store.progress(for: id).row == 2)

      let count = try #require(doc.derived.guide).count
      store.save(KnitProgress(designID: id, row: count, updated: .now))
      store.step(1, through: doc)
      store.step(1, through: doc)
      #expect(store.progress(for: id).row == count + 1)  // every row done, and no further
    }
  }

  @Test func aPieceThatGotShorterStepsFromItsEnd() throws {
    try withStore { store in
      let doc = KnitDocument()
      let count = try #require(doc.derived.guide).count
      store.save(KnitProgress(designID: doc.design.id, row: count + 50, updated: .now))
      store.step(-1, through: doc)
      #expect(store.progress(for: doc.design.id).row == count)  // from count + 1, the row shown
    }
  }

  @Test func aDesignThatCantBeSizedDoesntStep() throws {
    try withStore { store in
      // Seed stitch never grows, so a shawl can't be sized from it.
      let doc = KnitDocument(design: Design(template: .standard(.shawl)))
      #expect(doc.derived.guide == nil)
      store.step(1, through: doc)
      #expect(store.progress(for: doc.design.id).row == 1)
    }
  }
}
