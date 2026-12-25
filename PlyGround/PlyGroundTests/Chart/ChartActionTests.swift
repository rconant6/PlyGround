// KnitDocument+Chart: what the chart's buttons and the Chart menu both do.
import Foundation
import PlyCore
import Testing

@testable import PlyGround

@MainActor
@Suite("Chart actions") struct ChartActionTests {
  private func entry(_ name: String) throws -> StitchLibrary.Entry {
    try #require(StitchLibrary.entries.first { $0.name == name })
  }

  @Test func insertingReplacesTheChartInOneNamedStep() throws {
    let doc = KnitDocument()
    let before = doc.design
    let undo = TestUndo()
    let eyelets = try entry("Eyelets")
    undo.action { doc.insert(eyelets, undo: undo.manager) }
    #expect(doc.design.chart == Chart(eyelets.chart))
    #expect(doc.derived == doc.design.derive())
    #expect(undo.manager.undoActionName == "Insert Eyelets")
    undo.manager.undo()
    #expect(doc.design == before)
  }

  @Test func insertingBringsTheBox() throws {
    let doc = KnitDocument(design: Design(template: .standard(.shawl)))
    doc.insert(try entry("Triangle shawl wedge"), undo: nil)
    #expect(doc.design.chart.box == RepeatBox(cols: 1..<3, rows: 0..<2))  // the wedge's, from the library
    #expect(!doc.repeatsWholeChart)
  }

  @Test func repeatingTheWholeChart() throws {
    let doc = KnitDocument()
    #expect(doc.repeatsWholeChart)  // seed stitch starts that way
    try doc.edit("Set up", undo: nil) { d throws(DesignError) in
      try d.chart.setBox(RepeatBox(cols: 0..<1, rows: 0..<2))
    }
    #expect(!doc.repeatsWholeChart)

    let undo = TestUndo()
    undo.action { doc.repeatWholeChart(undo: undo.manager) }
    #expect(doc.repeatsWholeChart)
    #expect(undo.manager.undoActionName == "Change Repeat")
    undo.manager.undo()
    #expect(doc.design.chart.box == RepeatBox(cols: 0..<1, rows: 0..<2))
  }
}
