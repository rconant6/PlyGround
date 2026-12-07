import Foundation

// Design and Derived: one design, what it derives to, and its .plyknit file. Step P8.

///  One design: what the app edits, saves and undoes.
///  A value: copying it is a snapshot.
public struct Design: Hashable, Sendable {
  public static let fileVersion = 1

  public var spec: ScarfSpec
  public var chart: Chart

  public init(spec: ScarfSpec = .standard, chart: Chart = .seed) {
    self.spec = spec
    self.chart = chart
  }
  public init(fileData: Data) throws(DesignError) {
    let decoder = JSONDecoder()

    let version: Int
    do {
      version = try decoder.decode(FileHeader.self, from: fileData).version
    } catch {
      throw .unreadable
    }

    guard version <= Self.fileVersion else { throw .unsupportedVersion(version) }
    guard version >= 1 else { throw .unreadable }

    let file: DesignFile
    do {
      file = try decoder.decode(DesignFile.self, from: fileData)
    } catch {
      throw .unreadable
    }

    self.init(spec: file.spec, chart: file.chart)
    try validate()
  }

  public func fileData() throws(DesignError) -> Data {
    try validate()

    let encoder = JSONEncoder()
    encoder.outputFormatting = [.prettyPrinted, .sortedKeys]

    do {
      return try encoder.encode(DesignFile(version: Self.fileVersion, spec: spec, chart: chart))
    } catch {
      throw .unreadable
    }
  }

  public func validate() throws(DesignError) {
    try spec.validate()
    try chart.validate()
  }

  public func derive() -> Derived {
    let plan = Result { () throws(DesignError) in try spec.plan(body: chart) }

    let pattern: [String] =
      switch plan {
      case .success(let p): PatternWriter.pattern(spec: spec, plan: p, chart: chart)
      case .failure: []
      }
    return Derived(plan: plan, issues: chart.issues(), pattern: pattern)
  }
}

///  Everything the app shows, derived from a design
public struct Derived: Equatable, Sendable {
  public let plan: Result<ScarfPlan, DesignError>
  public let issues: [ChartIssue]
  public let pattern: [String]  // empty when the plan fails
}

///  The .plyknit JSON shape.
struct DesignFile: Codable {
  var version: Int
  var spec: ScarfSpec
  var chart: Chart
}

private struct FileHeader: Decodable { var version: Int }
