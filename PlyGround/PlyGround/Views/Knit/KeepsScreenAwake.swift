// KeepsScreenAwake: stops the iPad from locking while a view shows. Knitting takes minutes between
// taps, longer than the auto-lock. The Mac keeps its own display sleep setting.
import SwiftUI

extension View {
  /// While this view shows and `on` is true, the iPad's screen stays on.
  func keepsScreenAwake(_ on: Bool) -> some View {
    modifier(KeepsScreenAwake(on: on))
  }
}

/// The modifier behind keepsScreenAwake(_:). Does nothing on the Mac.
fileprivate struct KeepsScreenAwake: ViewModifier {
  let on: Bool
  @State private var id = UUID()

  func body(content: Content) -> some View {
    #if os(iOS)
      content
        .onChange(of: on, initial: true) { _, on in Self.set(id, on) }
        .onAppear { Self.set(id, on) }
        .onDisappear { Self.set(id, false) }
    #else
      content
    #endif
  }

  #if os(iOS)
    /// The views asking now. The app has one switch for all its windows, so it goes off only when the
    /// last of them has gone.
    private static var asking: Set<UUID> = []

    /// Adds or removes one view's ask, and sets the app's switch to match.
    private static func set(_ id: UUID, _ on: Bool) {
      if on { asking.insert(id) } else { asking.remove(id) }
      UIApplication.shared.isIdleTimerDisabled = !asking.isEmpty
    }
  #endif
}
