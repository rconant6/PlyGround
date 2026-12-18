// PatternView: the written pattern, one line per row, with buttons that copy or share it all.
import SwiftUI

struct PatternView: View {
  let lines: [String]

  var body: some View {
    VStack {
      List {
        ForEach(lines.enumerated(), id: \.offset) { _, line in
          Text(line).monospaced()
        }
      }.textSelection(.enabled)
      HStack {
        Button("Copy pattern") { Pasteboard.copy(text) }
        // Notes, Mail, Messages or AirDrop: how she'd send a pattern from the iPad.
        ShareLink("Share", item: text)
      }
      .padding(.bottom, 12)  // off the window's bottom edge
    }
  }

  private var text: String { lines.joined(separator: "\n") }
}

/// The system pasteboard on either platform. Serves only PatternView.
fileprivate enum Pasteboard {
  static func copy(_ text: String) {
    #if os(macOS)
      // A pasteboard must be cleared before writing, or setData is refused.
      NSPasteboard.general.clearContents()
      NSPasteboard.general.setString(text, forType: .string)
    #else
      UIPasteboard.general.string = text
    #endif
  }
}
