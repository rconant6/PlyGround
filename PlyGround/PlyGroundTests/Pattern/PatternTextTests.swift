// PatternText: the one text that Copy, Share and Export all send.
import CoreTransferable
import Foundation
import PlyCore
import Testing
import UniformTypeIdentifiers

@testable import PlyGround

@MainActor
@Suite("Pattern text") struct PatternTextTests {
  @Test func oneLinePerPatternLine() {
    let text = PatternText(lines: ["Cast on 36 sts.", "Rows 1–6: knit."]).text
    #expect(text == "Cast on 36 sts.\nRows 1–6: knit.")
    #expect(PatternText(lines: []).text.isEmpty)
  }

  @Test func theExportedFileIsTheSameTextInUTF8() async throws {
    // A real pattern: its en dashes and × are what a wrong encoding would spoil.
    let pattern = PatternText(lines: Design().derive().pattern)
    #expect(!pattern.text.isEmpty)
    let data = try await pattern.exported(as: .plainText)
    #expect(String(data: data, encoding: .utf8) == pattern.text)
  }
}
