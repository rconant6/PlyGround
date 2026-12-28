import Foundation

// Design: one design, derive() into a Derived, and its .plyknit file.

/// One design: what the app edits, saves and undoes.
/// A value: copying it is a snapshot.
public struct Design: Hashable, Sendable {
  /// v1: a ScarfSpec that held gauge and yarn.
  /// v2: materials and template split apart.
  /// v3: materials gain colors, and each chart cell is a stitch and a color.
  /// v4: the chart gains a repeat box, and stitches gain ktbl, slip and four cables.
  /// v5: the design gains an id, so progress kept apart from the file can find it.
  /// The .plyknit version fileData() writes, and the newest init(fileData:) reads.
  public static let fileVersion = 5

  /// Which design this is, whatever the file is called or wherever it is. Never changes once made, so
  /// knitting progress (kept outside the file) follows the design through renames, moves and devices.
  public let id: UUID
  public var materials: Materials
  public var template: Template
  public var chart: Chart<ColorStitch>

  public init(
    id: UUID = UUID(),
    materials: Materials = .standard,
    template: Template = .standard(.scarf),
    chart: Chart<ColorStitch> = .seed,
  ) {
    self.id = id
    self.materials = materials
    self.template = template
    self.chart = chart
  }

  /// Reads the header first, then decodes the shape that version wrote. An older file becomes a
  /// current design in memory. Throws .unsupportedVersion for a newer file, .unreadable for anything else.
  /// A file from before v5 has no id: it gets one worked out from its bytes, so opening it again before
  /// it's saved finds the same progress. Saving writes that id.
  public init(fileData: Data) throws(DesignError) {
    let version = try decode(FileHeader.self, from: fileData).version
    guard version <= Self.fileVersion else { throw .unsupportedVersion(version) }
    let oldID = legacyID(of: fileData)

    switch version {
    case 1:
      let v1 = try decode(DesignFileV1.self, from: fileData)
      self.init(
        id: oldID,
        materials: Materials(gauge: v1.spec.gauge, yarn: v1.spec.yarn),
        template: .scarf(
          spec: ScarfSpec(
            widthCm: v1.spec.widthCm,
            lengthCm: v1.spec.lengthCm,
            edgeStitches: v1.spec.edgeStitches,
            borderRidges: v1.spec.borderRidges,
          )
        ),
        chart: Chart(v1.chart),
      )
    case 2:
      let file = try decode(DesignFileV2.self, from: fileData)
      self.init(
        id: oldID,
        materials: Materials(gauge: file.materials.gauge, yarn: file.materials.yarn),  // in Natural alone
        template: file.template,
        chart: Chart(file.chart),
      )
    case 3, 4:  // a v3 chart has no box, which decodes as the whole chart
      let file = try decode(DesignFileV4.self, from: fileData)
      self.init(id: oldID, materials: file.materials, template: file.template, chart: file.chart)
    case 5:
      let file = try decode(DesignFile.self, from: fileData)
      self.init(id: file.id, materials: file.materials, template: file.template, chart: file.chart)
    default:  // 0 or negative: no PlyKit ever wrote it
      throw .unreadable
    }

    try validate()
  }

  /// The design as .plyknit JSON. Always writes the current version, so saving an opened older file
  /// upgrades it.
  public func fileData() throws(DesignError) -> Data {
    try validate()

    let encoder = JSONEncoder()
    encoder.outputFormatting = [.prettyPrinted, .sortedKeys]

    do {
      return try encoder.encode(
        DesignFile(
          version: Self.fileVersion,
          id: id,
          materials: materials,
          template: template,
          chart: chart,
        )
      )
    } catch {
      throw .unreadable
    }
  }

  /// A new design for a template and a yarn weight, with a chart that suits the template: the wedge for
  /// a shawl, seed stitch for the rest.
  public static func starting(_ kind: Template.Kind, weight: YarnWeight) -> Design {
    var des = Design(materials: .standard(weight))
    des.replaceTemplate(with: .standard(kind))

    return des
  }

  /// Swaps the template. A shawl needs a chart that grows and the others one that doesn't, so when that
  /// changes, a chart straight from the stitch library is swapped for one that works there. A chart the
  /// knitter has drawn or colored is never replaced: only she can say it's done with.
  public mutating func replaceTemplate(with new: Template) {
    let growthChanged = new.growth != template.growth
    template = new
    guard growthChanged, StitchLibrary.entries.contains(where: { Chart($0.chart) == chart }),
      let starter = StitchLibrary.starter(for: new.growth)
    else { return }
    chart = Chart(starter)
  }

  /// Every part in range, and every chart cell's color in the palette. Not whether the piece can be knit:
  /// that's derive()'s plan and issues.
  public func validate() throws(DesignError) {
    try materials.validate()
    try template.validate()
    try chart.validate()
    let n = materials.colors.count
    guard chart.cells.allSatisfy({ (0..<n).contains($0.color) }) else { throw .invalidColor }
  }

  /// Everything the app shows for this design. Never throws: a design that can't be sized comes back with
  /// the reason in `plan`.
  public func derive() -> Derived {
    template.derive(chart: chart, materials: materials)
  }
}

/// JSON decode with every failure mapped to `.unreadable`: a file that doesn't parse isn't a design.
fileprivate func decode<T: Decodable>(_ type: T.Type, from data: Data) throws(DesignError) -> T {
  do {
    return try JSONDecoder().decode(type, from: data)
  } catch {
    throw .unreadable
  }
}

/// The .plyknit JSON shape, v5: what fileData() writes.
fileprivate struct DesignFile: Codable {
  var version: Int
  var id: UUID
  var materials: Materials
  var template: Template
  var chart: Chart<ColorStitch>
}
/// v3 and v4: read only, never written. Frozen: no id. A v3 chart has no box, which means the whole chart.
fileprivate struct DesignFileV4: Decodable {
  var materials: Materials
  var template: Template
  var chart: Chart<ColorStitch>
}
/// v2: read only, never written. Frozen: v2's materials had no colors, and its cells were bare stitches.
fileprivate struct DesignFileV2: Decodable {
  var materials: MaterialsV2
  var template: Template
  var chart: Chart<Stitch>
}
/// v2's materials, before colors.
fileprivate struct MaterialsV2: Decodable {
  var gauge: Gauge
  var yarn: Yarn
}
/// v1: read only, never written. Frozen: a v1 file must always decode as it was written,
/// even if ScarfSpec changes again, so these don't reuse ScarfSpec.
fileprivate struct DesignFileV1: Decodable {
  var spec: ScarfSpecV1
  var chart: Chart<Stitch>
}

/// v1's scarf, which still held gauge and yarn.
fileprivate struct ScarfSpecV1: Decodable {
  var widthCm, lengthCm: Double
  var edgeStitches, borderRidges: Int
  var gauge: Gauge
  var yarn: Yarn
}

/// The one field every version has: read first, to choose the shape to decode.
fileprivate struct FileHeader: Decodable { var version: Int }

/// A stable id for a file written before ids existed: the same bytes always give the same id.
/// Two 64-bit FNV-1a hashes (Fowler–Noll–Vo, a simple non-cryptographic hash) side by side, marked as a
/// version 8 ("custom") UUID. PlyCore imports Foundation only, so no CryptoKit; nothing here needs to be
/// secret or collision-proof against an attacker, only stable.
fileprivate func legacyID(of data: Data) -> UUID {
  // FNV-1a's published 64-bit offset basis and prime.
  let basis: UInt64 = 0xcbf2_9ce4_8422_2325
  let prime: UInt64 = 0x0000_0100_0000_01b3
  // The second hash starts elsewhere (the golden ratio's bits) so the two halves differ.
  var a = basis
  var b = basis ^ 0x9e37_79b9_7f4a_7c15
  for byte in data {
    a = (a ^ UInt64(byte)) &* prime  // &*: wrapping multiply (Zig's *%)
    b = (b ^ UInt64(byte)) &* prime
  }
  var bytes = [UInt8](repeating: 0, count: 16)
  for i in 0..<8 {
    bytes[i] = UInt8(truncatingIfNeeded: a >> (56 - 8 * i))
    bytes[8 + i] = UInt8(truncatingIfNeeded: b >> (56 - 8 * i))
  }
  bytes[6] = (bytes[6] & 0x0F) | 0x80  // version 8
  bytes[8] = (bytes[8] & 0x3F) | 0x80  // RFC 4122 variant
  return UUID(
    uuid: (
      bytes[0], bytes[1], bytes[2], bytes[3], bytes[4], bytes[5], bytes[6], bytes[7],
      bytes[8], bytes[9], bytes[10], bytes[11], bytes[12], bytes[13], bytes[14], bytes[15],
    )
  )
}
