//
//  PatternText.swift
//  PlyGround
//
//  Created by Randy Conant on 12/24/26.
//

import CoreTransferable
import PlyCore
import UniformTypeIdentifiers

/// The written pattern as one plain text: what Copy, Share and Export all send.
nonisolated struct PatternText: Transferable, Sendable {
  let text: String

  /// The lines, under a warning when the chart has `problems` that make them wrong. Empty for no lines.
  init(lines: [String], problems: [String] = []) {
    let pattern = lines.joined(separator: "\n")
    guard !lines.isEmpty, !problems.isEmpty else {
      self.text = pattern
      return
    }
    let warning = ["\(Self.warning):"] + problems.map { "- \($0)" }
    self.text = warning.joined(separator: "\n") + "\n\n" + pattern
  }

  init(_ derived: Derived) {
    self.init(lines: derived.pattern, problems: ChartIssue.messages(derived.blocking))
  }

  /// The heading over the problems, here and on screen.
  static let warning = "Don't knit this yet: the chart has mistakes"

  static var transferRepresentation: some TransferRepresentation {
    DataRepresentation(exportedContentType: .plainText) {
      Data($0.text.utf8)
    }
  }
}
