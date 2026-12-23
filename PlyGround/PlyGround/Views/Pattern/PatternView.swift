// PatternView: the written pattern, one line per row, with a button that copies it all. The lines the
// knitter is reading are highlighted, and the list follows them as she knits.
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
      Button("Copy pattern") {
        // A pasteboard must be cleared before writing, or setData is refused.
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setData(
          lines.joined(separator: "\n").data(using: .utf8),
          forType: .string,
        )
      }
      .padding(.bottom, 12)  // off the window's bottom edge
    }
  }

  /// Brings the last highlighted line to the middle of the list: the rest sit just above it.
  private func follow(_ proxy: ScrollViewProxy) {
    guard let line = current.max() else { return }
    withAnimation { proxy.scrollTo(line, anchor: .center) }
  }
}
