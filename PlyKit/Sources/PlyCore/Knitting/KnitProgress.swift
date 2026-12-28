//
//  KnitProgress.swift
//  PlyKit
//
//  Created by Randy Conant on 12/22/26.
//

import Foundation

/// Where the knitter is in one design: the row she knits next. Kept apart from the design, so
/// counting rows never edits it, and found again by the design's id.
public struct KnitProgress: Hashable, Codable, Sendable {
  /// The progress file's version: 1, its first shape.
  public static let fileVersion = 1

  public let designID: UUID
  /// The row to knit next, from 1. One past the last row means every row is done.
  public var row: Int
  /// When the row last changed. The newer of two devices' files wins.
  public var updated: Date

  public init(designID: UUID, row: Int = 1, updated: Date = .now) {
    self.designID = designID
    self.row = row
    self.updated = updated
  }

  /// Moved `delta` rows, kept within the piece. Unchanged, with its date, when it can't move.
  public func stepped(by delta: Int, in guide: KnitGuide, at now: Date) -> KnitProgress {
    let next = Self.within(row + delta, guide)
    guard next != row else { return self }
    return KnitProgress(designID: designID, row: next, updated: now)
  }

  /// Back to the first row.
  public func restarted(at now: Date) -> KnitProgress {
    KnitProgress(designID: designID, row: 1, updated: now)
  }

  /// Kept within the piece: a design that got shorter since leaves the knitter on its last row's end.
  public func clamped(to guide: KnitGuide) -> KnitProgress {
    var p = self
    p.row = Self.within(row, guide)
    return p
  }

  /// Whether every row is done.
  public func isFinished(in guide: KnitGuide) -> Bool { row > guide.count }

  /// `row` held between 1 and one past the last row.
  private static func within(_ row: Int, _ guide: KnitGuide) -> Int {
    min(max(row, 1), guide.count + 1)
  }

  // MARK: the file

  /// Reads a progress file. Throws .unreadable, or .unsupportedVersion for one from a newer PlyKit.
  public init(fileData: Data) throws(DesignError) {
    let file: ProgressFile
    do {
      file = try Self.decoder.decode(ProgressFile.self, from: fileData)
    } catch {
      throw .unreadable
    }
    guard file.version <= Self.fileVersion else { throw .unsupportedVersion(file.version) }
    guard file.version >= 1 else { throw .unreadable }
    self.init(designID: file.designID, row: file.row, updated: file.updated)
  }

  /// The progress as JSON, in the current version. Dates are ISO 8601, which keeps whole seconds.
  public func fileData() throws(DesignError) -> Data {
    let file = ProgressFile(version: Self.fileVersion, designID: designID, row: row, updated: updated)
    do {
      return try Self.encoder.encode(file)
    } catch {
      throw .unreadable
    }
  }

  private static var encoder: JSONEncoder {
    let e = JSONEncoder()
    e.outputFormatting = [.prettyPrinted, .sortedKeys]
    e.dateEncodingStrategy = .iso8601
    return e
  }
  private static var decoder: JSONDecoder {
    let d = JSONDecoder()
    d.dateDecodingStrategy = .iso8601
    return d
  }
}

/// The progress file's JSON shape.
fileprivate struct ProgressFile: Codable {
  var version: Int
  var designID: UUID
  var row: Int
  var updated: Date
}
