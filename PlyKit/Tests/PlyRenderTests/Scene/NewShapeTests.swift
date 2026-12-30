// A shape for every stitch. FabricGeometry force-unwraps StitchShape(_:), so a nil here is a crash there.
import PlyCore
import Testing

@testable import PlyRender

@Suite("New shapes") struct NewShapeTests {
  @Test(arguments: StitchGroup.allCases.flatMap(\.stitches))
  func onlyNoStitchHasNone(_ s: Stitch) {
    #expect((StitchShape(s) == nil) == (s == .noStitch))
  }

  @Test func theTable() {
    // Looks, to confirm: a decrease leans the way it's named to, a purled one shows as a bump.
    let table: [(Stitch, StitchShape)] = [
      (.p2tog, .purl), (.ssp, .purl), (.k3tog, .leanRight), (.sssk, .leanLeft), (.sk2p, .leanLeft),
      (.cdd, .centered), (.m1L, .knit), (.m1R, .knit), (.kfb, .knit),
      (.cable(Cable(over: 3, under: 1, cross: .back, purled: true)), .knit),
    ]
    for (stitch, shape) in table { #expect(StitchShape(stitch) == shape, "\(stitch)") }
  }

  #if M10_5_S2
  @Test func bobblesAndWrapsStandOnAKnit() {
    #expect(StitchShape(.bobble(Bobble())) == .knit && StitchShape(.wrap(Wrap())) == .knit)
  }
  #endif

  @Test func aFabricOfEverythingIsPlaced() {
    let all = StitchGroup.allCases.flatMap(\.stitches).filter { $0 != .noStitch }
    #expect(FabricGeometry(fabric: fabric([all])).instances.count == all.count)
  }
}
