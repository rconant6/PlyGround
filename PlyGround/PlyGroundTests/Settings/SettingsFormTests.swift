// SettingsForm: the choices it offers. The form itself is checked by eye.
import PlyCore
import Testing

@testable import PlyGround

@MainActor
@Suite("Settings form") struct SettingsFormTests {
  @Test func theChartSizesIncludeTheStandardAndFitTheZoom() {
    // A Picker whose selection isn't among its choices shows nothing.
    #expect(SettingsForm.zooms.contains(Setting.chartZoom.standard))
    #expect(SettingsForm.zooms.allSatisfy { WindowModel.zoomRange.contains($0) })
    #expect(SettingsForm.zooms == SettingsForm.zooms.sorted())
  }
}
