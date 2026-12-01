import AppKit
import XCTest
@testable import MenuReader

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
            state: state ?? MenuState(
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
        XCTAssertEqual(titles, [
            "隐藏阅读", "暂停自动翻页", "上一页", "下一页",
            "书库", "添加书籍…", "每页字数（当前：20 字）", "自动翻页间隔（当前：1.0 秒）",
            "显示屏幕", "登录时打开", "设置…", "退出 MenuReader",
        ])
        XCTAssertEqual(menu.items[0].keyEquivalent, "o")
        XCTAssertEqual(menu.items[0].keyEquivalentModifierMask, [.control, .option])
        XCTAssertEqual(menu.items[1].keyEquivalent, "p")
        XCTAssertEqual(menu.items[2].keyEquivalent, "h")
        XCTAssertEqual(menu.items[3].keyEquivalent, "l")
        XCTAssertEqual(menu.items.first { $0.title == "设置…" }?.keyEquivalent, ",")
        XCTAssertEqual(menu.items.first { $0.title == "设置…" }?.keyEquivalentModifierMask, [.command])
        XCTAssertEqual(menu.items.first { $0.title == "退出 MenuReader" }?.keyEquivalent, "q")
        XCTAssertEqual(menu.items.first { $0.title == "退出 MenuReader" }?.keyEquivalentModifierMask, [.command])
        XCTAssertEqual(menu.items.first { $0.title == "登录时打开" }?.state, .on)
    }

    func testDynamicTitlesDoNotUseCheckmarks() {
        let visible = MainMenuBuilder().buildMenu(snapshot: snapshot())
        XCTAssertEqual(visible.items[0].state, .off)
        XCTAssertEqual(visible.items[1].state, .off)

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
        XCTAssertEqual(hidden.items[0].title, "显示阅读")
        XCTAssertEqual(hidden.items[1].title, "开始自动翻页")
        XCTAssertTrue(hidden.items[0].isEnabled)
        XCTAssertFalse(hidden.items[1].isEnabled)
        XCTAssertFalse(hidden.items[2].isEnabled)
        XCTAssertFalse(hidden.items[3].isEnabled)
        XCTAssertTrue(hidden.items.first { $0.title == "添加书籍…" }!.isEnabled)
        XCTAssertTrue(hidden.items.first { $0.title == "管理书库…" } == nil)
        let library = hidden.items.first { $0.title == "书库" }!.submenu!
        XCTAssertTrue(library.items.first { $0.title == "管理书库…" }!.isEnabled)
        XCTAssertTrue(library.items.filter { $0.title.hasSuffix(".txt") }.allSatisfy { !$0.isEnabled })
        XCTAssertFalse(library.items.first { $0.title == "上一本书" }!.isEnabled)
        XCTAssertFalse(library.items.first { $0.title == "下一本书" }!.isEnabled)
    }

    func testBookSubmenuIncludesDirectSelectionWrapCommandsAndManagement() {
        let library = MainMenuBuilder().buildMenu(snapshot: snapshot()).items.first { $0.title == "书库" }!.submenu!
        XCTAssertEqual(library.items.count, 8)
        XCTAssertEqual(library.items[0].state, .on)
        XCTAssertEqual(library.items[1].state, .off)
        XCTAssertEqual(library.items[2].state, .off)
        XCTAssertEqual(library.items.first { $0.title == "上一本书" }?.keyEquivalent, "k")
        XCTAssertEqual(library.items.first { $0.title == "下一本书" }?.keyEquivalent, "j")
        XCTAssertTrue(library.items.first { $0.title == "上一本书" }!.isEnabled)
        XCTAssertTrue(library.items.first { $0.title == "下一本书" }!.isEnabled)
        XCTAssertNotNil(library.items.first { $0.title == "管理书库…" })
    }

    func testValueAndScreenSubmenusHaveExclusiveCheckmarks() {
        let menu = MainMenuBuilder().buildMenu(snapshot: snapshot())
        let pageSizes = menu.items.first { $0.title.hasPrefix("每页字数") }!.submenu!
        XCTAssertEqual(pageSizes.items.count, 6)
        XCTAssertEqual(pageSizes.items.filter { $0.state == .on }.map(\.title), ["20 字"])

        let intervals = menu.items.first { $0.title.hasPrefix("自动翻页间隔") }!.submenu!
        XCTAssertEqual(intervals.items.count, 10)
        XCTAssertEqual(intervals.items.filter { $0.state == .on }.map(\.title), ["1.0 秒"])

        let screensMenu = menu.items.first { $0.title == "显示屏幕" }!.submenu!
        XCTAssertEqual(screensMenu.items.first { $0.title == "所有屏幕" }?.state, .off)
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
        let allScreens = allMenu.items.first { $0.title == "显示屏幕" }!.submenu!
        XCTAssertEqual(allScreens.items.first { $0.title == "所有屏幕" }?.state, .on)
        XCTAssertEqual(allScreens.items.first { $0.title == "主显示器" }?.state, .off)
        XCTAssertEqual(allScreens.items.first { $0.title == "外接显示器" }?.state, .off)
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
            currentBookReadError: ReaderConstants.readErrorMessage,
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
        let failedBook = menu.items.first { $0.title == "书库" }!.submenu!.items[0]
        XCTAssertEqual(failedBook.title, "⚠️ \(books[0].name)")
        XCTAssertEqual(failedBook.toolTip, ReaderConstants.readErrorMessage)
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
        let library = empty.items.first { $0.title == "书库" }!.submenu!
        XCTAssertEqual(library.items[0].title, "无书籍")
        XCTAssertFalse(library.items[0].isEnabled)
        XCTAssertFalse(library.items.first { $0.title == "上一本书" }!.isEnabled)
        XCTAssertFalse(library.items.first { $0.title == "下一本书" }!.isEnabled)
        XCTAssertTrue(library.items.first { $0.title == "管理书库…" }!.isEnabled)
        XCTAssertTrue(empty.items.first { $0.title == "添加书籍…" }!.isEnabled)
    }

    func testRemovedDisplayModeAndShortcutAreAbsentRecursively() {
        let menu = MainMenuBuilder().buildMenu(snapshot: snapshot())
        func allItems(_ menu: NSMenu) -> [NSMenuItem] {
            menu.items.flatMap { item in
                [item] + (item.submenu.map(allItems) ?? [])
            }
        }
        let items = allItems(menu)
        XCTAssertFalse(items.contains { $0.title == "显示位置" || $0.title == "右侧" || $0.title == "切换显示位置" })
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
        let tabs = SettingsWindow.makeTabViewController(store: store)
        XCTAssertEqual(tabs.tabViewItems.count, 2)
        XCTAssertEqual(tabs.tabViewItems.map { $0.viewController?.title }, ["设置", "书库"])
    }
}
