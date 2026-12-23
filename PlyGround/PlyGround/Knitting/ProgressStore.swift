// ProgressStore: where the knitter is in each design, one small JSON file per design id. Kept apart
// from the design files, so counting rows never marks a window edited and never lands in undo.
// The files live in the app's iCloud container when there is one, so the Mac and the iPad share them.
import Foundation
import Observation
import PlyCore

@Observable final class ProgressStore {
  /// Where the files are: the local folder until iCloud answers, then the iCloud one.
  @ObservationIgnored private var folder: URL
  /// Progress read or saved this run, by design id: views observe it.
  private var cache: [UUID: KnitProgress] = [:]
  /// Each window asks at launch; only the first ask looks for iCloud.
  @ObservationIgnored private var askedICloud = false

  init(folder: URL) {
    self.folder = folder
  }

  /// Application Support/Progress, made if it's missing. Sandboxed, that's inside the app's container.
  /// Used until iCloud answers, and for good when the user isn't signed in to iCloud.
  static func standardFolder() -> URL {
    let support =
      (try? FileManager.default.url(
        for: .applicationSupportDirectory,
        in: .userDomainMask,
        appropriateFor: nil,
        create: true,
      )) ?? FileManager.default.temporaryDirectory
    return made(support.appending(path: "Progress", directoryHint: .isDirectory))
  }

  /// Moves to the app's iCloud container (Progress, beside Documents, so it doesn't show in the
  /// iCloud Drive folder), carrying over any progress saved locally first. Stays local when there's
  /// no iCloud. Apple says finding the container can block, so it's looked up off the main actor.
  func useICloud() async {
    guard !askedICloud else { return }
    askedICloud = true
    let found = await Task.detached { () -> URL? in
      FileManager.default.url(forUbiquityContainerIdentifier: nil)
    }.value
    guard let container = found else { return }
    let cloud = Self.made(container.appending(path: "Progress", directoryHint: .isDirectory))

    let local = folder
    let files = (try? FileManager.default.contentsOfDirectory(at: local, includingPropertiesForKeys: nil)) ?? []
    for file in files where file.pathExtension == "json" {
      let target = cloud.appending(path: file.lastPathComponent)
      if !FileManager.default.fileExists(atPath: target.path) {
        try? FileManager.default.copyItem(at: file, to: target)
      }
    }
    folder = cloud
    cache = [:]  // read again from the shared files
  }

  /// The design's progress: this run's, else its file's, else a fresh start at row 1. A file that
  /// can't be read starts fresh, and saving replaces it.
  func progress(for id: UUID) -> KnitProgress {
    cache[id] ?? read(id) ?? KnitProgress(designID: id)
  }

  /// Reads the design's file again, keeping it if it moved more recently than what this run has:
  /// the other device may have counted rows since.
  func refresh(_ id: UUID) {
    guard let onDisk = read(id) else { return }
    if let known = cache[id], known.updated >= onDisk.updated { return }
    cache[id] = onDisk
  }

  /// Keeps it for this run and writes its file. A failed write is dropped: losing a row count mustn't
  /// interrupt the knitting, and the count still holds until the app quits.
  func save(_ progress: KnitProgress) {
    guard cache[progress.designID] != progress else { return }
    cache[progress.designID] = progress
    guard let data = try? progress.fileData() else { return }
    // Coordinated, as Apple asks for files iCloud may be syncing.
    let url = file(for: progress.designID)
    NSFileCoordinator().coordinate(writingItemAt: url, options: .forReplacing, error: nil) { url in
      try? data.write(to: url, options: .atomic)
    }
  }

  private func read(_ id: UUID) -> KnitProgress? {
    let url = file(for: id)
    // Not downloaded yet from the other device: ask for it; it's read on a later refresh.
    try? FileManager.default.startDownloadingUbiquitousItem(at: url)
    var data: Data?
    NSFileCoordinator().coordinate(readingItemAt: url, options: [], error: nil) { url in
      data = try? Data(contentsOf: url)
    }
    return data.flatMap { try? KnitProgress(fileData: $0) }
  }

  private func file(for id: UUID) -> URL {
    folder.appending(path: "\(id.uuidString).json", directoryHint: .notDirectory)
  }

  private static func made(_ folder: URL) -> URL {
    try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    return folder
  }
}
