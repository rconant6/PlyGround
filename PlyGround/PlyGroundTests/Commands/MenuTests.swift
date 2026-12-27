// The real menu bar of the app the tests run in: which items are where, their shortcuts, and that
// they're greyed out with no design in front. Acting on the right window is checked by hand.
import AppKit
import Testing

@testable import PlyGround

@MainActor
@Suite("Menus", .serialized) struct MenuTests {
  /// The visible items of a menu, by the menu's title. SwiftUI fills the bar just after launch, so
  /// this waits up to 5 seconds for the Knit menu.
  private func items(_ menu: String) async throws -> [NSMenuItem] {
    for _ in 0..<50 where submenu("Knit")?.items.isEmpty ?? true {
      try await Task.sleep(for: .milliseconds(100))
    }
    let found = try #require(submenu(menu), "no \(menu) menu")
    found.update()
    return found.items.filter { !$0.isSeparatorItem && !$0.isHidden }
  }
  private func submenu(_ title: String) -> NSMenu? {
    NSApp.mainMenu?.items.first { $0.title == title }?.submenu
  }
  private func item(_ title: String, in menu: String) async throws -> NSMenuItem {
    try #require(try await items(menu).first { $0.title == title }, "no \(title) in \(menu)")
  }
  private func expect(
    _ title: String, in menu: String, key: String, _ modifiers: NSEvent.ModifierFlags = .command,
    sourceLocation: SourceLocation = #_sourceLocation,
  ) async throws {
    let i = try await item(title, in: menu)
    #expect(i.keyEquivalent == key, "\(title)", sourceLocation: sourceLocation)
    #expect(i.keyEquivalentModifierMask == modifiers, "\(title)", sourceLocation: sourceLocation)
  }

  @Test func theViewMenu() async throws {
    let titles = try await items("View").map(\.title)
    #expect(Array(titles.prefix(4)) == ["Chart", "Fabric", "Model", "Knit"])
    for (i, tab) in ["Chart", "Fabric", "Model", "Knit"].enumerated() {
      try await expect(tab, in: "View", key: "\(i + 1)")
    }
    try await expect("Show Setup", in: "View", key: "i", [.command, .option])
    try await expect("Zoom In", in: "View", key: "+")
    try await expect("Zoom Out", in: "View", key: "-")
    try await expect("Default Size", in: "View", key: "0")
  }

  @Test func theChartMenu() async throws {
    #expect(
      try await items("Chart").map(\.title)
        == ["Eraser", "Previous Brush", "Insert from Library", "Repeat Whole Chart"]
    )
    try await expect("Eraser", in: "Chart", key: "e")
    try await expect("Previous Brush", in: "Chart", key: "b")
  }

  @Test func theKnitMenu() async throws {
    #expect(try await items("Knit").map(\.title) == ["Next Row", "Back a Row", "Start Over…"])
    // An arrow's key equivalent is a character in AppKit's private range.
    let right = String(UnicodeScalar(NSRightArrowFunctionKey)!)
    let left = String(UnicodeScalar(NSLeftArrowFunctionKey)!)
    for (title, key) in [("Next Row", right), ("Back a Row", left)] {
      let i = try await item(title, in: "Knit")
      #expect(i.keyEquivalent == key, "\(title)")
      // Contains, not equals: AppKit may add .function or .numericPad to an arrow.
      #expect(i.keyEquivalentModifierMask.isSuperset(of: [.command, .option]), "\(title)")
    }
  }

  @Test func thePatternOut() async throws {
    _ = try await item("Export Pattern…", in: "File")
    try await expect("Copy Pattern", in: "Edit", key: "c", [.command, .shift])
  }

  @Test func withNoDesignInFrontEverythingIsOff() async throws {
    // macOS may reopen a design the app had open; then this can't be checked.
    guard NSDocumentController.shared.documents.isEmpty else {
      try Test.cancel("a design is open")
    }
    let ours = [
      "View": ["Chart", "Fabric", "Model", "Knit", "Show Setup", "Zoom In", "Zoom Out", "Default Size"],
      "Chart": ["Eraser", "Previous Brush", "Repeat Whole Chart"],
      "Knit": ["Next Row", "Back a Row", "Start Over…"],
      "File": ["Export Pattern…"],
      "Edit": ["Copy Pattern"],
    ]
    for (menu, titles) in ours {
      for title in titles {
        let i = try await item(title, in: menu)
        #expect(!i.isEnabled, "\(menu) › \(title)")
        #expect(i.state == .off, "\(menu) › \(title)")
      }
    }
  }

  #if M95_S2  // delete this line and its #endif when you start S2
  @Test func settings() async throws {
    try await expect("Settings…", in: "PlyGround", key: ",")
  }
  #endif

  #if M95_K1  // delete this line and its #endif when you start K1
  @Test func helpIsTheSymbolKey() async throws {
    let titles = try await items("Help").map(\.title)
    #expect(titles.contains("Chart Symbols"))
    #expect(!titles.contains("PlyGround Help"))  // there's no help book behind it
    #expect(try await item("Chart Symbols", in: "Help").isEnabled)  // needs no design
  }
  #endif
}
