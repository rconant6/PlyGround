// Derived: everything the app shows, derived from a Design. Step P8.

///  Everything the app shows, derived from a design
public struct Derived: Equatable, Sendable {
  public let plan: Result<Plan, DesignError>
  public let issues: [ChartIssue]
  public let lines: [PatternLine]  // the written pattern and what each line covers; empty when the plan fails
  /// The written pattern's text, line by line.
  public var pattern: [String] { lines.map(\.text) }
  public let fabric: Fabric?  // nil when the plan fails
  public let yarn: [YarnUse] // one per palette color, in order: empty when the plan fails
  public let guide: KnitGuide?  // every row as the knitter meets it; nil when the plan fails
}
