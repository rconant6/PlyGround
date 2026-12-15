// Derived: everything the app shows, derived from a Design. Step P8.

///  Everything the app shows, derived from a design
public struct Derived: Equatable, Sendable {
  public let plan: Result<Plan, DesignError>
  public let issues: [ChartIssue]
  public let pattern: [String]  // empty when the plan fails
  public let fabric: Fabric?  // nil when the plan fails
  public let yarn: [YarnUse] // one per palette color, in order: empty when the plan fails
}
