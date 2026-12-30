// The design's id and file version 5: progress kept outside the file finds its design by it.
import Foundation
import Testing

@testable import PlyCore

@Suite("Design id") struct DesignIDTests {
  @Test func newDesignsDiffer() {
    #expect(Design().id != Design().id)
  }

  @Test func saveAndOpenKeepsTheID() throws {
    let d = Design()
    #expect(try Design(fileData: d.fileData()).id == d.id)
  }

  @Test func theFileWritesTheID() throws {
    let d = Design()
    let object = try JSONSerialization.jsonObject(with: d.fileData()) as? [String: Any]
    #expect(object?["id"] as? String == d.id.uuidString)
    #expect(object?["version"] as? Int == 5)
  }

  @Test func aVersion5FileWithoutAnIDIsUnreadable() throws {
    var object = try JSONSerialization.jsonObject(with: Design().fileData()) as! [String: Any]
    object["id"] = nil
    let data = try JSONSerialization.data(withJSONObject: object)
    #expect(throws: DesignError.unreadable) { try Design(fileData: data) }
  }

  @Test func theIDIsPartOfEquality() {
    let a = Design()
    #expect(a != Design(id: UUID(), materials: a.materials, template: a.template, chart: a.chart))
  }
}
