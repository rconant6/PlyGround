// PatternView: the written pattern. Step A8 (stub: the layout builds; fill in from the stage page).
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
      Button("Copy pattern") {
        // A pasteboard must be cleared before writing, or setData is refused.
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setData(
          lines.joined(separator: "\n").data(using: .utf8),
          forType: .string)
      }
      .padding(.bottom, 12)  // off the window's bottom edge
    }
  }
}
