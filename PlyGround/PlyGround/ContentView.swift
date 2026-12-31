//
//  ContentView.swift
//  PlyGround
//
//  Created by Randy Conant on 12/6/26.
//

import PlyCore
import SwiftUI
import UniformTypeIdentifiers

// MARK: View

/// The window: the chart, the fabric, the piece on the model or knitting mode fills the center. On the left, a
/// collapsible sidebar with the piece's shape over the written pattern; on the right, the setup form as a
/// collapsible inspector.
struct ContentView: View {
  let document: KnitDocument
  @State private var window: WindowModel

  @Environment(ProgressStore.self) private var progress
  @Environment(\.undoManager) private var undo
  /// The document's file. Its fileURL is nil until the first save.
  @Environment(\.documentConfiguration) private var file

  /// What fills the center, per window and restored with it.
  @SceneStorage("center") private var storedCenter: Center = .chart
  /// Whether the setup inspector is open: per window, and restored with it.
  @SceneStorage("showSetup") private var storedSetup = true

  @AppStorage(.units) private var units: Units

  @State private var showSpread = false
  /// Why the last export failed: nil when there's nothing to report.
  @State private var exportError: String?

  init(document: KnitDocument) {
    self.document = document
    self._window = State(
      initialValue: WindowModel(document: document, zoom: Setting.chartZoom.value())
    )
  }

  var body: some View {
    NavigationSplitView {
      SidebarSplit {
        SchematicView(
          design: document.design,
          plan: document.derived.plan,
          yarn: document.derived.yarn,
          misses: document.derived.misses,
          units: units,
        )
        // Room for the drawing's 180-point floor, the numbers under it (up to ~8 lines with
        // several colors) and the padding; less and the last lines are cut off.
        // A size warning takes about 110 more, wrapped at the narrowest sidebar.
        .frame(minHeight: 340 + missRoom, idealHeight: 380 + missRoom)
      } bottom: {
        PatternView(derived: document.derived, current: currentLines)
          .frame(minHeight: 200)
      }
      .navigationSplitViewColumnWidth(min: 300, ideal: 380, max: 560)
    } detail: {
      Group {
        switch window.center {
        case .chart: ChartEditor(window: window)
        case .knit: KnitPane(window: window)
        case .fabric:
          FabricPane(derived: document.derived, colors: document.design.materials.colors)
        case .model:
          ModelPane(
            derived: document.derived,
            colors: document.design.materials.colors,
            template: document.design.template,
          )
        }
      }
      .inspector(isPresented: $window.showSetup) {
        SetupForm(document: document, units: units)
          .inspectorColumnWidth(min: 260, ideal: 300, max: 400)
      }
    }
    .toolbar {
      ToolbarItem(placement: Self.centerPlacement) {
        Picker("View", selection: $window.center) {
          ForEach(Center.allCases, id: \.self) { Text($0.name) }
        }
        .pickerStyle(.segmented)
        .fixedSize()
      }
      ToolbarItem {
        Picker("Units", selection: $units) {
          ForEach(Units.allCases, id: \.self) { Text($0.lengthLabel) }
        }
        .pickerStyle(.segmented)
        .fixedSize()  // on the iPad a segmented picker in the bar otherwise stretches to fill it
      }
      ToolbarItem {
        Button {
          showSpread.toggle()
        } label: {
          Label("Spread evenly", systemImage: "plusminus")
        }
        .help("Increase or decrease evenly across a row")
        .popover(isPresented: $showSpread) { SpreadCalculator() }
      }
      ToolbarItem {
        Button {
          window.showSetup.toggle()
        } label: {
          Label("Setup", systemImage: "sidebar.trailing")
        }
        .help(window.showSetup ? "Hide setup" : "Show setup")
      }
      #if os(iOS)
        ToolbarItem {
          Menu("More", systemImage: "ellipsis.circle") {
            Button("Settings", systemImage: "gearshape") { window.sheet = .settings }
            Button("Chart Symbols", systemImage: "square.grid.3x3") { window.sheet = .symbols }
          }
        }
      #endif
    }
    #if os(iOS)
      // On the Mac these are windows of their own.
      .sheet(item: $window.sheet) { sheet in
        NavigationStack {
          Group {
            switch sheet {
            case .settings: SettingsForm().navigationTitle("Settings")
            case .symbols: SymbolKey().navigationTitle("Chart Symbols")
            }
          }
          .navigationBarTitleDisplayMode(.inline)
          .toolbar {
            ToolbarItem(placement: .confirmationAction) {
              Button("Done") { window.sheet = nil }
            }
          }
        }
      }
    #endif
    .confirmationDialog(
      "Export a pattern with mistakes?",
      isPresented: $window.confirmExport
    ) {
      Button("Export Anyway") { window.exporting = true }
    } message: {
      Text(ChartIssue.messages(document.derived.blocking).joined(separator: "\n"))
    }
    .fileExporter(
      isPresented: $window.exporting,
      item: PatternText(document.derived),
      contentTypes: [.plainText],
      defaultFilename: exportName
    ) { result in
      if case .failure(let error) = result { exportError = error.localizedDescription }
    }
    .alert(
      "Couldn't export the pattern",
      isPresented: Binding(get: { exportError != nil }, set: { if !$0 { exportError = nil } }),
      presenting: exportError
    ) { _ in
      Button("OK") {}
    } message: {
      Text($0)
    }
    // The menus find the front window's model through this.
    .focusedSceneValue(\.window, window)
    .onChange(of: undo, initial: true) { window.undo = undo }
    // @SceneStorage only works inside a view, so the view copies it into the model and back.
    .onAppear {
      window.center = storedCenter
      window.showSetup = storedSetup
    }
    .onChange(of: window.center) { storedCenter = window.center }
    .onChange(of: window.showSetup) { storedSetup = window.showSetup }
  }

  /// Extra height for the size warnings, in points (a look).
  private var missRoom: CGFloat { CGFloat(document.derived.misses.count) * 110 }

  /// The exported pattern's suggested name: the design's own file name, once it has one.
  private var exportName: String {
    file?.fileURL?.deletingPathExtension().lastPathComponent ?? "Pattern"
  }

  /// The pattern lines to highlight: the ones being read at the knitter's row. None on a fresh start
  /// unless the Knit tab is showing, so a design being drawn isn't marked up.
  private var currentLines: Set<Int> {
    guard let guide = document.derived.guide else { return [] }
    let row = progress.progress(for: document.design.id).clamped(to: guide).row
    guard row > 1 || window.center == .knit else { return [] }
    return Set(guide.lines(atRow: row))
  }
}

extension ContentView {
  /// Where the Chart / Fabric / Model / Knit switch sits. The Mac's title bar centers it. On the iPad the
  /// principal spot is the document's title, whose tap opens rename: there it goes leading instead.
  fileprivate static var centerPlacement: ToolbarItemPlacement {
    #if os(macOS)
      .principal
    #else
      .topBarLeading
    #endif
  }
}

#Preview {
  ContentView(document: KnitDocument())
    .environment(ProgressStore(folder: FileManager.default.temporaryDirectory))
}

/// The sidebar's two parts, one above the other: a draggable split on the Mac, a plain stack on the
/// iPad (VSplitView is AppKit's). Serves only ContentView.
fileprivate struct SidebarSplit<Top: View, Bottom: View>: View {
  @ViewBuilder let top: Top
  @ViewBuilder let bottom: Bottom

  var body: some View {
    #if os(macOS)
      VSplitView {
        top
        bottom
      }
    #else
      VStack(spacing: 0) {
        top
        Divider()
        bottom
      }
    #endif
  }
}
