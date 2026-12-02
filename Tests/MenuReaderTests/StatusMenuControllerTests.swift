import AppKit
import XCTest
@testable import MenuReader
@testable import MenuReaderCore

@MainActor
final class StatusMenuControllerTests: XCTestCase {
  func testStatusItemUsesSystemMenuAndRefreshesDynamicStateBeforeOpening() {
    var snapshot = makeSnapshot(isHidden: false, isPlaying: true)
    let controller = StatusMenuController(snapshot: { snapshot })
    let statusItem = NSStatusItem()
    statusItem.menu = controller.menu

    XCTAssertIdentical(statusItem.menu, controller.menu)
    XCTAssertTrue(controller.menu.delegate === controller)
    XCTAssertEqual(controller.menu.items[0].title, "Hide")
    XCTAssertEqual(controller.menu.items[1].state, .on)

    snapshot = makeSnapshot(isHidden: true, isPlaying: false)
    controller.menuNeedsUpdate(controller.menu)

    XCTAssertEqual(controller.menu.items[0].title, "Show")
    XCTAssertEqual(controller.menu.items[1].title, "Auto-Page")
    XCTAssertEqual(controller.menu.items[1].state, .off)
    XCTAssertFalse(controller.menu.items[1].isEnabled)
  }

  func testStatusItemHasNoCustomClickOrPopupHandlers() throws {
    let sourceURL = URL(fileURLWithPath: #filePath)
      .deletingLastPathComponent()
      .deletingLastPathComponent()
      .deletingLastPathComponent()
      .appendingPathComponent("Sources/MenuReader/App/MenuReaderApp.swift")
    let source = try String(contentsOf: sourceURL, encoding: .utf8)
    XCTAssertTrue(source.contains("statusItem.menu = statusMenuController.menu"))
    XCTAssertFalse(source.contains("statusItemClicked"))
    XCTAssertFalse(source.contains("sendAction(on:"))
    XCTAssertFalse(source.contains("in: button)"))
  }

  private func makeSnapshot(isHidden: Bool, isPlaying: Bool) -> MainMenuSnapshot {
    let book = Book(name: "Synthetic.txt", path: "/tmp/synthetic.txt")
    return MainMenuSnapshot(
      state: MenuState(
        hasBooks: true,
        hasPages: true,
        isHidden: isHidden,
        isPlaying: isPlaying,
        currentPage: 0,
        totalPages: 4,
        bookCount: 1
      ),
      books: [book],
      currentBookIndex: 0,
      currentBookReadError: nil,
      pageSize: 20,
      pageInterval: 1.0,
      screens: [],
      selectedScreenIDs: [],
      launchAtLogin: false,
      shortcuts: MenuShortcut.defaults
    )
  }
}
