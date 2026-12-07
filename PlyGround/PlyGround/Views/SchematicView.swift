// SchematicView: the scarf's shape, dimensions and numbers. Step A7 (stub: the layout builds; fill in from the stage page).
import PlyCore
import SwiftUI

struct SchematicView: View {
  let spec: ScarfSpec
  let plan: Result<ScarfPlan, DesignError>
  let units: Units

  var body: some View {
    ContentUnavailableView("Schematic", systemImage: "rectangle.portrait", description: Text("A7"))
  }
}
