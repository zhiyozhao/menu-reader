import AppKit
import KeyboardShortcuts
import SwiftUI

enum SettingsTab {
    case settings
    case library
}

@MainActor
final class SettingsWindow: NSObject, NSWindowDelegate {
    static let shared = SettingsWindow()

    private var window: NSWindow?
    private var tabViewController: NSTabViewController?

    private override init() {}

    static func makeTabViewController(store: ReaderStore) -> NSTabViewController {
        let tabVC = NSTabViewController()
        tabVC.tabStyle = .toolbar

        let settingsTab = NSHostingController(rootView: GeneralSettingsView(store: store))
        settingsTab.title = "设置"
        let settingsItem = NSTabViewItem(viewController: settingsTab)
        settingsItem.image = NSImage(systemSymbolName: "gear", accessibilityDescription: "设置")

        let libraryTab = NSHostingController(rootView: LibrarySettingsView(store: store))
        libraryTab.title = "书库"
        let libraryItem = NSTabViewItem(viewController: libraryTab)
        libraryItem.image = NSImage(systemSymbolName: "books.vertical", accessibilityDescription: "书库")

        tabVC.addTabViewItem(settingsItem)
        tabVC.addTabViewItem(libraryItem)
        return tabVC
    }

    static func makeWindow(store: ReaderStore) -> NSWindow {
        let tabVC = makeTabViewController(store: store)
        let newWindow = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 620, height: 640),
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: false
        )
        newWindow.title = "MenuReader"
        newWindow.contentViewController = tabVC
        newWindow.center()
        newWindow.isReleasedWhenClosed = false
        newWindow.toolbarStyle = .preference
        return newWindow
    }

    func show(store: ReaderStore, selecting tab: SettingsTab = .settings) {
        if window == nil {
            let newWindow = Self.makeWindow(store: store)
            newWindow.delegate = self
            window = newWindow
            tabViewController = newWindow.contentViewController as? NSTabViewController
        }

        tabViewController?.selectedTabViewItemIndex = tab == .library ? 1 : 0
        // LSUIElement apps need .accessory policy to reliably show windows.
        NSApp.setActivationPolicy(.accessory)
        window?.makeKeyAndOrderFront(nil)
        if #available(macOS 14.0, *) {
            NSApp.activate()
        } else {
            NSApp.activate(ignoringOtherApps: true)
        }
    }

    nonisolated func windowWillClose(_ notification: Notification) {
        Task { @MainActor in
            NSApp.setActivationPolicy(.prohibited)
        }
    }
}

struct GeneralSettingsView: View {
    @ObservedObject var store: ReaderStore

    var body: some View {
        Form {
            Section("启动") {
                Toggle("登录时打开", isOn: Binding(
                    get: { store.launchAtLogin },
                    set: { store.setLaunchAtLogin(enabled: $0) }
                ))
            }

            Section("阅读与显示") {
                PageSizePicker(store: store)
                IntervalPicker(store: store)
                if store.availableScreens.count > 1 {
                    ScreenSelectionPicker(store: store)
                }
            }

            Section {
                KeyboardShortcuts.Recorder("隐藏 / 显示阅读", name: .toggleVisibility)
                KeyboardShortcuts.Recorder("暂停 / 开始自动翻页", name: .togglePlayback)
                KeyboardShortcuts.Recorder("上一页", name: .previousPage)
                KeyboardShortcuts.Recorder("下一页", name: .nextPage)
                KeyboardShortcuts.Recorder("上一本书", name: .previousBook)
                KeyboardShortcuts.Recorder("下一本书", name: .nextBook)
            } header: {
                HStack(spacing: 6) {
                    Text("快捷键")
                    Text("全局").foregroundStyle(.secondary)
                }
            } footer: {
                Text("这些快捷键可在其他应用中直接使用；菜单会同步显示。")
            }
        }
        .formStyle(.grouped)
        .padding()
    }
}

struct LibrarySettingsView: View {
    @ObservedObject var store: ReaderStore

    var body: some View {
        VStack(spacing: 0) {
            Form {
                Section("全部书籍") {
                    if store.books.isEmpty {
                        Text("书库为空，添加一本 TXT 小说开始阅读")
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(Array(store.books.enumerated()), id: \.element.id) { index, book in
                            HStack(spacing: 10) {
                                Button {
                                    store.selectBook(at: index)
                                } label: {
                                    HStack(spacing: 10) {
                                        Image(systemName: index == store.currentBookIndex ? "checkmark.circle.fill" : "circle")
                                            .foregroundStyle(index == store.currentBookIndex ? Color.accentColor : Color.secondary.opacity(0.5))
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(book.name).lineLimit(1)
                                            Text("第 \(book.currentPage + 1) / \(max(book.totalPages, 1)) 页")
                                                .font(.caption)
                                                .foregroundStyle(.secondary)
                                            if index == store.currentBookIndex, let error = store.currentBookReadError {
                                                Text(error)
                                                    .font(.caption)
                                                    .foregroundStyle(.orange)
                                            }
                                        }
                                        Spacer()
                                    }
                                    .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)
                                .disabled(store.isHidden || !store.menuState.canSelectBook)

                                Button {
                                    store.removeBook(at: index)
                                } label: {
                                    Image(systemName: "trash")
                                }
                                .buttonStyle(.borderless)
                                .foregroundStyle(.secondary)
                                .help("只从书库移除，不删除原文件")
                            }
                        }
                    }
                }

                if store.isHidden, !store.books.isEmpty {
                    Section {
                        Text("先显示阅读，再切换书籍")
                            .foregroundStyle(.secondary)
                    }
                }

                Section {
                    Text("点击书名切换；删除只移除书库记录，不删除原 TXT 文件。阅读进度继续自动保存。")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }
            }
            .formStyle(.grouped)
            .padding()

            HStack {
                Text("支持多选 · UTF-8 / GB18030")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
                Button("添加书籍…") { store.addBooks() }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 14)
        }
    }
}

struct PageSizePicker: View {
    @ObservedObject var store: ReaderStore

    var body: some View {
        Picker("每页字数", selection: $store.pageSize) {
            ForEach(ReaderOptions.pageSizes, id: \.self) { size in
                Text("\(size) 字").tag(size)
            }
        }
    }
}

struct IntervalPicker: View {
    @ObservedObject var store: ReaderStore

    var body: some View {
        Picker("自动翻页间隔", selection: Binding(
            get: { store.pageInterval },
            set: { store.setInterval($0) }
        )) {
            ForEach(ReaderOptions.intervals, id: \.self) { interval in
                Text(String(format: "%.1f 秒", interval)).tag(interval)
            }
        }
    }
}

struct ScreenSelectionPicker: View {
    @ObservedObject var store: ReaderStore

    var body: some View {
        HStack {
            Text("显示屏幕")
            Spacer()
            Menu {
                Button {
                    store.selectAllScreens()
                } label: {
                    selectionLabel("所有屏幕", selected: ScreenSelectionLogic.isAllScreensSelected(store.selectedScreenIDs))
                }
                Divider()
                ForEach(store.availableScreens, id: \.id) { screen in
                    Button {
                        store.toggleScreen(screen.id)
                    } label: {
                        selectionLabel(
                            screen.name,
                            selected: !ScreenSelectionLogic.isAllScreensSelected(store.selectedScreenIDs)
                                && store.selectedScreenIDs.contains(screen.id)
                        )
                    }
                }
            } label: {
                Text(store.screenSelectionSummary)
            }
        }
    }

    private func selectionLabel(_ title: String, selected: Bool) -> some View {
        HStack {
            Text(title)
            if selected { Image(systemName: "checkmark") }
        }
    }
}
