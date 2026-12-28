/// Everything the app shows, derived from a Design.
public struct Derived: Equatable, Sendable {
  /// The sizes and counts, or why the design can't be sized.
  public let plan: Result<Plan, DesignError>
  /// The chart's problems, found whether or not the plan works.
  public let issues: [ChartIssue]
  public let lines: [PatternLine]  // the written pattern and what each line covers; empty when the plan fails
  /// The written pattern's text, line by line.
  public var pattern: [String] { lines.map(\.text) }
  public let fabric: Fabric?  // nil when the plan fails
  public let yarn: [YarnUse] // one per palette color, in order; empty when the plan fails
  public let guide: KnitGuide?  // every row as the knitter meets it; nil when the plan fails
}
