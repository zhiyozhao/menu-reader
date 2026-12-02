import AppKit
import XCTest
@testable import MenuReader
@testable import MenuReaderCore

@MainActor
final class MenuStructureTests: XCTestCase {
  private let books = [
    Book(name: "长安的荔枝.txt", path: "/tmp/one.txt", currentPage: 2, totalPages: 10),
    Book(name: "银河系边缘的小失常.txt", path: "/tmp/two.txt", currentPage: 0, totalPages: 8),
    Book(name: "夜航西飞.txt", path: "/tmp/three.txt", currentPage: 0, totalPages: 12),
  ]
  private let screens = [
    DisplayScreen(id: "main", name: "主显示器", isMain: true),
    DisplayScreen(id: "external", name: "外接显示器", isMain: false),
  ]

  private func snapshot(state: MenuState? = nil, books: [Book]? = nil) -> MainMenuSnapshot {
    let actualBooks = books ?? self.books
    return MainMenuSnapshot(
      state: state
        ?? MenuState(
          hasBooks: !actualBooks.isEmpty,
          hasPages: !actualBooks.isEmpty,
          isHidden: false,
          isPlaying: true,
          currentPage: actualBooks.isEmpty ? 0 : 2,
          totalPages: actualBooks.isEmpty ? 0 : 10,
          bookCount: actualBooks.count
        ),
      books: actualBooks,
      currentBookIndex: actualBooks.isEmpty ? 0 : 0,
      currentBookReadError: nil,
      pageSize: 20,
      pageInterval: 1.0,
      screens: screens,
      selectedScreenIDs: ["main"],
      launchAtLogin: true,
      shortcuts: MenuShortcut.defaults
    )
  }

  func testCompleteMenuOrderTitlesAndStandardShortcuts() {
    let menu = MainMenuBuilder().buildMenu(snapshot: snapshot())
    let titles = menu.items.filter { !$0.isSeparatorItem }.map(\.title)
    XCTAssertEqual(
      titles,
      [
        "Hide", "Auto-Page", "Previous Page", "Next Page",
        "Library", "Page Size", "Page Interval",
        "Screens", "Open at Login", "Settings…", "Quit",
      ])
    XCTAssertEqual(menu.items[0].keyEquivalent, "o")
    XCTAssertEqual(menu.items[0].keyEquivalentModifierMask, [.control, .option])
    XCTAssertEqual(menu.items[1].keyEquivalent, "p")
    XCTAssertEqual(menu.items[2].keyEquivalent, "h")
    XCTAssertEqual(menu.items[3].keyEquivalent, "l")
    XCTAssertEqual(menu.items.first { $0.title == "Settings…" }?.keyEquivalent, ",")
    XCTAssertEqual(
      menu.items.first { $0.title == "Settings…" }?.keyEquivalentModifierMask, [.command])
    XCTAssertEqual(menu.items.first { $0.title == "Quit" }?.keyEquivalent, "q")
    XCTAssertEqual(menu.items.first { $0.title == "Quit" }?.keyEquivalentModifierMask, [.command])
    XCTAssertEqual(menu.items.first { $0.title == "Open at Login" }?.state, .on)
  }

  func testDynamicVisibilityTitleAndAutoPageCheckmark() {
    let visible = MainMenuBuilder().buildMenu(snapshot: snapshot())
    XCTAssertEqual(visible.items[0].state, .off)
    XCTAssertEqual(visible.items[1].state, .on)

    let hiddenState = MenuState(
      hasBooks: true,
      hasPages: true,
      isHidden: true,
      isPlaying: false,
      currentPage: 0,
      totalPages: 10,
      bookCount: 3
    )
    let hidden = MainMenuBuilder().buildMenu(snapshot: snapshot(state: hiddenState))
    XCTAssertEqual(hidden.items[0].title, "Show")
    XCTAssertEqual(hidden.items[1].title, "Auto-Page")
    XCTAssertEqual(hidden.items[1].state, .off)
    XCTAssertTrue(hidden.items[0].isEnabled)
    XCTAssertFalse(hidden.items[1].isEnabled)
    XCTAssertFalse(hidden.items[2].isEnabled)
    XCTAssertFalse(hidden.items[3].isEnabled)
    let library = hidden.items.first { $0.title == "Library" }!.submenu!
    XCTAssertTrue(library.items.first { $0.title == "Add…" }!.isEnabled)
    XCTAssertTrue(library.items.first { $0.title == "Manage…" }!.isEnabled)
    XCTAssertTrue(library.items.filter { $0.title.hasSuffix(".txt") }.allSatisfy { !$0.isEnabled })
    XCTAssertFalse(library.items.first { $0.title == "Previous Book" }!.isEnabled)
    XCTAssertFalse(library.items.first { $0.title == "Next Book" }!.isEnabled)
  }

  func testBookSubmenuIncludesDirectSelectionWrapCommandsAndManagement() {
    let library = MainMenuBuilder().buildMenu(snapshot: snapshot()).items.first {
      $0.title == "Library"
    }!.submenu!
    XCTAssertEqual(library.items.count, 9)
    XCTAssertEqual(library.items[0].state, .on)
    XCTAssertEqual(library.items[1].state, .off)
    XCTAssertEqual(library.items[2].state, .off)
    XCTAssertEqual(library.items.first { $0.title == "Previous Book" }?.keyEquivalent, "k")
    XCTAssertEqual(library.items.first { $0.title == "Next Book" }?.keyEquivalent, "j")
    XCTAssertTrue(library.items.first { $0.title == "Previous Book" }!.isEnabled)
    XCTAssertTrue(library.items.first { $0.title == "Next Book" }!.isEnabled)
    XCTAssertNotNil(library.items.first { $0.title == "Manage…" })
    XCTAssertNotNil(library.items.first { $0.title == "Add…" })
  }

  func testValueAndScreenSubmenusReflectVisibleScreens() {
    let menu = MainMenuBuilder().buildMenu(snapshot: snapshot())
    let pageSizes = menu.items.first { $0.title.hasPrefix("Page Size") }!.submenu!
    XCTAssertEqual(pageSizes.items.count, 6)
    XCTAssertEqual(pageSizes.items.filter { $0.state == .on }.map(\.title), ["20"])

    let intervals = menu.items.first { $0.title.hasPrefix("Page Interval") }!.submenu!
    XCTAssertEqual(intervals.items.count, 10)
    XCTAssertEqual(intervals.items.filter { $0.state == .on }.map(\.title), ["1.0 s"])

    let screensMenu = menu.items.first { $0.title == "Screens" }!.submenu!
    XCTAssertEqual(screensMenu.items.first { $0.title == "All Displays" }?.state, .off)
    XCTAssertEqual(screensMenu.items.first { $0.title == "主显示器" }?.state, .on)
    XCTAssertEqual(screensMenu.items.first { $0.title == "外接显示器" }?.state, .off)

    var allSnapshot = snapshot()
    allSnapshot = MainMenuSnapshot(
      state: allSnapshot.state,
      books: allSnapshot.books,
      currentBookIndex: allSnapshot.currentBookIndex,
      currentBookReadError: allSnapshot.currentBookReadError,
      pageSize: allSnapshot.pageSize,
      pageInterval: allSnapshot.pageInterval,
      screens: allSnapshot.screens,
      selectedScreenIDs: ScreenSelectionLogic.selectAllScreens(),
      launchAtLogin: allSnapshot.launchAtLogin,
      shortcuts: allSnapshot.shortcuts
    )
    let allMenu = MainMenuBuilder().buildMenu(snapshot: allSnapshot)
    let allScreens = allMenu.items.first { $0.title == "Screens" }!.submenu!
    XCTAssertEqual(allScreens.items.first { $0.title == "All Displays" }?.state, .on)
    XCTAssertEqual(allScreens.items.first { $0.title == "主显示器" }?.state, .on)
    XCTAssertEqual(allScreens.items.first { $0.title == "外接显示器" }?.state, .on)
  }

  func testScreenSelectionTransitionsKeepMenuChecksAndSettingsEvaluatorInSync() throws {
    let base = snapshot()
    let all = MainMenuSnapshot(
      state: base.state,
      books: base.books,
      currentBookIndex: base.currentBookIndex,
      currentBookReadError: base.currentBookReadError,
      pageSize: base.pageSize,
      pageInterval: base.pageInterval,
      screens: base.screens,
      selectedScreenIDs: ScreenSelectionLogic.selectAllScreens(),
      launchAtLogin: base.launchAtLogin,
      shortcuts: base.shortcuts
    )
    let allMenu = MainMenuBuilder().buildMenu(snapshot: all).items.first {
      $0.title == "Screens"
    }!.submenu!
    XCTAssertEqual(allMenu.items.first { $0.title == "All Displays" }?.state, .on)
    XCTAssertEqual(allMenu.items.first { $0.title == "主显示器" }?.state, .on)
    XCTAssertEqual(allMenu.items.first { $0.title == "外接显示器" }?.state, .on)

    let customIDs = ScreenSelectionLogic.togglingScreen(
      "main",
      stored: all.selectedScreenIDs,
      screens: all.screens
    )
    let custom = MainMenuSnapshot(
      state: all.state,
      books: all.books,
      currentBookIndex: all.currentBookIndex,
      currentBookReadError: all.currentBookReadError,
      pageSize: all.pageSize,
      pageInterval: all.pageInterval,
      screens: all.screens,
      selectedScreenIDs: customIDs,
      launchAtLogin: all.launchAtLogin,
      shortcuts: all.shortcuts
    )
    let customMenu = MainMenuBuilder().buildMenu(snapshot: custom).items.first {
      $0.title == "Screens"
    }!.submenu!
    XCTAssertEqual(customMenu.items.first { $0.title == "All Displays" }?.state, .off)
    XCTAssertEqual(customMenu.items.first { $0.title == "主显示器" }?.state, .off)
    XCTAssertEqual(customMenu.items.first { $0.title == "外接显示器" }?.state, .on)

    let refilledIDs = ScreenSelectionLogic.togglingScreen(
      "main",
      stored: customIDs,
      screens: custom.screens
    )
    XCTAssertEqual(refilledIDs, [ScreenSelectionLogic.allScreensID])
    let lastIDs = ScreenSelectionLogic.togglingScreen(
      "external",
      stored: customIDs,
      screens: custom.screens
    )
    XCTAssertEqual(lastIDs, customIDs)

    let settingsSource = try String(
      contentsOf: URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent()
        .deletingLastPathComponent()
        .deletingLastPathComponent()
        .appendingPathComponent(
          "Sources/MenuReader/Presentation/SettingsWindowController.swift"
        ),
      encoding: .utf8
    )
    XCTAssertTrue(settingsSource.contains("ScreenSelectionLogic.isScreenSelected"))
  }

  func testReadFailureIsVisibleInMenuAndKeepsHideCommandAvailable() {
    let failedState = MenuState(
      hasBooks: true,
      hasPages: false,
      isHidden: false,
      isPlaying: false,
      currentPage: 0,
      totalPages: 0,
      bookCount: books.count
    )
    let base = snapshot(state: failedState)
    let failed = MainMenuSnapshot(
      state: base.state,
      books: base.books,
      currentBookIndex: base.currentBookIndex,
      currentBookReadError: L10n.readError(),
      pageSize: base.pageSize,
      pageInterval: base.pageInterval,
      screens: base.screens,
      selectedScreenIDs: base.selectedScreenIDs,
      launchAtLogin: base.launchAtLogin,
      shortcuts: base.shortcuts
    )
    let menu = MainMenuBuilder().buildMenu(snapshot: failed)
    XCTAssertTrue(menu.items[0].isEnabled)
    XCTAssertFalse(menu.items[1].isEnabled)
    XCTAssertFalse(menu.items[2].isEnabled)
    XCTAssertFalse(menu.items[3].isEnabled)
    let failedBook = menu.items.first { $0.title == "Library" }!.submenu!.items[0]
    XCTAssertEqual(failedBook.title, "⚠️ \(books[0].name)")
    XCTAssertEqual(failedBook.toolTip, L10n.readError())
    XCTAssertEqual(failedBook.state, .on)
    XCTAssertFalse(failedBook.isEnabled)
  }

  func testPageBoundaryAndSinglePageRulesDisableCommands() {
    let lastPage = MenuState(
      hasBooks: true,
      hasPages: true,
      isHidden: false,
      isPlaying: false,
      currentPage: 9,
      totalPages: 10,
      bookCount: 3
    )
    let lastMenu = MainMenuBuilder().buildMenu(snapshot: snapshot(state: lastPage))
    XCTAssertTrue(lastMenu.items[2].isEnabled)
    XCTAssertFalse(lastMenu.items[3].isEnabled)
    XCTAssertFalse(lastMenu.items[1].isEnabled)

    let singlePage = MenuState(
      hasBooks: true,
      hasPages: true,
      isHidden: false,
      isPlaying: false,
      currentPage: 0,
      totalPages: 1,
      bookCount: 3
    )
    let singleMenu = MainMenuBuilder().buildMenu(snapshot: snapshot(state: singlePage))
    XCTAssertFalse(singleMenu.items[1].isEnabled)
    XCTAssertFalse(singleMenu.items[2].isEnabled)
    XCTAssertFalse(singleMenu.items[3].isEnabled)
  }

  func testEmptyLibraryKeepsNavigationToAddAndManage() {
    let empty = MainMenuBuilder().buildMenu(snapshot: snapshot(books: []))
    XCTAssertFalse(empty.items[0].isEnabled)
    XCTAssertFalse(empty.items[1].isEnabled)
    XCTAssertFalse(empty.items[2].isEnabled)
    XCTAssertFalse(empty.items[3].isEnabled)
    let library = empty.items.first { $0.title == "Library" }!.submenu!
    XCTAssertEqual(library.items[0].title, "No Books")
    XCTAssertFalse(library.items[0].isEnabled)
    XCTAssertFalse(library.items.first { $0.title == "Previous Book" }!.isEnabled)
    XCTAssertFalse(library.items.first { $0.title == "Next Book" }!.isEnabled)
    XCTAssertTrue(library.items.first { $0.title == "Manage…" }!.isEnabled)
    XCTAssertTrue(library.items.first { $0.title == "Add…" }!.isEnabled)
  }

  func testRemovedDisplayModeAndShortcutAreAbsentRecursively() {
    let menu = MainMenuBuilder().buildMenu(snapshot: snapshot())
    func allItems(_ menu: NSMenu) -> [NSMenuItem] {
      menu.items.flatMap { item in
        [item] + (item.submenu.map(allItems) ?? [])
      }
    }
    let items = allItems(menu)
    XCTAssertFalse(
      items.contains { $0.title == "显示位置" || $0.title == "右侧" || $0.title == "切换显示位置" })
    XCTAssertFalse(items.contains { $0.keyEquivalent == ";" })
  }

  func testSettingsWindowHasOnlySettingsAndLibraryTabs() {
    let suite = "MenuReaderTests.Tabs.\(UUID().uuidString)"
    let defaults = UserDefaults(suiteName: suite)!
    defer { defaults.removePersistentDomain(forName: suite) }
    let store = ReaderStore(
      defaults: defaults,
      screenProvider: { self.screens },
      windowController: nil,
      textLoader: { _ in String(repeating: "测试内容。", count: 20) },
      libraryLoader: { _ in ReaderLibrary(books: self.books, currentBookIndex: 0) }
    )
    let tabs = SettingsWindowController.makeTabViewController(store: store)
    XCTAssertEqual(tabs.tabViewItems.count, 2)
    XCTAssertEqual(tabs.tabViewItems.map { $0.viewController?.title }, ["Settings", "Library"])
  }
}
