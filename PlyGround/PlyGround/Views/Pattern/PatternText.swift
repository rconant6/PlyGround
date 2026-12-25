//
//  PatternText.swift
//  PlyGround
//
//  Created by Randy Conant on 12/24/26.
//

import CoreTransferable
import UniformTypeIdentifiers

/// The written pattern as one plain text: what Copy, Share and Export all send.
nonisolated struct PatternText: Transferable, Sendable {
  let text: String

  init(lines: [String]) {
    self.text = lines.joined(separator: "\n")
  }

  static var transferRepresentation: some TransferRepresentation {
    DataRepresentation(exportedContentType: .plainText) {
      Data($0.text.utf8)
    }
  }
}
