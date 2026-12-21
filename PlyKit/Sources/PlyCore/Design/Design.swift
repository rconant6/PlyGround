import Foundation

// Design: one design, derive() into a Derived, and its .plyknit file. Step P8, rewritten in G4 (file version 2).

///  One design: what the app edits, saves and undoes.
///  A value: copying it is a snapshot.
public struct Design: Hashable, Sendable {
  /// v1: a ScarfSpec that held gauge and yarn.
  /// v2: materials and template split apart.
  /// v3: materials gain colors, and each chart cell is a stitch and a color.
  /// v4: the chart gains a repeat box, and stitches gain ktbl, slip and four cables.
  public static let fileVersion = 4

  public var materials: Materials
  public var template: Template
  public var chart: Chart<ColorStitch>

  public init(
    materials: Materials = .standard,
    template: Template = .standard(.scarf),
    chart: Chart<ColorStitch> = .seed,
  ) {
    self.materials = materials
    self.template = template
    self.chart = chart
  }

  /// Reads the header first, then decodes the shape that version wrote. A v1 file migrates to v2 in memory.
  public init(fileData: Data) throws(DesignError) {
    let version = try decode(FileHeader.self, from: fileData).version
    guard version <= Self.fileVersion else { throw .unsupportedVersion(version) }

    switch version {
    case 1:
      let v1 = try decode(DesignFileV1.self, from: fileData)
      self.init(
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
        materials: Materials(gauge: file.materials.gauge, yarn: file.materials.yarn),  // in Natural alone
        template: file.template,
        chart: Chart(file.chart),
      )
    case 3, 4:  // a v3 chart has no box, which decodes as the whole chart
      let file = try decode(DesignFile.self, from: fileData)
      self.init(materials: file.materials, template: file.template, chart: file.chart)
    default:  // 0 or negative: no PlyKit ever wrote it
      throw .unreadable
    }

    try validate()
  }

  /// Always writes the current version, so saving an opened v1 file upgrades it to v2.
  public func fileData() throws(DesignError) -> Data {
    try validate()

    let encoder = JSONEncoder()
    encoder.outputFormatting = [.prettyPrinted, .sortedKeys]

    do {
      return try encoder.encode(
        DesignFile(
          version: Self.fileVersion,
          materials: materials,
          template: template,
          chart: chart,
        )
      )
    } catch {
      throw .unreadable
    }
  }

  public func validate() throws(DesignError) {
    try materials.validate()
    try template.validate()
    try chart.validate()
    let n = materials.colors.count
    guard chart.cells.allSatisfy({ (0..<n).contains($0.color) }) else { throw .invalidColor }
  }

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

///  The .plyknit JSON shape.
// v4: what fileData() writes. v3 files decode through it too: no box means the whole chart.
fileprivate struct DesignFile: Codable {
  var version: Int
  var materials: Materials
  var template: Template
  var chart: Chart<ColorStitch>
}
// v2: read only, never written. Frozen: v2's materials had no colors, and its cells were bare stitches.
fileprivate struct DesignFileV2: Decodable {
  var materials: MaterialsV2
  var template: Template
  var chart: Chart<Stitch>
}
fileprivate struct MaterialsV2: Decodable {
  var gauge: Gauge
  var yarn: Yarn
}
// v1: read only, never written. Frozen: a v1 file must always decode as M1 wrote it,
// even if ScarfSpec changes again, so these don't reuse ScarfSpec.
fileprivate struct DesignFileV1: Decodable {
  var spec: ScarfSpecV1
  var chart: Chart<Stitch>
}

// v1's scarf, which still held gauge and yarn
fileprivate struct ScarfSpecV1: Decodable {
  var widthCm, lengthCm: Double
  var edgeStitches, borderRidges: Int
  var gauge: Gauge
  var yarn: Yarn
}

fileprivate struct FileHeader: Decodable { var version: Int }
