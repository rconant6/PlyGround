// Step C3's tests (M4): the palette, file version 3, and adding and removing colors.
// The worked examples are on the M4 page, C3. DesignTests holds the v1 and v2 fixtures.
import Foundation
import Testing

@testable import PlyCore

@Suite("Colors") struct ColorsTests {
  private let navy = YarnColor(name: "Navy", red: 0.15, green: 0.20, blue: 0.38)

  /// A design in A and B, with one purl in B.
  private func twoColors() throws -> Design {
    var d = Design()
    d.materials.colors.append(navy)
    try d.chart.set(col: 1, row: 0, to: ColorStitch(.purl, color: 1))
    return d
  }

  /// JSON → change → JSON, for building refused files.
  private func edit(_ data: Data, _ change: (inout [String: Any]) -> Void) throws -> Data {
    var object = try JSONSerialization.jsonObject(with: data) as! [String: Any]
    change(&object)
    return try JSONSerialization.data(withJSONObject: object)
  }

  // MARK: a new design

  @Test func aNewDesignHasOneColor() throws {
    let d = Design()
    #expect(d.materials.colors == [.natural])
    #expect(Materials.standard.colors == [.natural])
    #expect(d.chart.colorsUsed == [0])
    try d.validate()
  }

  @Test func naturalIsM3sCream() {
    #expect(YarnColor.natural == YarnColor(name: "Natural", red: 0.92, green: 0.88, blue: 0.80))
    #expect(YarnColor.suggested.count == Materials.okColors.upperBound)
    #expect(YarnColor.suggested.first == .natural)
    #expect(
      YarnColor.suggested.map(\.name) == [
        "Natural", "Navy", "Red", "Gold", "Moss", "Charcoal", "Sky", "Rose",
      ]
    )
  }

  // MARK: file version 3

  @Test func aTwoColorDesignRoundTrips() throws {
    let d = try twoColors()
    let back = try Design(fileData: d.fileData())
    #expect(back == d)
    #expect(back.materials.colors.map(\.name) == ["Natural", "Navy"])
    #expect(back.chart[1, 0] == ColorStitch(.purl, color: 1))
    #expect(try back.fileData() == d.fileData())  // stable bytes
  }

  @Test func version3SavesColorsAndColoredCells() throws {
    let text = try String(decoding: twoColors().fileData(), as: UTF8.self)
    #expect(text.contains("\"version\" : \(Design.fileVersion)"))  // 3, or 4 since M5
    #expect(text.contains("\"colors\" : ["))
    #expect(text.contains("\"name\" : \"Navy\""))
    #expect(text.contains("\"color\" : 1,\n"))
  }

  /// Version 3 written by hand: if this stops opening, the format changed.
  static let handWritten = """
    {
      "chart" : {
        "cells" : [
          { "color" : 0, "stitch" : "knit" }, { "color" : 1, "stitch" : "purl" },
          { "color" : 1, "stitch" : "purl" }, { "color" : 0, "stitch" : "knit" }
        ],
        "height" : 2, "width" : 2
      },
      "materials" : {
        "colors" : [
          { "blue" : 0.8, "green" : 0.88, "name" : "Natural", "red" : 0.92 },
          { "blue" : 0.38, "green" : 0.2, "name" : "Navy", "red" : 0.15 }
        ],
        "gauge" : { "rowsPer10cm" : 24, "stitchesPer10cm" : 18 },
        "yarn" : { "metersPerSkein" : 200, "weight" : "worsted" }
      },
      "template" : {
        "scarf" : { "spec" : { "borderRidges" : 3, "edgeStitches" : 3, "lengthCm" : 150, "widthCm" : 20 } }
      },
      "version" : 3
    }
    """

  @Test func theDocumentedFormatOpens() throws {
    let d = try Design(fileData: Data(Self.handWritten.utf8))
    #expect(d.materials.colors == [.natural, navy])
    #expect(d.chart.cells.map(\.color) == [0, 1, 1, 0])
    #expect(d.chart.cells.map(\.stitch) == Chart<Stitch>.seed.cells)
    #expect(d.template == .scarf(spec: .standard))
  }

  // MARK: migrating versions 1 and 2

  @Test(arguments: [DesignTests.version1, DesignTests.handWritten])
  func olderFilesOpenInOneColor(json: String) throws {
    let d = try Design(fileData: Data(json.utf8))
    #expect(d == Design(id: d.id))  // the worsted seed scarf, in Natural
    #expect(d.materials.colors == [.natural])
    #expect(d.chart.cells.allSatisfy { $0.color == 0 })
    let object = try JSONSerialization.jsonObject(with: d.fileData()) as? [String: Any]
    #expect(object?["version"] as? Int == Design.fileVersion)  // 3, or 4 since M5
  }

  @Test func version2KeepsItsGaugeYarnAndStitches() throws {
    let data = try edit(Data(DesignTests.handWritten.utf8)) {
      $0["chart"] = ["cells": ["yo", "k2tog", "purl", "knit"], "height": 2, "width": 2]
      $0["materials"] = [
        "gauge": ["rowsPer10cm": 30, "stitchesPer10cm": 22],
        "yarn": ["metersPerSkein": 150, "weight": "dk"],
      ]
    }
    let d = try Design(fileData: data)
    #expect(d.materials.gauge == Gauge(stitchesPer10cm: 22, rowsPer10cm: 30))
    #expect(d.materials.yarn == Yarn(weight: .dk, metersPerSkein: 150))
    #expect(d.materials.colors == [.natural])
    #expect(d.chart.cells.map(\.stitch) == [.yo, .k2tog, .purl, .knit])
  }

  // MARK: refusing colors

  @Test func noColorsIsRefused() throws {
    let data = try edit(Data(Self.handWritten.utf8)) {
      var m = $0["materials"] as! [String: Any]
      m["colors"] = [Any]()
      $0["materials"] = m
    }
    #expect(throws: DesignError.invalidColor) { try Design(fileData: data) }
  }

  @Test func nineColorsIsRefused() throws {
    var d = Design()
    d.materials.colors = Array(repeating: navy, count: 9)
    #expect(throws: DesignError.invalidColor) { try d.validate() }
    #expect(throws: DesignError.invalidColor) { try d.fileData() }
  }

  @Test func aComponentOutsideZeroToOneIsRefused() throws {
    let data = try edit(Data(Self.handWritten.utf8)) {
      var m = $0["materials"] as! [String: Any]
      m["colors"] = [["blue": 0.8, "green": 0.88, "name": "Natural", "red": 1.5]]
      $0["materials"] = m
      $0["chart"] = ["cells": [["color": 0, "stitch": "knit"]], "height": 1, "width": 1]
    }
    #expect(throws: DesignError.invalidColor) { try Design(fileData: data) }
  }

  @Test func aCellOutsideThePaletteIsRefused() throws {
    // Two colors, and a cell in color 2.
    let data = try edit(Data(Self.handWritten.utf8)) {
      var chart = $0["chart"] as! [String: Any]
      chart["cells"] = [
        ["color": 0, "stitch": "knit"], ["color": 2, "stitch": "purl"],
        ["color": 1, "stitch": "purl"], ["color": 0, "stitch": "knit"],
      ]
      $0["chart"] = chart
    }
    #expect(throws: DesignError.invalidColor) { try Design(fileData: data) }
    var d = Design()
    try d.chart.set(col: 0, row: 0, to: ColorStitch(.knit, color: 1))  // only A in the palette
    #expect(throws: DesignError.invalidColor) { try d.validate() }
  }

  @Test func theInitClamps() {
    let c = YarnColor(name: "Odd", red: 1.2, green: -0.1, blue: .nan)
    #expect(c.red == 1 && c.green == 0 && c.blue == 0)
    #expect(throws: Never.self) { try c.validate() }
  }

  // MARK: adding and removing

  @Test func addingOffersTheSuggestedColorsInOrder() throws {
    var d = Design()
    try d.addColor()
    try d.addColor()
    #expect(d.materials.colors.map(\.name) == ["Natural", "Navy", "Red"])
  }

  @Test func aNinthColorIsRefused() throws {
    var d = Design()
    for _ in 1..<Materials.okColors.upperBound { try d.addColor() }
    #expect(d.materials.colors.count == 8)
    let full = d
    #expect(throws: DesignError.invalidColor) { try d.addColor() }
    #expect(d == full)
  }

  @Test func removingAColorMovesItsCellsToAAndShiftsTheRest() throws {
    var d = Design()
    try d.addColor()
    try d.addColor()  // A, B, C
    d.chart = try Chart(rows: [
      [
        ColorStitch(.knit), ColorStitch(.purl, color: 1),
        ColorStitch(.knit, color: 2),
      ]
    ])
    try d.removeColor(at: 1)
    #expect(d.materials.colors.map(\.name) == ["Natural", "Red"])
    #expect(
      d.chart.cells == [ColorStitch(.knit), ColorStitch(.purl), ColorStitch(.knit, color: 1)]
    )
    try d.validate()
  }

  @Test func removingAMakesBTheNewA() throws {
    var d = try twoColors()
    try d.removeColor(at: 0)
    #expect(d.materials.colors == [navy])
    #expect(d.chart.colorsUsed == [0])
  }

  @Test func theLastColorCantBeRemoved() throws {
    var d = Design()
    #expect(throws: DesignError.invalidColor) { try d.removeColor(at: 0) }
    var two = try twoColors()
    let before = two
    #expect(throws: DesignError.invalidColor) { try two.removeColor(at: 5) }
    #expect(throws: DesignError.invalidColor) { try two.removeColor(at: -1) }
    #expect(two == before)
  }
}
