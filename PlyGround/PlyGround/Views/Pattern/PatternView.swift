import PlyCore
import SwiftUI

/// The written pattern, one line per row, with buttons that copy or share it all. The
/// lines the knitter is reading are highlighted, and the list follows them as she knits. A chart mistake that
/// makes the pattern wrong is said above it.
struct PatternView: View {
  let derived: Derived
  /// Indices of the lines to highlight: empty for none.
  var current: Set<Int> = []

  private var text: String {
    PatternText(derived).text
  }

  var body: some View {
    VStack {
      ProblemList(title: PatternText.warning, problems: ChartIssue.messages(derived.blocking))
        .padding([.horizontal, .top], 10)
      ScrollViewReader { proxy in
        List {
          ForEach(derived.pattern.enumerated(), id: \.offset) { i, line in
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
}
