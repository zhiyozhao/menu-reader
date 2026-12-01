import XCTest
@testable import MenuReader

@MainActor
private final class WindowControllerSpy: ReaderWindowControlling {
    var shownTexts: [String] = []
    var hideCount = 0
    var selectedScreenIDs: Set<String> = []

    func show(text: String) { shownTexts.append(text) }
    func hide() { hideCount += 1 }
    func updateWidth(forPageSize pageSize: Int) {}
    func updateScreens(_ screenIDs: Set<String>) { selectedScreenIDs = screenIDs }
}

@MainActor
final class ReaderStoreTests: XCTestCase {
    private let screens = [
        DisplayScreen(id: "main", name: "主显示器", isMain: true),
        DisplayScreen(id: "external", name: "外接显示器", isMain: false),
    ]

    private func makeStore(
        defaults: UserDefaults,
        window: WindowControllerSpy,
        books: [Book]? = nil
    ) -> ReaderStore {
        ReaderStore(
            defaults: defaults,
            screenProvider: { self.screens },
            windowController: window,
            textLoader: { _ in String(repeating: "一二三四五六七八九十", count: 10) },
            libraryLoader: { _ in ReaderLibrary(
                books: books ?? [Book(name: "测试.txt", path: "/tmp/test-only.txt")],
                currentBookIndex: 0
            ) }
        )
    }

    func testStoreManualCommandsPauseAndDoNotWrap() {
        let suite = "MenuReaderTests.StoreManual.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }
        let window = WindowControllerSpy()
        let store = makeStore(defaults: defaults, window: window)

        XCTAssertEqual(store.currentPage, 0)
        store.previousPage()
        XCTAssertEqual(store.currentPage, 0)
        store.togglePlayback()
        XCTAssertTrue(store.isPlaying)
        store.nextPage()
        XCTAssertEqual(store.currentPage, 1)
        XCTAssertFalse(store.isPlaying)

        store.togglePlayback()
        store.previousPage()
        XCTAssertEqual(store.currentPage, 0)
        XCTAssertFalse(store.isPlaying)
    }

    func testStorePersistsExplicitScreenSelectionAndKeepsOneScreen() {
        let suite = "MenuReaderTests.StoreScreens.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }
        let window = WindowControllerSpy()
        let store = makeStore(defaults: defaults, window: window)

        XCTAssertEqual(store.selectedScreenIDs, ["main"])
        store.toggleScreen("external")
        XCTAssertEqual(store.selectedScreenIDs, ["main", "external"])
        XCTAssertEqual(Set(defaults.stringArray(forKey: UserDefaultsKey.selectedScreenIDs) ?? []), ["main", "external"])

        store.selectAllScreens()
        XCTAssertEqual(defaults.stringArray(forKey: UserDefaultsKey.selectedScreenIDs), [ScreenSelectionLogic.allScreensID])
        store.toggleScreen("main")
        XCTAssertEqual(store.selectedScreenIDs, ["external"])
        store.toggleScreen("external")
        XCTAssertEqual(store.selectedScreenIDs, ["external"])
        XCTAssertEqual(window.selectedScreenIDs, ["external"])
    }

    func testStoreReadsLegacyRightAsCenterWithoutRewritingDefaults() {
        let suite = "MenuReaderTests.StoreCompatibility.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }
        defaults.set("right", forKey: UserDefaultsKey.displayMode)
        let window = WindowControllerSpy()
        let store = makeStore(defaults: defaults, window: window)

        XCTAssertEqual(store.displayMode, .center)
        XCTAssertEqual(defaults.string(forKey: UserDefaultsKey.displayMode), "right")
        XCTAssertFalse(window.shownTexts.isEmpty)
    }

    func testReadFailureShowsMessageAndCanBeHiddenAndRestored() {
        enum ExpectedError: Error { case unreadable }
        let suite = "MenuReaderTests.StoreReadFailure.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }
        let window = WindowControllerSpy()
        let store = ReaderStore(
            defaults: defaults,
            screenProvider: { self.screens },
            windowController: window,
            textLoader: { _ in throw ExpectedError.unreadable },
            libraryLoader: { _ in ReaderLibrary(
                books: [Book(name: "测试.txt", path: "/tmp/missing-test-only.txt")],
                currentBookIndex: 0
            ) }
        )

        XCTAssertEqual(store.currentBookReadError, ReaderConstants.readErrorMessage)
        XCTAssertEqual(store.currentText, ReaderConstants.readErrorMessage)
        XCTAssertTrue(store.hasDisplayableContent)
        XCTAssertFalse(store.hasPages)
        XCTAssertEqual(window.shownTexts.last, ReaderConstants.readErrorMessage)

        store.toggleVisibility()
        XCTAssertTrue(store.isHidden)
        store.toggleVisibility()
        XCTAssertFalse(store.isHidden)
        XCTAssertEqual(window.shownTexts.last, ReaderConstants.readErrorMessage)
    }

    func testNoBookStateDoesNotShowFloatingWindow() {
        let suite = "MenuReaderTests.StoreEmpty.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }
        let window = WindowControllerSpy()
        let store = makeStore(defaults: defaults, window: window, books: [])

        XCTAssertFalse(store.hasPages)
        XCTAssertEqual(store.currentText, "")
        XCTAssertTrue(window.shownTexts.isEmpty)
        XCTAssertFalse(store.menuState.canToggleVisibility)
        XCTAssertFalse(store.menuState.canTogglePlayback)
    }
}
