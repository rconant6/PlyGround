// Derived: everything the app shows, derived from a Design. Step P8.

///  Everything the app shows, derived from a design
public struct Derived: Equatable, Sendable {
  public let plan: Result<ScarfPlan, DesignError>
  public let issues: [ChartIssue]
  public let pattern: [String]  // empty when the plan fails
}
