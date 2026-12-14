extension ClosedRange {
  /// Throws 'error' unless the reange holds 'value'. NaN is never inside a range, so finiteness comes for free
  func require(_ value: Bound, or error: DesignError) throws(DesignError) {
    guard contains(value) else { throw error }
  }
}
