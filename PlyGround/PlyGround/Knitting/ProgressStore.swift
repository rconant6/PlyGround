// ProgressStore: where the knitter is in each design, one small JSON file per design id. Kept apart
// from the design files, so counting rows never marks a window edited and never lands in undo.
import Foundation
import Observation
import PlyCore

@Observable final class ProgressStore {
  @ObservationIgnored private let folder: URL
  /// Progress read or saved this run, by design id: views observe it.
  private var cache: [UUID: KnitProgress] = [:]

  init(folder: URL) {
    self.folder = folder
  }

  /// Application Support/Progress, made if it's missing. Sandboxed, that's inside the app's container.
  /// (At the merge with the iPad work it moves to the iCloud container, so both devices share it.)
  static func standardFolder() -> URL {
    let support =
      (try? FileManager.default.url(
        for: .applicationSupportDirectory,
        in: .userDomainMask,
        appropriateFor: nil,
        create: true,
      )) ?? FileManager.default.temporaryDirectory
    let folder = support.appending(path: "Progress", directoryHint: .isDirectory)
    try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    return folder
  }

  /// The design's progress: this run's, else its file's, else a fresh start at row 1. A file that
  /// can't be read starts fresh, and saving replaces it.
  func progress(for id: UUID) -> KnitProgress {
    if let known = cache[id] { return known }
    let read = (try? Data(contentsOf: file(for: id))).flatMap { try? KnitProgress(fileData: $0) }
    return read ?? KnitProgress(designID: id)
  }

  /// Keeps it for this run and writes its file. A failed write is dropped: losing a row count mustn't
  /// interrupt the knitting, and the count still holds until the app quits.
  func save(_ progress: KnitProgress) {
    guard cache[progress.designID] != progress else { return }
    cache[progress.designID] = progress
    if let data = try? progress.fileData() {
      try? data.write(to: file(for: progress.designID), options: .atomic)
    }
  }

  private func file(for id: UUID) -> URL {
    folder.appending(path: "\(id.uuidString).json", directoryHint: .notDirectory)
  }
}
