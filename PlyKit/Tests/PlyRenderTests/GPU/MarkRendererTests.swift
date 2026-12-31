// The mark shaders, one mark at a time from hand-made instances, then whole fabrics through FabricRenderer.
// Uses the Mac's own GPU.
#if M10_5_R2
import Metal
import PlyCore
import Testing
import simd

@testable import PlyRender

@MainActor
@Suite("Mark renderer", .enabled(if: systemDevice() != nil, "needs a Metal device"))
struct MarkRendererTests {
  private let device = systemDevice()!
  private let size = 128
  private let k = Stitch.knit

  typealias Color = (r: Int, g: Int, b: Int)

  /// A frame cleared to blue, drawn by `encode`. Returns the color at (x, y), 0...1 across, y up.
  private func frame(
    _ encode: (MTLRenderPassDescriptor, MTLCommandBuffer) throws -> Void
  ) throws -> [UInt8] {
    let desc = MTLTextureDescriptor.texture2DDescriptor(
      pixelFormat: .bgra8Unorm, width: size, height: size, mipmapped: false)
    desc.usage = [.renderTarget]
    desc.storageMode = .shared
    let texture = try #require(device.makeTexture(descriptor: desc))
    let pass = MTLRenderPassDescriptor()
    pass.colorAttachments[0].texture = texture
    pass.colorAttachments[0].loadAction = .clear
    pass.colorAttachments[0].clearColor = MTLClearColor(red: 0, green: 0, blue: 1, alpha: 1)
    pass.colorAttachments[0].storeAction = .store
    let commands = try #require(device.makeCommandQueue()?.makeCommandBuffer())
    try encode(pass, commands)
    commands.commit()
    commands.waitUntilCompleted()
    var bytes = [UInt8](repeating: 0, count: size * size * 4)
    texture.getBytes(&bytes, bytesPerRow: size * 4, from: MTLRegionMake2D(0, 0, size, size), mipmapLevel: 0)
    return bytes
  }

  private func color(_ bytes: [UInt8], _ x: Float, _ y: Float) -> Color {
    let i = ((size - 1 - Int(y * Float(size))) * size + Int(x * Float(size))) * 4  // row 0 is the top; BGRA
    return (Int(bytes[i + 2]), Int(bytes[i + 1]), Int(bytes[i]))
  }

  // MARK: one mark

  /// These marks alone, in red yarn, over the blue. The frame is 4 × 4 cm of 1 cm cells, its corner at (0, 0).
  private func drawn(_ marks: [MarkInstance]) throws -> (Float, Float) -> Color {
    let library = try FabricRenderer.makeLibrary(device: device)
    let desc = MTLRenderPipelineDescriptor()
    desc.vertexFunction = library.makeFunction(name: "markVertex")
    desc.fragmentFunction = library.makeFunction(name: "markFragment")
    let target = desc.colorAttachments[0]!
    target.pixelFormat = .bgra8Unorm
    target.isBlendingEnabled = true
    target.sourceRGBBlendFactor = .sourceAlpha
    target.destinationRGBBlendFactor = .oneMinusSourceAlpha
    let state = try device.makeRenderPipelineState(descriptor: desc)

    // 0...4 cm to clip space's −1...1.
    var view = matrix_identity_float4x4
    view.columns.0.x = 0.5
    view.columns.1.y = 0.5
    view.columns.3 = SIMD4(-1, -1, 0, 1)
    var uniforms = FabricUniforms(viewProjection: view, stitchSize: SIMD2(1, 1))
    let palette = Palette(yarn: SIMD4(1, 0, 0, 1)).padded

    let bytes = try frame { pass, commands in
      let enc = try #require(commands.makeRenderCommandEncoder(descriptor: pass))
      enc.setRenderPipelineState(state)
      enc.setVertexBytes(marks, length: MemoryLayout<MarkInstance>.stride * marks.count, index: 0)
      enc.setVertexBytes(&uniforms, length: MemoryLayout<FabricUniforms>.stride, index: 1)
      enc.setFragmentBytes(palette, length: MemoryLayout<SIMD4<Float>>.stride * palette.count, index: 0)
      enc.drawPrimitives(type: .triangleStrip, vertexStart: 0, vertexCount: 4, instanceCount: marks.count)
      enc.endEncoding()
    }
    return { x, y in color(bytes, x / 4, y / 4) }
  }

  private func mark(
    _ look: MarkLook, bottom: SIMD2<Float>, top: SIMD2<Float>, width: Float, count: UInt32,
  ) -> MarkInstance {
    MarkInstance(bottom: bottom, top: top, width: width, look: look.rawValue, color: 0, count: count)
  }

  @Test func theMarkShadersCompile() throws {
    let names = try FabricRenderer.makeLibrary(device: device).functionNames
    #expect(names.contains("markVertex") && names.contains("markFragment"))
  }

  @Test func aStrandSlants() throws {
    // 2 wide, its middle from x = 1 at the bottom to x = 3 at the top.
    let at = try drawn([mark(.strand, bottom: SIMD2(1, 0), top: SIMD2(3, 4), width: 2, count: 2)])
    #expect(at(0.5, 0.2).r > 60 && at(0.5, 0.2).b < 30)  // yarn or its shadow, never the blue
    #expect(at(3.5, 3.8).r > 60 && at(3.5, 3.8).b < 30)
    #expect(at(0.5, 3.8).b > 200 && at(3.5, 0.2).b > 200)  // the other two corners are outside it
  }

  @Test func aStrandIsMadeOfVs() throws {
    // Upright and one stitch wide it's a knit column: yarn on the leg, shadow between the legs near the top.
    let at = try drawn([mark(.strand, bottom: SIMD2(2, 0), top: SIMD2(2, 4), width: 1, count: 1)])
    for row in 0..<4 {
      let y = Float(row)
      #expect(at(1.5 + 0.32, y + 0.51).r > 200, "row \(row)")  // halfway up the left leg, as RendererTests
      #expect(at(2, y + 0.9).r < 160, "row \(row)")
    }
  }

  @Test func theVsSitLevelWithTheRows() throws {
    // They count from the piece's bottom, not the mark's: starting a third of a row up moves nothing.
    let a = try drawn([mark(.strand, bottom: SIMD2(2, 0), top: SIMD2(2, 4), width: 1, count: 1)])
    let b = try drawn([mark(.strand, bottom: SIMD2(2, 0.33), top: SIMD2(2, 4), width: 1, count: 1)])
    for y in stride(from: Float(0.6), to: 4, by: 0.17) {
      for x in [Float(1.8), 2, 2.2] {
        #expect(abs(a(x, y).r - b(x, y).r) <= 12, "(\(x), \(y))")
      }
    }
  }

  @Test func aStrandIsDarkerAtItsEdges() throws {
    // So it stands off what it crosses. Two stitches wide: the same place in a V, by the edge and by the middle.
    let at = try drawn([mark(.strand, bottom: SIMD2(2, 0), top: SIMD2(2, 4), width: 2, count: 2)])
    // 0.08 in from the left edge, against 0.08 in from the stitch boundary down the middle.
    #expect(at(1.08, 1.85).r + 20 < at(2.08, 1.85).r)
  }

  @Test func theBedsHideWhatsUnderThem() throws {
    // Knit: the gap's color all over, 0.45 of the yarn: 115 of 255.
    let knit = try drawn([mark(.knitBed, bottom: SIMD2(2, 0), top: SIMD2(2, 4), width: 4, count: 4)])
    for x in [Float(0.1), 1.3, 2.5, 3.9] {
      let c = knit(x, 1.7)
      #expect(abs(c.r - 115) <= 3 && c.g < 5 && c.b < 5, "\(x): \(c)")
    }
    // Purl: a lit bump across the middle of each stitch, the gap above and below it.
    let purl = try drawn([mark(.purlBed, bottom: SIMD2(2, 0), top: SIMD2(2, 4), width: 4, count: 4)])
    for x in [Float(0.5), 1.5, 2.5, 3.5] {
      #expect(purl(x, 1.5).r > 200 && purl(x, 1.95).r < 130 && purl(x, 1.95).b < 5, "\(x)")
    }
  }

  @Test func aBobbleIsABall() throws {
    let at = try drawn([mark(.bobble, bottom: SIMD2(2, 1), top: SIMD2(2, 3), width: 2, count: 1)])
    #expect(at(2, 2).r > 240)
    #expect(at(2.9, 2).r < at(2.5, 2).r && at(2.9, 2).r > 100)  // it falls away toward its edge
    #expect(at(2.85, 2.85).b > 200 && at(1.15, 1.15).b > 200)  // the corners are outside the circle
  }

  @Test func aWrapShowsItsTurns() throws {
    // 4 turns over 3 wide and 2 high: each turn is 0.5, and lit along its own middle.
    let at = try drawn([mark(.wrap, bottom: SIMD2(2, 1), top: SIMD2(2, 3), width: 3, count: 4)])
    for turn in 0..<4 {
      let middle = 1.25 + 0.5 * Float(turn)
      #expect(at(2, middle).r > 230, "turn \(turn)")
      if turn > 0 { #expect(at(2, middle - 0.25).r + 40 < at(2, middle).r, "below turn \(turn)") }
    }
    #expect(at(0.52, 1.02).b > 150)  // round ends: the corner is outside
  }

  @Test func theLastMarkIsOnTop() throws {
    let bed = mark(.knitBed, bottom: SIMD2(2, 0), top: SIMD2(2, 4), width: 4, count: 4)
    let ball = mark(.bobble, bottom: SIMD2(2, 1), top: SIMD2(2, 3), width: 2, count: 1)
    #expect(try drawn([bed, ball])(2, 2).r > 240)
    #expect(try drawn([ball, bed])(2, 2).r < 130)
  }

  // MARK: through the renderer

  /// Red is A and green is B.
  private let palette = Palette(colors: [
    YarnColor(name: "Red", red: 1, green: 0, blue: 0), YarnColor(name: "Green", red: 0, green: 1, blue: 0),
  ])

  private func renderer(_ rows: [[ColorStitch]]) throws -> FabricRenderer {
    let r = try FabricRenderer(device: device, pixelFormat: .bgra8Unorm)
    r.palette = palette
    r.show(FabricGeometry(fabric: fabric(colored: rows)))
    return r
  }
  private func rendered(_ r: FabricRenderer) throws -> [UInt8] {
    let view = SIMD2<Float>(Float(size), Float(size))
    return try frame { r.encode($0, viewSize: view, into: $1) }
  }
  /// The color at (x, y) cm of a square piece `side` cm across, fitted into the frame with its margin.
  private func at(_ bytes: [UInt8], _ x: Float, _ y: Float, side: Float) -> Color {
    func place(_ v: Float) -> Float { 0.5 + (v / side - 0.5) / FabricCamera.margin }
    return color(bytes, place(x), place(y))
  }
  /// `side` × `side` knits in A, with `row` in the middle row.
  private func piece(_ side: Int, middle row: [ColorStitch]? = nil) -> [[ColorStitch]] {
    var rows = Array(repeating: Array(repeating: ColorStitch(k), count: side), count: side)
    if let row { rows[side / 2] = row }
    return rows
  }

  @Test func aCrossingIsDrawnOverItsRowsOnly() throws {
    // A C4F filling row 4 of 8 × 8, twice: it spreads over 2.8 rows, 3.1 to 5.9.
    let cable = try rendered(renderer(piece(8, middle: Array(repeating: ColorStitch(.c4f), count: 8))))
    let plain = try rendered(renderer(piece(8)))
    func differences(rowsFrom low: Float, to high: Float) -> Int {
      var n = 0
      for y in stride(from: low, to: high, by: 0.1) {
        for x in stride(from: Float(0.05), to: 8, by: 0.1) {
          if abs(at(cable, x, y, side: 8).r - at(plain, x, y, side: 8).r) > 20 { n += 1 }
        }
      }
      return n
    }
    #expect(differences(rowsFrom: 3.3, to: 5.7) > 300)  // of 1920
    #expect(differences(rowsFrom: 0.1, to: 2.9) == 0)
    #expect(differences(rowsFrom: 6.1, to: 7.9) == 0)
  }

  @Test func aLeftCrossMirrorsARightOne() throws {
    let left = try rendered(renderer(piece(4, middle: Array(repeating: ColorStitch(.c4f), count: 4))))
    let right = try rendered(renderer(piece(4, middle: Array(repeating: ColorStitch(.c4b), count: 4))))
    #expect(left != right)
    var off = 0
    for y in 0..<size {
      for x in 0..<size
      where abs(Int(left[(y * size + x) * 4 + 2]) - Int(right[(y * size + size - 1 - x) * 4 + 2])) > 40 {
        off += 1
      }
    }
    #expect(off < size * size / 100, "\(off) pixels")  // the odd pixel on an edge
  }

  @Test func aBobbleStandsOnTheKnitsAroundIt() throws {
    // One in B in the middle of 5 × 5 knits in A. It's 1.75 cm across, so it covers part of its neighbors.
    var row = Array(repeating: ColorStitch(k), count: 5)
    row[2] = ColorStitch(.bobble(Bobble()), color: 1)
    let bytes = try rendered(renderer(piece(5, middle: row)))
    let plain = try rendered(renderer(piece(5)))
    let middle = at(bytes, 2.5, 2.5, side: 5)
    #expect(middle.g > 240 && middle.r < 10, "\(middle)")
    #expect(at(bytes, 1.8, 2.5, side: 5).g > 80)  // 0.7 from its middle, on the next stitch
    // Its square's corners are clear, so the stitches there are as they were.
    for (x, y) in [(Float(1.7), Float(1.7)), (3.3, 1.7), (1.7, 3.3), (3.3, 3.3)] {
      #expect(at(bytes, x, y, side: 5) == at(plain, x, y, side: 5), "(\(x), \(y))")
    }
  }

  @Test func aWrapIsABeltAcrossItsStitches() throws {
    // 3 stitches in B, wrapped twice. The belt is 0.6 of a row high, and the knits show above and below it.
    let a = ColorStitch(k), b = ColorStitch(k, color: 1), w = ColorStitch(.wrap(Wrap()), color: 1)
    let wrapped = try rendered(renderer(piece(5, middle: [a, w, w, w, a])))
    let plain = try rendered(renderer(piece(5, middle: [a, b, b, b, a])))
    for x in [Float(2), 2.5, 3] {  // between the legs and between the stitches: the belt covers the gaps
      #expect(at(wrapped, x, 2.35, side: 5).g > 200 && at(wrapped, x, 2.65, side: 5).g > 200, "\(x)")
      #expect(at(wrapped, x, 2.05, side: 5) == at(plain, x, 2.05, side: 5), "\(x)")
      #expect(at(wrapped, x, 2.95, side: 5) == at(plain, x, 2.95, side: 5), "\(x)")
    }
  }

  @Test func aBobbleIsDrawnOverTheCrossingBelowIt() throws {
    // The C4F in row 2 reaches up to 3.9, past the middle of the bobble in row 3.
    var rows = piece(5)
    for i in 0..<4 { rows[2][i] = ColorStitch(.c4f) }
    rows[3][2] = ColorStitch(.bobble(Bobble()), color: 1)
    let middle = at(try rendered(renderer(rows)), 2.5, 3.5, side: 5)
    #expect(middle.g > 240 && middle.r < 10, "\(middle)")
  }

  @Test func marksGoWhenTheFabricHasNone() throws {
    let plain = try rendered(renderer(piece(5)))
    let r = try renderer(piece(5, middle: [ColorStitch(k)] + Array(repeating: ColorStitch(.c4f), count: 4)))
    #expect(try rendered(r) != plain)
    r.show(FabricGeometry(fabric: fabric(colored: piece(5))))
    #expect(try rendered(r) == plain)
    r.show(FabricGeometry(fabric: fabric([])))  // nothing at all: only the clear color
    #expect(color(try rendered(r), 0.5, 0.5) == (0, 0, 255))
  }
}
#endif
