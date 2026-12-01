import AppKit
import Combine
import KeyboardShortcuts
import SwiftUI

@main
struct MenuReaderApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    var body: some Scene {
        Settings { EmptyView() }
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem!
    private var store: ReaderStore!
    private var menuBuilder: MainMenuBuilder!
    private var cancellables = Set<AnyCancellable>()
    private var appearanceObservation: NSKeyValueObservation?
    private var screenObserver: NSObjectProtocol?

    func applicationWillTerminate(_ notification: Notification) {
        store.flushPendingPersist()
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        UserDefaults.standard.register(defaults: [
            UserDefaultsKey.pageSize: ReaderConstants.defaultPageSize,
            UserDefaultsKey.pageInterval: 1.0,
            UserDefaultsKey.displayMode: DisplayMode.center.rawValue,
            UserDefaultsKey.selectedScreenIDs: [String](),
            UserDefaultsKey.launchAtLogin: false,
        ])

        store = ReaderStore()
        menuBuilder = MainMenuBuilder(actions: MainMenuActions(
            toggleVisibility: { [weak self] in self?.store.toggleVisibility() },
            togglePlayback: { [weak self] in self?.store.togglePlayback() },
            previousPage: { [weak self] in self?.store.previousPage() },
            nextPage: { [weak self] in self?.store.nextPage() },
            previousBook: { [weak self] in self?.store.previousBook() },
            nextBook: { [weak self] in self?.store.nextBook() },
            selectBook: { [weak self] index in self?.store.selectBook(at: index) },
            addBooks: { [weak self] in self?.store.addBooks() },
            manageLibrary: { [weak self] in self?.showSettings(.library) },
            setPageSize: { [weak self] size in self?.store.pageSize = size },
            setInterval: { [weak self] interval in self?.store.setInterval(interval) },
            selectAllScreens: { [weak self] in self?.store.selectAllScreens() },
            toggleScreen: { [weak self] id in self?.store.toggleScreen(id) },
            setLaunchAtLogin: { [weak self] enabled in self?.store.setLaunchAtLogin(enabled: enabled) },
            openSettings: { [weak self] in self?.showSettings(.settings) },
            quit: { NSApplication.shared.terminate(nil) }
        ))

        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        if let button = statusItem.button {
            button.action = #selector(statusItemClicked)
            button.target = self
            button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        }

        HotKeyManager.shared.setup(store: store)
        CenterDisplayWindow.shared.onHide = { [weak self] in self?.store.toggleVisibility() }
        CenterDisplayWindow.shared.onPageTurn = { [weak self] direction in
            switch direction {
            case .previous: self?.store.previousPage()
            case .next: self?.store.nextPage()
            }
        }
        CenterDisplayWindow.shared.onRightClick = { [weak self] view in
            guard let self, let window = view.window else { return }
            let menu = self.buildMenu()
            menu.appearance = NSApp.effectiveAppearance
            let mouseInScreen = NSEvent.mouseLocation
            let mouseInWindow = window.convertPoint(fromScreen: mouseInScreen)
            let mouseInView = view.convert(mouseInWindow, from: nil)
            menu.popUp(positioning: nil, at: NSPoint(x: mouseInView.x, y: view.bounds.height), in: view)
        }

        store.$currentText
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in self?.updateStatusItemIcon() }
            .store(in: &cancellables)
        store.$isHidden
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in self?.updateStatusItemIcon() }
            .store(in: &cancellables)

        updateStatusItemIcon()
        if let button = statusItem.button {
            appearanceObservation = button.observe(\.effectiveAppearance, options: [.initial, .new]) { button, _ in
                Task { @MainActor in
                    CenterDisplayWindow.shared.updateMenuBarAppearance(button.effectiveAppearance)
                }
            }
        }

        screenObserver = NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                self?.store.refreshScreens()
            }
        }
    }

    @objc private func statusItemClicked() {
        // Both buttons open the same complete command index; neither toggles reading.
        guard let button = statusItem.button, let window = button.window else { return }
        let menu = buildMenu()
        menu.appearance = NSApp.effectiveAppearance
        let mouseInScreen = NSEvent.mouseLocation
        let mouseInWindow = window.convertPoint(fromScreen: mouseInScreen)
        let mouseInButton = button.convert(mouseInWindow, from: nil)
        menu.popUp(positioning: nil, at: NSPoint(x: mouseInButton.x, y: button.bounds.height), in: button)
    }

    private func updateStatusItemIcon() {
        guard let button = statusItem.button else { return }
        statusItem.length = NSStatusItem.squareLength
        button.title = ""
        let hasVisibleReading = store.hasDisplayableContent && !store.isHidden
        let symbol = hasVisibleReading ? "book.fill" : "book"
        let accessibility = store.books.isEmpty ? "MenuReader，尚未添加书籍" : "MenuReader"
        button.image = NSImage(systemSymbolName: symbol, accessibilityDescription: accessibility)
        button.setAccessibilityLabel(accessibility)
    }

    private func currentMenuSnapshot() -> MainMenuSnapshot {
        let names: [GlobalMenuCommand: KeyboardShortcuts.Name] = [
            .visibility: .toggleVisibility,
            .playback: .togglePlayback,
            .previousPage: .previousPage,
            .nextPage: .nextPage,
            .previousBook: .previousBook,
            .nextBook: .nextBook,
        ]
        var shortcuts = MenuShortcut.defaults
        for (command, name) in names {
            if let shortcut = KeyboardShortcuts.Shortcut(name: name),
               let menuShortcut = MenuShortcut(shortcut: shortcut) {
                shortcuts[command] = menuShortcut
            } else {
                shortcuts.removeValue(forKey: command)
            }
        }
        return MainMenuSnapshot(
            state: store.menuState,
            books: store.books,
            currentBookIndex: store.currentBookIndex,
            currentBookReadError: store.currentBookReadError,
            pageSize: store.pageSize,
            pageInterval: store.pageInterval,
            screens: store.availableScreens,
            selectedScreenIDs: store.selectedScreenIDs,
            launchAtLogin: store.launchAtLogin,
            shortcuts: shortcuts
        )
    }

    private func buildMenu() -> NSMenu {
        menuBuilder.buildMenu(snapshot: currentMenuSnapshot())
    }

    private func showSettings(_ tab: SettingsTab) {
        SettingsWindow.shared.show(store: store, selecting: tab)
    }
}
