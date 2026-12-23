// ProgressStore with two stores over one folder standing in for the Mac and the iPad. iCloud's own
// delivery isn't tested here: it needs two devices.
import Foundation
import PlyCore
import Testing

@testable import PlyGround

@MainActor
@Suite("Progress store") struct ProgressStoreTests {
  private let id = UUID()
  private let start = Date(timeIntervalSince1970: 1_800_000_000)

  private func folder() throws -> URL {
    let url = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
    try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
    return url
  }
  private func at(_ row: Int, _ seconds: Double) -> KnitProgress {
    KnitProgress(designID: id, row: row, updated: start + seconds)
  }

  @Test func aStaleScreenCatchesUpInsteadOfOverwriting() throws {
    let guide = try #require(Design().derive().guide)
    let shared = try folder()
    defer { try? FileManager.default.removeItem(at: shared) }
    let mac = ProgressStore(folder: shared)
    let iPad = ProgressStore(folder: shared)
    iPad.save(at(10, 0))
    let seen = iPad.progress(for: id)
    mac.save(at(25, 60))

    iPad.step(1, from: seen, in: guide, at: start + 120)
    #expect(iPad.progress(for: id).row == 25)
    #expect(ProgressStore(folder: shared).progress(for: id).row == 25)  // the Mac's count is still on disk

    iPad.step(1, from: iPad.progress(for: id), in: guide, at: start + 121)
    #expect(ProgressStore(folder: shared).progress(for: id).row == 26)
  }

  @Test func quickStepsAllCount() throws {
    // The file keeps whole seconds: reading it back mustn't undo steps taken within one.
    let guide = try #require(Design().derive().guide)
    let local = try folder()
    defer { try? FileManager.default.removeItem(at: local) }
    let store = ProgressStore(folder: local)
    for i in 1...5 { store.step(1, from: store.progress(for: id), in: guide, at: start + Double(i) / 10) }
    #expect(store.progress(for: id).row == 6)
  }

  @Test func movingToICloudKeepsTheNewerCount() throws {
    let local = try folder()
    let cloud = try folder()
    defer { for f in [local, cloud] { try? FileManager.default.removeItem(at: f) } }
    ProgressStore(folder: cloud).save(at(20, 0))

    let older = ProgressStore(folder: local)
    older.save(at(5, -60))
    older.move(to: cloud)
    #expect(older.progress(for: id).row == 20)

    let newer = ProgressStore(folder: local)
    newer.save(at(21, 60))
    newer.move(to: cloud)
    #expect(newer.progress(for: id).row == 21)
    #expect(ProgressStore(folder: cloud).progress(for: id).row == 21)
  }
}
