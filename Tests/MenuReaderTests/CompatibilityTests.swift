import KeyboardShortcuts
import XCTest
@testable import MenuReader
@testable import MenuReaderCore

@MainActor
final class CompatibilityTests: XCTestCase {
  func testExistingDefaultsStructureLoadsDirectlyWithoutMigration() throws {
    let suite = "MenuReaderTests.Compatibility.\(UUID().uuidString)"
    let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
    defer { defaults.removePersistentDomain(forName: suite) }
    let directory = try makeSyntheticBooks()
    defer { try? FileManager.default.removeItem(at: directory) }

    let firstID = "00000000-0000-0000-0000-000000000001"
    let secondID = "00000000-0000-0000-0000-000000000002"
    let firstPath = directory.appendingPathComponent("one.txt").path
    let secondPath = directory.appendingPathComponent("two.txt").path
    let json = """
      {
        "books": [
          {
            "id": "\(firstID)",
            "name": "Synthetic One.txt",
            "path": "\(firstPath)",
            "currentPage": 3,
            "totalPages": 40,
            "characterOffset": 42
          },
          {
            "characterOffset": 120,
            "totalPages": 80,
            "currentPage": 7,
            "path": "\(secondPath)",
            "name": "Synthetic Two.txt",
            "id": "\(secondID)"
          }
        ],
        "currentBookIndex": 1
      }
      """
    defaults.set(Data(json.utf8), forKey: "reader.library")
    defaults.set(true, forKey: UserDefaultsKey.launchAtLogin)
    defaults.set(30, forKey: UserDefaultsKey.pageSize)
    defaults.set(0.7, forKey: UserDefaultsKey.pageInterval)
    defaults.set(["main"], forKey: UserDefaultsKey.selectedScreenIDs)
    defaults.set("right", forKey: UserDefaultsKey.displayMode)
    defaults.set(
      #"{"carbonKeyCode":31,"carbonModifiers":6144}"#, forKey: "KeyboardShortcuts_toggleVisibility")
    defaults.set(
      #"{"carbonModifiers":6144,"carbonKeyCode":35}"#, forKey: "KeyboardShortcuts_togglePlayback")
    defaults.set(
      #"{"carbonKeyCode":59,"carbonModifiers":6144}"#, forKey: "KeyboardShortcuts_toggleDisplayMode"
    )

    let screens = [DisplayScreen(id: "main", name: "Main", isMain: true)]
    let store = ReaderStore(
      defaults: defaults,
      screenProvider: { screens },
      windowController: nil,
      textLoader: { _ in String(repeating: "synthetic text ", count: 100) }
    )

    XCTAssertEqual(UserDefaultsKey.library, "reader.library")
    XCTAssertEqual(store.books.count, 2)
    XCTAssertEqual(store.currentBookIndex, 1)
    XCTAssertEqual(store.currentPage, 4)
    XCTAssertEqual(store.books[1].characterOffset, 120)
    XCTAssertEqual(store.displayMode, .center)
    XCTAssertEqual(store.launchAtLogin, true)
    XCTAssertEqual(store.pageSize, 30)
    XCTAssertEqual(store.pageInterval, 0.7)
    XCTAssertEqual(store.selectedScreenIDs, ["main"])
    XCTAssertEqual(defaults.string(forKey: UserDefaultsKey.displayMode), "right")

    let visibility = try XCTUnwrap(defaults.string(forKey: "KeyboardShortcuts_toggleVisibility"))
    let playback = try XCTUnwrap(defaults.string(forKey: "KeyboardShortcuts_togglePlayback"))
    XCTAssertEqual(
      try JSONDecoder().decode(KeyboardShortcuts.Shortcut.self, from: Data(visibility.utf8))
        .carbonKeyCode, 31)
    XCTAssertEqual(
      try JSONDecoder().decode(KeyboardShortcuts.Shortcut.self, from: Data(playback.utf8))
        .carbonKeyCode, 35)

    store.flushPendingPersist()
    let reloaded = ReaderStorage.loadLibrary(defaults: defaults)
    XCTAssertEqual(reloaded.books.count, 2)
    XCTAssertEqual(reloaded.currentBookIndex, 1)
    XCTAssertEqual(reloaded.books[1].currentPage, 4)
    XCTAssertEqual(reloaded.books[1].characterOffset, 120)
    XCTAssertEqual(defaults.string(forKey: UserDefaultsKey.displayMode), "right")
  }

  private func makeSyntheticBooks() throws -> URL {
    let directory = FileManager.default.temporaryDirectory
      .appendingPathComponent("MenuReaderCompatibility.\(UUID().uuidString)", isDirectory: true)
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    for name in ["one.txt", "two.txt"] {
      try "Synthetic fixture only\n".write(
        to: directory.appendingPathComponent(name),
        atomically: true,
        encoding: .utf8
      )
    }
    return directory
  }
}
