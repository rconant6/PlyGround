//
//  BVH.swift
//  PlyKit
//

import simd

/// A bounding volume hierarchy over the segments: median split on the longest axis of the centroids,
/// at most leafSize segments per leaf, nodes laid out depth-first (a node's left child is the next node).
struct BVH: Sendable {
  /// One box of the tree: a leaf when count > 0. Copied to the GPU as is: 48 bytes, YarnGeometry.metal's Node.
  struct Node: Sendable {
    var box: AABB
    var start: UInt32  // leaf: its first entry in `order`
    var count: UInt32  // leaf: how many; 0 for an inner node
    var right: UInt32  // inner: the right child's index
  }

  private(set) var nodes: [Node] = []
  private(set) var order: [UInt32]  // segment indices, grouped by leaf
  static let leafSize = 4

  init(_ segments: [FiberSegment]) {
    order = (0..<UInt32(segments.count)).map { $0 }
    guard !segments.isEmpty else { return }  // no nodes: intersect never hits
    let boxes = segments.map(\.bounds)
    let centroids = boxes.map(\.centroid)
    nodes.reserveCapacity(2 * segments.count / Self.leafSize + 1)
    _ = Self.build(0..<segments.count, boxes, centroids, &nodes, &order)
  }

  /// Builds the subtree over order[range] and returns its node's index. The node is appended before
  /// its children, so the left child lands right after it.
  private static func build(
    _ range: Range<Int>,
    _ boxes: [AABB],
    _ centroids: [SIMD3<Float>],
    _ nodes: inout [Node],
    _ order: inout [UInt32],
  ) -> UInt32 {
    let i = nodes.count
    let box = order[range].reduce(AABB.empty) { $0.union(boxes[Int($1)]) }
    // A placeholder until the children exist.
    nodes.append(Node(box: box, start: 0, count: 0, right: 0))

    if range.count <= leafSize {
      nodes[i] = Node(
        box: box,
        start: UInt32(range.lowerBound),
        count: UInt32(range.count),
        right: 0,
      )
      return UInt32(i)
    }

    // Split at the median centroid along the axis the centroids spread furthest. A full sort of the
    // range does it (Swift has no nth_element); the build runs once per swatch.
    let spread = order[range].reduce(AABB.empty) {
      $0.union(AABB(centroids[Int($1)], centroids[Int($1)]))
    }
    let axis = spread.longestAxis
    order[range].sort { centroids[Int($0)][axis] < centroids[Int($1)][axis] }
    let mid = range.lowerBound + range.count / 2

    _ = build(range.lowerBound..<mid, boxes, centroids, &nodes, &order)  // lands at i + 1
    let right = build(mid..<range.upperBound, boxes, centroids, &nodes, &order)
    nodes[i].right = right
    return UInt32(i)
  }

  /// The nearest hit between tMin and tMax, honoring ray.skip: which segment, how far along the ray, and where
  /// across the fiber (FiberSegment.intersect's h).
  func intersect(_ ray: Ray, _ segments: [FiberSegment], tMin: Float, tMax: Float)
    -> (segment: UInt32, t: Float, h: Float)?
  {
    guard !nodes.isEmpty else { return nil }
    let inverse = 1 / ray.direction
    var best: (segment: UInt32, t: Float, h: Float)? = nil
    var far = tMax

    // A fixed stack, like a Zig [64]u32 on the stack: depth stays well under 64 for a million segments.
    var stack: [64 of UInt32] = .init(repeating: 0)
    var top = 1  // stack[0] = 0, the root
    while top > 0 {
      top -= 1
      let i = Int(stack[top])
      let node = nodes[i]
      guard node.box.hit(ray, inverse: inverse, tMin: tMin, tMax: far) else { continue }

      if node.count > 0 {
        for k in order[Int(node.start)..<Int(node.start + node.count)] {
          let segment = segments[Int(k)]
          if let skip = ray.skip, segment.fiber == skip.fiber, skip.segments.contains(segment.index)
          {
            continue
          }
          if let (t, h) = segment.intersect(ray, tMin: tMin, tMax: far) {
            best = (k, t, h)
            far = t  // only nearer hits count from here on
          }
        }
      } else {
        stack[top] = node.right  // pushed first, so the left child is popped first
        stack[top + 1] = UInt32(i + 1)
        top += 2
      }
    }
    return best
  }
}
