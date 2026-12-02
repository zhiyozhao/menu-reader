import AppKit
import XCTest
@testable import MenuReader
@testable import MenuReaderCore

@MainActor
private final class ApplicationActivatorSpy: ApplicationActivating {
  var policies: [NSApplication.ActivationPolicy] = []
  var activationFlags: [Bool] = []

  func setActivationPolicy(_ policy: NSApplication.ActivationPolicy) -> Bool {
    policies.append(policy)
    return true
  }

  func activate(ignoringOtherApps flag: Bool) {
    activationFlags.append(flag)
  }
}

@MainActor
private final class SettingsWindowPresenterSpy: SettingsWindowPresenting {
  var title = ""
  var contentViewController: NSViewController?
  var toolbarStyle = NSWindow.ToolbarStyle.automatic
  var isReleasedWhenClosed = true
  var level = NSWindow.Level.floating
  var collectionBehavior: NSWindow.CollectionBehavior = []
  var makeKeyCount = 0

  func center() {}

  func makeKeyAndOrderFront(_ sender: Any?) {
    makeKeyCount += 1
  }
}

@MainActor
final class SettingsWindowControllerTests: XCTestCase {
  func testUserInitiatedShowActivatesNormalWindowWithoutPolicyChurn() {
    let activator = ApplicationActivatorSpy()
    let window = SettingsWindowPresenterSpy()
    let controller = SettingsWindowController(
      activator: activator,
      windowFactory: { window }
    )
    let store = makeStore()

    controller.show(store: store, selecting: .settings)
    controller.show(store: store, selecting: .library)
    controller.show(store: store, selecting: .settings)

    XCTAssertEqual(activator.policies, [.accessory, .accessory, .accessory])
    XCTAssertEqual(activator.activationFlags, [true, true, true])
    XCTAssertEqual(window.makeKeyCount, 3)
    XCTAssertEqual(window.level, .normal)
    XCTAssertEqual(window.collectionBehavior, [.moveToActiveSpace])
    XCTAssertFalse(window.isReleasedWhenClosed)

    let tabs = window.contentViewController as? NSTabViewController
    XCTAssertEqual(tabs?.tabViewItems.count, 2)
    XCTAssertEqual(tabs?.selectedTabViewItemIndex, 0)
    tabs?.selectedTabViewItemIndex = 1
    controller.show(store: store, selecting: .library)
    XCTAssertEqual(tabs?.selectedTabViewItemIndex, 1)
    XCTAssertFalse(activator.policies.contains(.prohibited))
  }

  private func makeStore() -> ReaderStore {
    let suite = "MenuReaderTests.SettingsController.\(UUID().uuidString)"
    let defaults = UserDefaults(suiteName: suite)!
    defaults.removePersistentDomain(forName: suite)
    return ReaderStore(
      defaults: defaults,
      screenProvider: { [] },
      windowController: nil,
      textLoader: { _ in "Synthetic book" },
      libraryLoader: { _ in ReaderLibrary(books: [], currentBookIndex: 0) }
    )
  }
}
