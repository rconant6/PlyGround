// PatternView: the written pattern, one line per row, with buttons that copy or share it all. The
// lines the knitter is reading are highlighted, and the list follows them as she knits.
import SwiftUI

struct PatternView: View {
  let lines: [String]
  /// Indices of the lines to highlight: empty for none.
  var current: Set<Int> = []

  var body: some View {
    VStack {
      ScrollViewReader { proxy in
        List {
          ForEach(lines.enumerated(), id: \.offset) { i, line in
            Text(line).monospaced()
              .id(i)
              .listRowBackground(
                current.contains(i) ? Color.accentColor.opacity(0.22) : Color.clear
              )
          }
        }
        .textSelection(.enabled)
        .onChange(of: current) { follow(proxy) }
        .onAppear { follow(proxy) }
      }
      HStack {
        Button("Copy pattern") { Pasteboard.copy(text) }
        // Notes, Mail, Messages or AirDrop: how she'd send a pattern from the iPad.
        ShareLink("Share", item: text)
      }
      .padding(.bottom, 12)  // off the window's bottom edge
    }
  }

  /// Brings the last highlighted line to the middle of the list: the rest sit just above it.
  private func follow(_ proxy: ScrollViewProxy) {
    guard let line = current.max() else { return }
    withAnimation { proxy.scrollTo(line, anchor: .center) }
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
