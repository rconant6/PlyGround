import Foundation
import Observation
import PlyCore

/// Where the knitter is in each design, one small JSON file per design id. Kept apart
/// from the design files, so counting rows never marks a window edited and never lands in undo.
/// The files live in the app's iCloud container when there is one, so the Mac and the iPad share them.
@Observable final class ProgressStore {
  /// Where the files are: the local folder until iCloud answers, then the iCloud one.
  @ObservationIgnored private var folder: URL
  /// Progress read or saved this run, by design id: views observe it.
  private var cache: [UUID: KnitProgress] = [:]
  /// Each window asks at launch; only the first ask looks for iCloud.
  @ObservationIgnored private var askedICloud = false
  /// The designs shown this run: the ones to read again when iCloud brings something new.
  @ObservationIgnored private var shown: Set<UUID> = []
  /// Watches the iCloud folder for the other device's rows. Nil without iCloud.
  @ObservationIgnored private var query: NSMetadataQuery?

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
    move(to: Self.made(container.appending(path: "Progress", directoryHint: .isDirectory)))
    watchICloud()
  }

  /// Switches to `cloud`, carrying over what's saved locally. A row counted before iCloud answered wins
  /// over the shared file if it's newer.
  func move(to cloud: URL) {
    let local = folder
    let files = (try? FileManager.default.contentsOfDirectory(at: local, includingPropertiesForKeys: nil)) ?? []
    for file in files where file.pathExtension == "json" {
      let target = cloud.appending(path: file.lastPathComponent)
      if !FileManager.default.fileExists(atPath: target.path) {
        try? FileManager.default.copyItem(at: file, to: target)
      }
    }
    folder = cloud
    let early = cache
    cache = [:]  // read again from the shared files
    for progress in early.values {
      if let onDisk = read(progress.designID), onDisk.updated >= progress.updated { continue }
      save(progress)
    }
  }

  /// Reads the shown designs again whenever a progress file changes in iCloud, so a Knit tab left open
  /// catches up by itself. A change is reported twice: when iCloud hears of it and when it's downloaded.
  private func watchICloud() {
    let query = NSMetadataQuery()
    // The container outside Documents, where Progress is.
    query.searchScopes = [NSMetadataQueryUbiquitousDataScope]
    query.predicate = NSPredicate(format: "%K LIKE '*.json'", NSMetadataItemFSNameKey)
    for name in [Notification.Name.NSMetadataQueryDidFinishGathering, .NSMetadataQueryDidUpdate] {
      // The store lives as long as the app, so the observers are never removed.
      NotificationCenter.default.addObserver(forName: name, object: query, queue: .main) { [weak self] _ in
        MainActor.assumeIsolated { self?.refreshShown() }  // queue: .main is the main actor
      }
    }
    query.start()
    self.query = query
  }

  /// Reads every shown design's file again.
  private func refreshShown() {
    for id in shown { refresh(id) }
  }

  /// The design's progress: this run's, else its file's, else a fresh start at row 1. A file that
  /// can't be read starts fresh, and saving replaces it.
  func progress(for id: UUID) -> KnitProgress {
    cache[id] ?? read(id) ?? KnitProgress(designID: id)
  }

  /// Reads the design's file again, keeping it if it moved more recently than what this run has:
  /// the other device may have counted rows since.
  func refresh(_ id: UUID) {
    shown.insert(id)
    guard let onDisk = read(id) else { return }
    if let known = cache[id], known.updated >= onDisk.updated { return }
    cache[id] = onDisk
  }

  /// Moves `delta` rows from what the knitter is looking at. If the other device has counted rows since,
  /// this only catches up to them: stepping from the old row would write over the newer count.
  func step(_ delta: Int, from seen: KnitProgress, in guide: KnitGuide, at now: Date = .now) {
    refresh(seen.designID)
    guard progress(for: seen.designID).clamped(to: guide).row == seen.row else { return }
    save(seen.stepped(by: delta, in: guide, at: now))
  }

  /// What a button, a key or a menu item calls: a step from the row on screen. Does nothing when the
  /// design can't be sized.
  func step(_ delta: Int, through document: KnitDocument) {
    guard let guide = document.derived.guide else { return }
    let seen = progress(for: document.design.id).clamped(to: guide)
    step(delta, from: seen, in: guide)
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

  /// The design's progress from its file. Nil when there's no file, it can't be read, or it's still in iCloud.
  private func read(_ id: UUID) -> KnitProgress? {
    let url = file(for: id)
    // Not downloaded yet from the other device: ask for it; it's read on a later refresh. Reading it
    // now would hold up the main actor until the download finished. (Nil for a file not in iCloud.)
    try? FileManager.default.startDownloadingUbiquitousItem(at: url)
    let status = try? url.resourceValues(forKeys: [.ubiquitousItemDownloadingStatusKey])
      .ubiquitousItemDownloadingStatus
    if status == .notDownloaded { return nil }
    // An older copy is here and a newer one is on its way: read the old one as it is, since a
    // coordinated read may wait for the new one.
    if status == .downloaded {
      return (try? Data(contentsOf: url)).flatMap { try? KnitProgress(fileData: $0) }
    }
    var data: Data?
    NSFileCoordinator().coordinate(readingItemAt: url, options: [], error: nil) { url in
      data = try? Data(contentsOf: url)
    }
    return data.flatMap { try? KnitProgress(fileData: $0) }
  }

  /// The design's file in the current folder.
  private func file(for id: UUID) -> URL {
    folder.appending(path: "\(id.uuidString).json", directoryHint: .notDirectory)
  }

  /// `folder`, created if it's missing.
  private static func made(_ folder: URL) -> URL {
    try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    return folder
  }
}
