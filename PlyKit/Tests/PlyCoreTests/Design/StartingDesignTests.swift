#if M95_S1
// Design.starting and Materials.standard(_:): a new design for a template and a yarn weight.
import Testing

@testable import PlyCore

@Suite("Starting design") struct StartingDesignTests {
  @Test(arguments: Template.Kind.allCases, YarnWeight.allCases)
  func everyTemplateAndWeightCanBeSized(_ kind: Template.Kind, _ weight: YarnWeight) throws {
    let d = Design.starting(kind, weight: weight)
    try d.validate()
    #expect(d.template == .standard(kind))
    #expect(d.materials == .standard(weight))
    let derived = d.derive()
    #expect(derived.issues.isEmpty)
    _ = try derived.plan.get()  // a shawl on seed stitch would throw here
  }

  @Test func aWeightsStandardMaterials() throws {
    for weight in YarnWeight.allCases {
      let m = Materials.standard(weight)
      #expect(m.yarn.weight == weight)
      #expect(m.gauge == weight.typicalGauge)
      #expect(m.yarn.metersPerSkein == 200)  // worsted's value since M1, for every weight (to confirm)
      #expect(m.colors == [.natural])
    }
    #expect(Materials.standard == .standard(.worsted))
  }

  @Test func aWorstedScarfIsTheDesignTheAppAlwaysStartedWith() {
    let d = Design.starting(.scarf, weight: .worsted)
    let plain = Design()
    #expect(d.materials == plain.materials && d.template == plain.template && d.chart == plain.chart)
  }

  @Test func everyNewDesignHasItsOwnID() {
    // Two designs with one id would share their knitting progress.
    #expect(Design.starting(.hat, weight: .dk).id != Design.starting(.hat, weight: .dk).id)
  }
}
#endif
