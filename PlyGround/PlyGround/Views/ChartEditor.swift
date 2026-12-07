// ChartEditor: palette, Canvas grid, drag to paint. Step A6 (stub: the layout builds; fill in from the stage page).
import PlyCore
import SwiftUI

struct ChartEditor: View {
  @Bindable var document: KnitDocument

  var body: some View {
    ContentUnavailableView("Chart", systemImage: "square.grid.3x3", description: Text("A6"))
  }
}
