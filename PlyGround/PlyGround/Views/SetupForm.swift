// SetupForm: yarn, gauge, size and border. Step A5 (stub: the layout builds; fill in from the stage page).
import PlyCore
import SwiftUI

struct SetupForm: View {
  @Bindable var document: KnitDocument
  let units: Units

  var body: some View {
    ContentUnavailableView("Setup", systemImage: "slider.horizontal.3", description: Text("A5"))
  }
}
