import AppKit
import KeyboardShortcuts

enum GlobalMenuCommand: CaseIterable {
    case visibility
    case playback
    case previousPage
    case nextPage
    case previousBook
    case nextBook
}

struct MenuShortcut {
    let keyEquivalent: String
    let modifierMask: NSEvent.ModifierFlags

    @MainActor
    init?(shortcut: KeyboardShortcuts.Shortcut?) {
        guard let keyEquivalent = shortcut?.nsMenuItemKeyEquivalent else { return nil }
        self.keyEquivalent = keyEquivalent
        self.modifierMask = shortcut?.modifiers ?? []
    }

    init(_ keyEquivalent: String, modifiers: NSEvent.ModifierFlags) {
        self.keyEquivalent = keyEquivalent
        self.modifierMask = modifiers
    }

    static let defaults: [GlobalMenuCommand: MenuShortcut] = [
        .visibility: MenuShortcut("o", modifiers: [.control, .option]),
        .playback: MenuShortcut("p", modifiers: [.control, .option]),
        .previousPage: MenuShortcut("h", modifiers: [.control, .option]),
        .nextPage: MenuShortcut("l", modifiers: [.control, .option]),
        .previousBook: MenuShortcut("k", modifiers: [.control, .option]),
        .nextBook: MenuShortcut("j", modifiers: [.control, .option]),
    ]
}

struct MainMenuSnapshot {
    let state: MenuState
    let books: [Book]
    let currentBookIndex: Int
    let currentBookReadError: String?
    let pageSize: Int
    let pageInterval: TimeInterval
    let screens: [DisplayScreen]
    let selectedScreenIDs: Set<String>
    let launchAtLogin: Bool
    let shortcuts: [GlobalMenuCommand: MenuShortcut]
}

struct MainMenuActions {
    var toggleVisibility: () -> Void = {}
    var togglePlayback: () -> Void = {}
    var previousPage: () -> Void = {}
    var nextPage: () -> Void = {}
    var previousBook: () -> Void = {}
    var nextBook: () -> Void = {}
    var selectBook: (Int) -> Void = { _ in }
    var addBooks: () -> Void = {}
    var manageLibrary: () -> Void = {}
    var setPageSize: (Int) -> Void = { _ in }
    var setInterval: (TimeInterval) -> Void = { _ in }
    var selectAllScreens: () -> Void = {}
    var toggleScreen: (String) -> Void = { _ in }
    var setLaunchAtLogin: (Bool) -> Void = { _ in }
    var openSettings: () -> Void = {}
    var quit: () -> Void = {}
}

@MainActor
final class MainMenuBuilder: NSObject {
    private let actions: MainMenuActions

    init(actions: MainMenuActions = MainMenuActions()) {
        self.actions = actions
    }

    func buildMenu(snapshot: MainMenuSnapshot) -> NSMenu {
        let menu = NSMenu()
        menu.autoenablesItems = false

        menu.addItem(commandItem(
            title: snapshot.state.visibilityTitle,
            action: #selector(toggleVisibility),
            shortcut: snapshot.shortcuts[.visibility],
            enabled: snapshot.state.canToggleVisibility || snapshot.currentBookReadError != nil
        ))
        menu.addItem(commandItem(
            title: snapshot.state.playbackTitle,
            action: #selector(togglePlayback),
            shortcut: snapshot.shortcuts[.playback],
            enabled: snapshot.state.canTogglePlayback
        ))
        menu.addItem(commandItem(
            title: "上一页",
            action: #selector(previousPage),
            shortcut: snapshot.shortcuts[.previousPage],
            enabled: snapshot.state.canPreviousPage
        ))
        menu.addItem(commandItem(
            title: "下一页",
            action: #selector(nextPage),
            shortcut: snapshot.shortcuts[.nextPage],
            enabled: snapshot.state.canNextPage
        ))

        menu.addItem(.separator())
        menu.addItem(buildBookSubmenu(snapshot: snapshot))

        let addItem = commandItem(title: "添加书籍…", action: #selector(addBooks))
        menu.addItem(addItem)
        menu.addItem(buildPageSizeSubmenu(snapshot: snapshot))
        menu.addItem(buildIntervalSubmenu(snapshot: snapshot))

        menu.addItem(.separator())
        if snapshot.screens.count > 1 {
            menu.addItem(buildScreenSubmenu(snapshot: snapshot))
        }

        let loginItem = commandItem(
            title: "登录时打开",
            action: #selector(toggleLaunchAtLogin(_:)),
            enabled: true
        )
        loginItem.state = snapshot.launchAtLogin ? .on : .off
        menu.addItem(loginItem)

        menu.addItem(.separator())
        let settingsItem = commandItem(title: "设置…", action: #selector(openSettings))
        settingsItem.keyEquivalent = ","
        settingsItem.keyEquivalentModifierMask = [.command]
        menu.addItem(settingsItem)

        let quitItem = commandItem(title: "退出 MenuReader", action: #selector(quit))
        quitItem.keyEquivalent = "q"
        quitItem.keyEquivalentModifierMask = [.command]
        menu.addItem(quitItem)
        return menu
    }

    private func commandItem(
        title: String,
        action: Selector,
        shortcut: MenuShortcut? = nil,
        enabled: Bool = true
    ) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: shortcut?.keyEquivalent ?? "")
        item.target = self
        item.keyEquivalentModifierMask = shortcut?.modifierMask ?? []
        item.isEnabled = enabled
        if #available(macOS 12.0, *), shortcut != nil {
            item.allowsAutomaticKeyEquivalentLocalization = false
        }
        return item
    }

    private func buildBookSubmenu(snapshot: MainMenuSnapshot) -> NSMenuItem {
        let item = NSMenuItem(title: "书库", action: nil, keyEquivalent: "")
        let submenu = NSMenu()
        submenu.autoenablesItems = false

        if snapshot.books.isEmpty {
            let emptyItem = NSMenuItem(title: "无书籍", action: nil, keyEquivalent: "")
            emptyItem.isEnabled = false
            submenu.addItem(emptyItem)
        } else {
            for (index, book) in snapshot.books.enumerated() {
                let isCurrent = snapshot.currentBookIndex == index
                let readError = isCurrent ? snapshot.currentBookReadError : nil
                let title = readError == nil ? book.name : "⚠️ \(book.name)"
                let bookItem = commandItem(title: title, action: #selector(selectBook(_:)))
                bookItem.tag = index
                bookItem.state = isCurrent ? .on : .off
                bookItem.toolTip = readError
                bookItem.isEnabled = snapshot.state.canSelectBook
                submenu.addItem(bookItem)
            }
        }

        submenu.addItem(.separator())
        submenu.addItem(commandItem(
            title: "上一本书",
            action: #selector(previousBook),
            shortcut: snapshot.shortcuts[.previousBook],
            enabled: snapshot.state.canSwitchBook
        ))
        submenu.addItem(commandItem(
            title: "下一本书",
            action: #selector(nextBook),
            shortcut: snapshot.shortcuts[.nextBook],
            enabled: snapshot.state.canSwitchBook
        ))
        submenu.addItem(.separator())
        submenu.addItem(commandItem(title: "管理书库…", action: #selector(manageLibrary)))
        item.submenu = submenu
        return item
    }

    private func buildPageSizeSubmenu(snapshot: MainMenuSnapshot) -> NSMenuItem {
        let item = NSMenuItem(title: "每页字数（当前：\(snapshot.pageSize) 字）", action: nil, keyEquivalent: "")
        let submenu = NSMenu()
        submenu.autoenablesItems = false
        for size in ReaderOptions.pageSizes {
            let sizeItem = commandItem(title: "\(size) 字", action: #selector(setPageSize(_:)))
            sizeItem.tag = size
            sizeItem.state = snapshot.pageSize == size ? .on : .off
            submenu.addItem(sizeItem)
        }
        item.submenu = submenu
        return item
    }

    private func buildIntervalSubmenu(snapshot: MainMenuSnapshot) -> NSMenuItem {
        let title = String(format: "自动翻页间隔（当前：%.1f 秒）", snapshot.pageInterval)
        let item = NSMenuItem(title: title, action: nil, keyEquivalent: "")
        let submenu = NSMenu()
        submenu.autoenablesItems = false
        for interval in ReaderOptions.intervals {
            let intervalItem = commandItem(
                title: String(format: "%.1f 秒", interval),
                action: #selector(setInterval(_:))
            )
            intervalItem.representedObject = interval
            intervalItem.state = snapshot.pageInterval == interval ? .on : .off
            submenu.addItem(intervalItem)
        }
        item.submenu = submenu
        return item
    }

    private func buildScreenSubmenu(snapshot: MainMenuSnapshot) -> NSMenuItem {
        let item = NSMenuItem(title: "显示屏幕", action: nil, keyEquivalent: "")
        let submenu = NSMenu()
        submenu.autoenablesItems = false

        let allItem = commandItem(title: "所有屏幕", action: #selector(selectAllScreens))
        let isAll = ScreenSelectionLogic.isAllScreensSelected(snapshot.selectedScreenIDs)
        allItem.state = isAll ? .on : .off
        submenu.addItem(allItem)
        submenu.addItem(.separator())

        for screen in snapshot.screens {
            let screenItem = commandItem(title: screen.name, action: #selector(toggleScreen(_:)))
            screenItem.representedObject = screen.id
            screenItem.state = !isAll && snapshot.selectedScreenIDs.contains(screen.id) ? .on : .off
            submenu.addItem(screenItem)
        }
        item.submenu = submenu
        return item
    }

    @objc private func toggleVisibility() { actions.toggleVisibility() }
    @objc private func togglePlayback() { actions.togglePlayback() }
    @objc private func previousPage() { actions.previousPage() }
    @objc private func nextPage() { actions.nextPage() }
    @objc private func previousBook() { actions.previousBook() }
    @objc private func nextBook() { actions.nextBook() }
    @objc private func addBooks() { actions.addBooks() }
    @objc private func manageLibrary() { actions.manageLibrary() }
    @objc private func selectAllScreens() { actions.selectAllScreens() }
    @objc private func openSettings() { actions.openSettings() }
    @objc private func quit() { actions.quit() }

    @objc private func selectBook(_ sender: NSMenuItem) {
        actions.selectBook(sender.tag)
    }

    @objc private func setPageSize(_ sender: NSMenuItem) {
        actions.setPageSize(sender.tag)
    }

    @objc private func setInterval(_ sender: NSMenuItem) {
        guard let interval = sender.representedObject as? TimeInterval else { return }
        actions.setInterval(interval)
    }

    @objc private func toggleScreen(_ sender: NSMenuItem) {
        guard let id = sender.representedObject as? String else { return }
        actions.toggleScreen(id)
    }

    @objc private func toggleLaunchAtLogin(_ sender: NSMenuItem) {
        actions.setLaunchAtLogin(sender.state != .on)
    }
}
