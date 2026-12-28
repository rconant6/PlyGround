//
//  Film.swift
//  PlyKit
//
//  Created by Randy Conant on 12/15/26.
//

import CoreGraphics
import Foundation

/// The running sum of every pass, in linear light, and the image it makes.
public struct Film: Sendable {
  public let width: Int
  public let height: Int
  public private(set) var passes: Int = 0
  var sum: [SIMD3<Float>]  // width x height, row-major from the top

  /// A black film: no passes yet.
  public init(width: Int, height: Int) {
    self.width = width
    self.height = height
    self.sum = .init(repeating: .zero, count: width * height)
  }

  /// Adds one pass's samples for these rows (values.count == rows.count × width).
  mutating func add(rows: Range<Int>, _ values: [SIMD3<Float>]) {
    precondition(values.count == rows.count * width, "one value per pixel of these rows")
    let start = rows.lowerBound * width
    for (i, value) in values.enumerated() { sum[start + i] += value }
  }

  /// Replaces the running sum with the GPU's, width × height float3s (16 bytes each, as SIMD3<Float>), and
  /// counts the pass.
  mutating func replaceSum(from gpu: UnsafeRawPointer) {
    sum.withUnsafeMutableBytes { dest in
      dest.copyMemory(from: UnsafeRawBufferPointer(start: gpu, count: dest.count))
    }
    finishPass()
  }

  /// Counts a pass once all its rows are in.
  mutating func finishPass() { passes += 1 }

  /// sum / passes; 0 before the first.
  func mean(x: Int, y: Int) -> SIMD3<Float> {
    passes == 0 ? .zero : sum[y * width + x] / Float(passes)
  }

  /// The picture so far: mean × exposure, filmic, sRGB-encoded, 8 bits a channel, in the sRGB space.
  public func cgImage(exposure: Float = 1) -> CGImage? {
    // The 4th byte of each pixel stays 255.
    var bytes = [UInt8](repeating: 255, count: 4 * width * height)
    for y in 0..<height {
      for x in 0..<width {
        let c = ColorSpace.filmic(mean(x: x, y: y) * exposure)
        let i = 4 * (y * width + x)
        bytes[i] = UInt8((ColorSpace.encode(c.x) * 255).rounded())
        bytes[i + 1] = UInt8((ColorSpace.encode(c.y) * 255).rounded())
        bytes[i + 2] = UInt8((ColorSpace.encode(c.z) * 255).rounded())
      }
    }
    guard let space = CGColorSpace(name: CGColorSpace.sRGB),
      let provider = CGDataProvider(data: Data(bytes) as CFData)
    else { return nil }
    // RGBX: 32 bits a pixel, the last byte padding (noneSkipLast), so the image has no alpha.
    return CGImage(
      width: width,
      height: height,
      bitsPerComponent: 8,
      bitsPerPixel: 32,
      bytesPerRow: 4 * width,
      space: space,
      bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.noneSkipLast.rawValue),
      provider: provider,
      decode: nil,
      shouldInterpolate: false,
      intent: .defaultIntent,
    )
  }
}
