import AppKit
import Foundation
import ServiceManagement
import UniformTypeIdentifiers

@MainActor
final class ReaderStore: ObservableObject {
    @Published private(set) var currentText = ""
    @Published private(set) var currentBookReadError: String?
    @Published private(set) var isPlaying = false
    @Published private(set) var currentPage = 0
    @Published private(set) var totalPages = 0
    @Published private(set) var currentBookIndex = 0
    @Published private(set) var books: [Book] = []
    @Published private(set) var isHidden = false
    @Published private(set) var pageInterval: TimeInterval = 1.0
    @Published private(set) var launchAtLogin = false
    @Published private(set) var availableScreens: [DisplayScreen] = []
    let displayMode: DisplayMode

    @Published var pageSize = ReaderConstants.defaultPageSize {
        didSet {
            guard isInitialized else { return }
            defaults.set(pageSize, forKey: UserDefaultsKey.pageSize)
            windowController?.updateWidth(forPageSize: pageSize)
            reloadWithNewPageSize()
        }
    }

    /// `ScreenSelectionLogic.allScreensID` means all; empty/invalid values use the main display.
    @Published var selectedScreenIDs: Set<String> = [] {
        didSet {
            guard isInitialized else { return }
            defaults.set(selectedScreenIDs.sorted(), forKey: UserDefaultsKey.selectedScreenIDs)
            windowController?.updateScreens(selectedScreenIDs)
        }
    }

    private let defaults: UserDefaults
    private let screenProvider: () -> [DisplayScreen]
    private let windowController: ReaderWindowControlling?
    private let textLoader: (String) throws -> String
    private var pages: [SlicedPage] = []
    private var timer: Timer?
    private var wasPlayingBeforeHidden = false
    private var bookSwitchTask: Task<Void, Never>?
    private var persistTask: Task<Void, Never>?
    private var isInitialized = false

    var hasPages: Bool { !pages.isEmpty }
    var hasDisplayableContent: Bool { hasPages || currentBookReadError != nil }

    var currentBookName: String {
        guard books.indices.contains(currentBookIndex) else { return "无书籍" }
        return books[currentBookIndex].name
    }

    var menuState: MenuState {
        MenuState(
            hasBooks: !books.isEmpty,
            hasPages: hasPages,
            isHidden: isHidden,
            isPlaying: isPlaying,
            currentPage: currentPage,
            totalPages: totalPages,
            bookCount: books.count
        )
    }

    var screenSelectionSummary: String {
        if ScreenSelectionLogic.isAllScreensSelected(selectedScreenIDs) { return "所有屏幕" }
        if selectedScreenIDs.count > 1 { return "\(selectedScreenIDs.count) 块屏幕" }
        if let id = selectedScreenIDs.first,
           let screen = availableScreens.first(where: { $0.id == id }) {
            return screen.name
        }
        return "主显示器"
    }

    convenience init() {
        self.init(
            screenProvider: { NSScreen.menuReaderScreens },
            windowController: CenterDisplayWindow.shared
        )
    }

    init(
        defaults: UserDefaults = .standard,
        screenProvider: @escaping () -> [DisplayScreen],
        windowController: ReaderWindowControlling?,
        textLoader: @escaping (String) throws -> String = TextBookLoader.loadText(from:),
        libraryLoader: (UserDefaults) -> ReaderLibrary = { ReaderStorage.loadLibrary(defaults: $0) }
    ) {
        self.defaults = defaults
        self.screenProvider = screenProvider
        self.windowController = windowController
        self.textLoader = textLoader

        displayMode = DisplayMode(storedValue: defaults.string(forKey: UserDefaultsKey.displayMode))
        let storedPageSize = defaults.integer(forKey: UserDefaultsKey.pageSize)
        pageSize = storedPageSize > 0 ? storedPageSize : ReaderConstants.defaultPageSize
        let storedInterval = defaults.double(forKey: UserDefaultsKey.pageInterval)
        pageInterval = storedInterval > 0 ? max(storedInterval, 0.1) : 1.0
        launchAtLogin = defaults.bool(forKey: UserDefaultsKey.launchAtLogin)

        let screens = screenProvider()
        availableScreens = screens
        let savedScreenIDs = Set(defaults.stringArray(forKey: UserDefaultsKey.selectedScreenIDs) ?? [])
        selectedScreenIDs = ScreenSelectionLogic.normalizedSelection(savedScreenIDs, screens: screens)

        let library = libraryLoader(defaults)
        books = library.books
        currentBookIndex = library.currentBookIndex
        if books.indices.contains(currentBookIndex) {
            loadCurrentBook()
        }
        isInitialized = true
        windowController?.updateWidth(forPageSize: pageSize)
        windowController?.updateScreens(selectedScreenIDs)
        syncCenterWindow()
    }

    func refreshScreens() {
        let screens = screenProvider()
        availableScreens = screens
        let normalized = ScreenSelectionLogic.normalizedSelection(selectedScreenIDs, screens: screens)
        if normalized != selectedScreenIDs {
            selectedScreenIDs = normalized
        } else {
            windowController?.updateScreens(normalized)
        }
    }

    func isScreenSelected(_ screenID: String) -> Bool {
        ScreenSelectionLogic.targetScreenIDs(selectedScreenIDs, screens: availableScreens).contains(screenID)
    }

    func selectAllScreens() {
        selectedScreenIDs = ScreenSelectionLogic.selectAllScreens()
    }

    func toggleScreen(_ screenID: String) {
        selectedScreenIDs = ScreenSelectionLogic.togglingScreen(
            screenID,
            stored: selectedScreenIDs,
            screens: availableScreens
        )
    }

    func flushPendingPersist() {
        persistTask?.cancel()
        persistTask = nil
        saveLibrary(immediately: true)
    }

    func addBooks() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.plainText]
        panel.allowsMultipleSelection = true
        panel.canChooseDirectories = false
        panel.canChooseFiles = true
        guard panel.runModal() == .OK else { return }

        let existingPaths = Set(books.map(\.path))
        let newBooks = panel.urls
            .filter { !existingPaths.contains($0.path) }
            .map { Book(name: $0.lastPathComponent, path: $0.path) }
        guard !newBooks.isEmpty else { return }

        let wasEmpty = books.isEmpty
        books.append(contentsOf: newBooks)
        if wasEmpty {
            currentBookIndex = 0
            loadCurrentBook()
        } else {
            refreshBookMetadata(for: newBooks)
        }
        saveLibrary(immediately: true)
    }

    func removeBook(at index: Int) {
        guard books.indices.contains(index) else { return }
        bookSwitchTask?.cancel()
        books.remove(at: index)

        if books.isEmpty {
            stopPlayback()
            currentBookReadError = nil
            currentBookIndex = 0
            currentPage = 0
            totalPages = 0
            pages = []
            currentText = ""
            isHidden = false
            wasPlayingBeforeHidden = false
            syncCenterWindow()
            saveLibrary(immediately: true)
            return
        }

        if index < currentBookIndex {
            currentBookIndex -= 1
        } else {
            currentBookIndex = min(currentBookIndex, books.count - 1)
        }
        loadCurrentBook()
        saveLibrary(immediately: true)
    }

    func selectBook(at index: Int) {
        guard menuState.canSelectBook else { return }
        guard books.indices.contains(index), index != currentBookIndex else { return }
        saveCurrentProgress()

        let wasPlaying = isPlaying
        stopPlayback()
        currentBookIndex = index
        currentBookReadError = nil
        currentText = "📖 \(books[currentBookIndex].name)"
        syncCenterWindow()

        bookSwitchTask?.cancel()
        bookSwitchTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: ReaderConstants.bookSwitchDelay)
            guard !Task.isCancelled else { return }
            self.loadCurrentBook()
            if wasPlaying, self.menuState.canTogglePlayback {
                self.startPlayback()
            }
        }
        saveLibrary(immediately: true)
    }

    func nextBook() {
        guard menuState.canSwitchBook,
              let index = ReadingInteractionLogic.adjacentBook(
                current: currentBookIndex,
                bookCount: books.count,
                direction: .next
              ) else { return }
        selectBook(at: index)
    }

    func previousBook() {
        guard menuState.canSwitchBook,
              let index = ReadingInteractionLogic.adjacentBook(
                current: currentBookIndex,
                bookCount: books.count,
                direction: .previous
              ) else { return }
        selectBook(at: index)
    }

    func nextPage() {
        performManualPageTurn(.next)
    }

    func previousPage() {
        performManualPageTurn(.previous)
    }

    private func performManualPageTurn(_ direction: PageTurnDirection) {
        guard !isHidden,
              let result = ReadingInteractionLogic.manualPageTurn(
                current: currentPage,
                pageCount: totalPages,
                isPlaying: isPlaying,
                direction: direction
              ) else { return }
        stopPlayback()
        applyPageTurn(result)
    }

    private func performAutomaticPageTurn() {
        guard isPlaying, !isHidden,
              let result = ReadingInteractionLogic.automaticNextPage(
                current: currentPage,
                pageCount: totalPages
              ) else {
            stopPlayback()
            return
        }
        applyPageTurn(result)
        if !result.isPlaying { stopPlayback() }
    }

    private func applyPageTurn(_ result: PageTurnResult) {
        guard result.pageIndex != currentPage else { return }
        currentPage = result.pageIndex
        updateDisplay()
        saveCurrentProgress()
    }

    func togglePlayback() {
        if isPlaying {
            stopPlayback()
        } else {
            startPlayback()
        }
    }

    private func startPlayback() {
        guard menuState.canTogglePlayback else { return }
        restartPlaybackTimer()
        isPlaying = true
    }

    private func stopPlayback() {
        timer?.invalidate()
        timer = nil
        isPlaying = false
    }

    private func restartPlaybackTimer() {
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: pageInterval, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.performAutomaticPageTurn()
            }
        }
    }

    func setInterval(_ interval: TimeInterval) {
        pageInterval = max(interval, 0.1)
        defaults.set(pageInterval, forKey: UserDefaultsKey.pageInterval)
        if isPlaying { restartPlaybackTimer() }
    }

    func setLaunchAtLogin(enabled: Bool) {
        guard enabled != launchAtLogin else { return }
        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
            launchAtLogin = enabled
            defaults.set(enabled, forKey: UserDefaultsKey.launchAtLogin)
        } catch {
            print("Failed to \(enabled ? "enable" : "disable") launch at login: \(error)")
        }
    }

    func toggleVisibility() {
        guard hasDisplayableContent else { return }
        isHidden.toggle()
        if isHidden {
            wasPlayingBeforeHidden = isPlaying
            stopPlayback()
            windowController?.hide()
        } else {
            syncCenterWindow()
            if wasPlayingBeforeHidden, menuState.canTogglePlayback {
                startPlayback()
            }
        }
    }

    private func loadCurrentBook() {
        bookSwitchTask = nil
        guard books.indices.contains(currentBookIndex) else {
            currentText = ""
            currentBookReadError = nil
            pages = []
            totalPages = 0
            currentPage = 0
            stopPlayback()
            syncCenterWindow()
            return
        }

        do {
            let text = try textLoader(books[currentBookIndex].path)
            pages = PageSlicer.slice(content: text, pageSize: pageSize)
            totalPages = pages.count
            books[currentBookIndex].totalPages = totalPages
            currentPage = PageSlicer.pageIndex(forCharacterOffset: books[currentBookIndex].characterOffset, in: pages)
            currentBookReadError = nil
            if totalPages <= 1 { stopPlayback() }
            updateDisplay()
        } catch {
            pages = []
            totalPages = 0
            currentPage = 0
            currentBookReadError = ReaderConstants.readErrorMessage
            currentText = ReaderConstants.readErrorMessage
            stopPlayback()
            syncCenterWindow()
        }
    }

    private func updateDisplay() {
        guard pages.indices.contains(currentPage) else {
            currentText = ""
            syncCenterWindow()
            return
        }
        currentText = ReaderTextPipeline.displayLine(pages[currentPage].text)
        books[currentBookIndex].currentPage = currentPage
        syncCenterWindow()
    }

    private func syncCenterWindow() {
        if hasDisplayableContent, !isHidden {
            windowController?.show(text: currentText)
        } else {
            windowController?.hide()
        }
    }

    private func saveCurrentProgress() {
        guard books.indices.contains(currentBookIndex) else { return }
        books[currentBookIndex].currentPage = currentPage
        if pages.indices.contains(currentPage) {
            books[currentBookIndex].characterOffset = pages[currentPage].startOffset
        }
        saveLibrary()
    }

    private func reloadWithNewPageSize() {
        guard books.indices.contains(currentBookIndex) else { return }
        if pages.indices.contains(currentPage) {
            books[currentBookIndex].characterOffset = pages[currentPage].startOffset
        }
        loadCurrentBook()
    }

    private func refreshBookMetadata(for newBooks: [Book]) {
        for book in newBooks {
            guard let index = books.firstIndex(where: { $0.id == book.id }),
                  let text = try? textLoader(books[index].path) else { continue }
            let sliced = PageSlicer.slice(content: text, pageSize: pageSize)
            books[index].totalPages = sliced.count
            books[index].currentPage = PageSlicer.pageIndex(
                forCharacterOffset: books[index].characterOffset,
                in: sliced
            )
        }
    }

    private func saveLibrary(immediately: Bool = false) {
        persistTask?.cancel()
        let library = ReaderLibrary(books: books, currentBookIndex: currentBookIndex)
        if immediately {
            persistTask = nil
            ReaderStorage.saveLibrary(library, defaults: defaults)
            return
        }
        persistTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: ReaderConstants.persistDebounceDelay)
            guard !Task.isCancelled else { return }
            self.persistTask = nil
            let latest = ReaderLibrary(books: self.books, currentBookIndex: self.currentBookIndex)
            ReaderStorage.saveLibrary(latest, defaults: self.defaults)
        }
    }
}
