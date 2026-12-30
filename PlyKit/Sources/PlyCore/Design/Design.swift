import Foundation

// Design: one design, derive() into a Derived, and its .plyknit file.

/// One design: what the app edits, saves and undoes.
/// A value: copying it is a snapshot.
public struct Design: Hashable, Sendable {
  /// The one .plyknit version: fileData() writes it, and init(fileData:) reads no other.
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

  /// Reads the version first, since a newer file may not decode as a DesignFile. Throws .unsupportedVersion
  /// for a newer file, .unreadable for an older one or anything else.
  public init(fileData: Data) throws(DesignError) {
    let version = try decode(FileHeader.self, from: fileData).version
    guard version <= Self.fileVersion else { throw .unsupportedVersion(version) }
    guard version == Self.fileVersion else { throw .unreadable }

    let file = try decode(DesignFile.self, from: fileData)
    self.init(id: file.id, materials: file.materials, template: file.template, chart: file.chart)

    try validate()
  }

  /// The design as .plyknit JSON.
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

/// The .plyknit JSON shape.
fileprivate struct DesignFile: Codable {
  var version: Int
  var id: UUID
  var materials: Materials
  var template: Template
  var chart: Chart<ColorStitch>
}

/// The one field every version has: read first, to tell whether the rest can be.
fileprivate struct FileHeader: Decodable { var version: Int }
