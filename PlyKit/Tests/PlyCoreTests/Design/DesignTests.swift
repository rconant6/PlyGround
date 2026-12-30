// Step P8's tests.
import Foundation
import Testing

@testable import PlyCore

/// A design's defaults, what it derives, its checks, and its .plyknit file.
@Suite("Design") struct DesignTests {
  // MARK: a new design

  @Test func newDesignIsAWorstedSeedScarf() {
    let d = Design()
    #expect(d.materials == .standard)
    #expect(d.template == .scarf(spec: .standard))
    #expect(d.chart == .seed)
  }

  @Test func newDesignDerivesAsInM1() throws {
    // worsted 18/24: 20 cm → 36 sts, − 6 = 30, ÷ 2 = 15 repeats → 36; 150 cm → 360 rows.
    let derived = Design().derive()
    guard case .scarf(let plan) = try derived.plan.get() else {
      Issue.record("a scarf design should derive a scarf plan")
      return
    }
    #expect(plan.castOn == 36)
    #expect(plan.totalRows == 360)
    #expect(derived.issues.isEmpty)
    #expect(derived.pattern.first == "Cast on 36 sts.")
    #expect(derived.pattern.last == "Bind off all sts knitwise.")
  }

  @Test func badMaterialsDeriveAFailureButStillCheckTheChart() throws {
    var d = Design()
    d.materials.gauge.stitchesPer10cm = 0
    try d.chart.set(col: 0, row: 0, to: cell(.yo))
    let derived = d.derive()
    #expect(derived.plan == .failure(.invalidGauge))
    #expect(derived.pattern.isEmpty)
    #expect(derived.issues == [ChartIssue(row: 0, kind: .unbalanced, delta: 1)])
  }

  @Test func designsAreValues() throws {
    let before = Design()
    var after = before
    try after.chart.set(col: 0, row: 0, to: cell(.purl))
    after.template = .scarf(spec: ScarfSpec(widthCm: 30))
    #expect(before == Design(id: before.id))
    #expect(after != before)
  }

  @Test func validateCoversAllThreeParts() throws {
    var d = Design()
    d.materials.yarn.metersPerSkein = 0
    #expect(throws: DesignError.invalidYarn) { try d.validate() }
    d = Design()
    d.template = .scarf(spec: ScarfSpec(widthCm: 1))
    #expect(throws: DesignError.invalidSize) { try d.validate() }
  }

  // MARK: the .plyknit file

  func edited() throws -> Design {
    var d = Design()
    d.materials = Materials(
      gauge: YarnWeight.bulky.typicalGauge,
      yarn: Yarn(weight: .bulky, metersPerSkein: 120),
    )
    d.template = .scarf(
      spec: ScarfSpec(widthCm: 25, lengthCm: 180, edgeStitches: 4, borderRidges: 2)
    )
    try d.chart.resize(width: 4, height: 2)
    try d.chart.set(col: 2, row: 1, to: cell(.ssk))
    return d
  }

  @Test func fileRoundTrip() throws {
    let d = try edited()
    let back = try Design(fileData: d.fileData())
    #expect(back == d)
    #expect(back.derive() == d.derive())
  }

  @Test(arguments: Template.Kind.allCases)
  func everyTemplateRoundTrips(kind: Template.Kind) throws {
    var d = Design()
    d.template = .standard(kind)
    #expect(try Design(fileData: d.fileData()) == d)
  }

  @Test func fileBytesAreStable() throws {
    let d = try edited()
    #expect(try d.fileData() == d.fileData())
    #expect(try Design(fileData: d.fileData()).fileData() == d.fileData())
  }

  @Test func fileIsTheCurrentVersion() throws {
    let object = try JSONSerialization.jsonObject(with: Design().fileData()) as? [String: Any]
    #expect(object?["version"] as? Int == Design.fileVersion)
    #expect(Design.fileVersion == 5)
  }

  @Test func templateSavesAsItsCaseAndLabel() throws {
    // Synthesized Codable for `case scarf(spec: ScarfSpec)` gives {"scarf": {"spec": {...}}}.
    let text = try String(decoding: edited().fileData(), as: UTF8.self)
    #expect(text.contains("\"template\" : {\n    \"scarf\" : {\n      \"spec\" : {"))
  }

  /// The current version written by hand: if this stops opening, the format changed.
  static let handWritten = """
    {
      "chart" : {
        "box" : { "cols" : [ 0, 2 ], "rows" : [ 0, 2 ] },
        "cells" : [
          { "color" : 0, "stitch" : "knit" }, { "color" : 0, "stitch" : "purl" },
          { "color" : 0, "stitch" : "purl" }, { "color" : 0, "stitch" : "knit" }
        ],
        "height" : 2, "width" : 2
      },
      "id" : "6F1C2B7E-3D54-4A8E-9B0A-2C5D7E8F9A01",
      "materials" : {
        "colors" : [ { "blue" : 0.8, "green" : 0.88, "name" : "Natural", "red" : 0.92 } ],
        "gauge" : { "rowsPer10cm" : 24, "stitchesPer10cm" : 18 },
        "yarn" : { "metersPerSkein" : 200, "weight" : "worsted" }
      },
      "template" : {
        "scarf" : { "spec" : { "borderRidges" : 3, "edgeStitches" : 3, "lengthCm" : 150, "widthCm" : 20 } }
      },
      "version" : 5
    }
    """

  @Test func theDocumentedFormatOpens() throws {
    let d = try Design(fileData: Data(Self.handWritten.utf8))
    #expect(d.id.uuidString == "6F1C2B7E-3D54-4A8E-9B0A-2C5D7E8F9A01")
    #expect(d == Design(id: d.id))
  }

  func edit(_ json: String, _ change: (inout [String: Any]) -> Void) throws -> Data {
    var object = try JSONSerialization.jsonObject(with: Data(json.utf8)) as! [String: Any]
    change(&object)
    return try JSONSerialization.data(withJSONObject: object)
  }

  // MARK: refusing files

  @Test func garbageIsUnreadable() {
    #expect(throws: DesignError.unreadable) { try Design(fileData: Data("garbage".utf8)) }
    #expect(throws: DesignError.unreadable) { try Design(fileData: Data()) }
  }

  @Test func aNewerVersionIsRefused() throws {
    let newer = Design.fileVersion + 1
    let data = try edit(Self.handWritten) { $0["version"] = newer }
    #expect(throws: DesignError.unsupportedVersion(newer)) { try Design(fileData: data) }
  }

  @Test func versionZeroIsUnreadable() throws {
    let data = try edit(Self.handWritten) { $0["version"] = 0 }
    #expect(throws: DesignError.unreadable) { try Design(fileData: data) }
  }

  /// Even one whose contents would read: there's one format, and "saved by a newer PlyGround" would be wrong.
  @Test(arguments: 1..<Design.fileVersion)
  func anOlderVersionIsUnreadable(_ older: Int) throws {
    let data = try edit(Self.handWritten) { $0["version"] = older }
    #expect(throws: DesignError.unreadable) { try Design(fileData: data) }
  }

  @Test func unknownKeysAreIgnored() throws {
    let data = try edit(Self.handWritten) { $0["colour"] = 3 }
    let d = try Design(fileData: data)
    #expect(d == Design(id: d.id))
  }

  @Test func anUnknownTemplateIsUnreadable() throws {
    let data = try edit(Self.handWritten) { $0["template"] = ["mitten": ["spec": [:]]] }
    #expect(throws: DesignError.unreadable) { try Design(fileData: data) }
  }

  @Test func aFileWithTheWrongCellCountIsRefused() throws {
    let data = try edit(Self.handWritten) {
      let knit: [String: Any] = ["color": 0, "stitch": "knit"]
      $0["chart"] = ["cells": [knit, knit, knit], "height": 2, "width": 2]
    }
    #expect(throws: DesignError.invalidSize) { try Design(fileData: data) }
  }

  @Test func aMissingFieldIsUnreadable() throws {
    let data = try edit(Self.handWritten) { $0["materials"] = nil }
    #expect(throws: DesignError.unreadable) { try Design(fileData: data) }
  }
}
