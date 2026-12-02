import AppKit
import KeyboardShortcuts
import MenuReaderCore
import SwiftUI

enum SettingsTab {
  case settings
  case library
}

@MainActor
protocol ApplicationActivating: AnyObject {
  func setActivationPolicy(_ policy: NSApplication.ActivationPolicy) -> Bool
  func activate(ignoringOtherApps flag: Bool)
}

extension NSApplication: ApplicationActivating {}

@MainActor
protocol SettingsWindowPresenting: AnyObject {
  var title: String { get set }
  var contentViewController: NSViewController? { get set }
  var toolbarStyle: NSWindow.ToolbarStyle { get set }
  var isReleasedWhenClosed: Bool { get set }
  var level: NSWindow.Level { get set }
  var collectionBehavior: NSWindow.CollectionBehavior { get set }

  func center()
  func makeKeyAndOrderFront(_ sender: Any?)
}

extension NSWindow: SettingsWindowPresenting {}

@MainActor
final class SettingsWindowController {
  private let activator: ApplicationActivating
  private let windowFactory: () -> SettingsWindowPresenting
  private var window: SettingsWindowPresenting?
  private var tabViewController: NSTabViewController?

  convenience init() {
    self.init(
      activator: NSApplication.shared,
      windowFactory: {
        NSWindow(
          contentRect: NSRect(x: 0, y: 0, width: 620, height: 640),
          styleMask: [.titled, .closable],
          backing: .buffered,
          defer: false
        )
      }
    )
  }

  init(
    activator: ApplicationActivating,
    windowFactory: @escaping () -> SettingsWindowPresenting
  ) {
    self.activator = activator
    self.windowFactory = windowFactory
  }

  static func makeTabViewController(store: ReaderStore) -> NSTabViewController {
    let tabViewController = NSTabViewController()
    tabViewController.tabStyle = .toolbar

    let settingsTab = NSHostingController(rootView: GeneralSettingsView(store: store))
    settingsTab.title = L10n.settingsTab()
    let settingsItem = NSTabViewItem(viewController: settingsTab)
    settingsItem.image = NSImage(
      systemSymbolName: "gear",
      accessibilityDescription: L10n.settingsTab()
    )

    let libraryTab = NSHostingController(rootView: LibrarySettingsView(store: store))
    libraryTab.title = L10n.libraryTab()
    let libraryItem = NSTabViewItem(viewController: libraryTab)
    libraryItem.image = NSImage(
      systemSymbolName: "books.vertical",
      accessibilityDescription: L10n.libraryTab()
    )

    tabViewController.addTabViewItem(settingsItem)
    tabViewController.addTabViewItem(libraryItem)
    return tabViewController
  }

  func show(store: ReaderStore, selecting tab: SettingsTab = .settings) {
    if window == nil {
      let newWindow = windowFactory()
      let tabs = Self.makeTabViewController(store: store)
      newWindow.title = "MenuReader"
      newWindow.contentViewController = tabs
      newWindow.center()
      newWindow.isReleasedWhenClosed = false
      newWindow.toolbarStyle = .preference
      newWindow.level = .normal
      newWindow.collectionBehavior = [.moveToActiveSpace]
      window = newWindow
      tabViewController = tabs
    }

    tabViewController?.selectedTabViewItemIndex = tab == .library ? 1 : 0
    _ = activator.setActivationPolicy(.accessory)
    window?.makeKeyAndOrderFront(nil)
    activator.activate(ignoringOtherApps: true)
  }
}

struct GeneralSettingsView: View {
  @ObservedObject var store: ReaderStore

  var body: some View {
    Form {
      Section(L10n.startup()) {
        Toggle(
          L10n.openAtLogin(),
          isOn: Binding(
            get: { store.launchAtLogin },
            set: { store.setLaunchAtLogin(enabled: $0) }
          ))
      }

      Section(L10n.readingAndDisplay()) {
        PageSizePicker(store: store)
        IntervalPicker(store: store)
        if store.availableScreens.count > 1 {
          ScreenSelectionPicker(store: store)
        }
      }

      Section {
        KeyboardShortcuts.Recorder(L10n.hideShowReading(), name: .toggleVisibility)
        KeyboardShortcuts.Recorder(L10n.autoPage(), name: .togglePlayback)
        KeyboardShortcuts.Recorder(L10n.previous(), name: .previousPage)
        KeyboardShortcuts.Recorder(L10n.next(), name: .nextPage)
        KeyboardShortcuts.Recorder(L10n.previousBook(), name: .previousBook)
        KeyboardShortcuts.Recorder(L10n.nextBook(), name: .nextBook)
      } header: {
        Text(L10n.globalShortcuts())
      } footer: {
        Text(L10n.shortcutHelp())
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
        Section(L10n.allBooks()) {
          if store.books.isEmpty {
            Text(L10n.emptyLibrary())
              .foregroundStyle(.secondary)
          } else {
            ForEach(Array(store.books.enumerated()), id: \.element.id) { index, book in
              HStack(spacing: 10) {
                Button {
                  store.selectBook(at: index)
                } label: {
                  HStack(spacing: 10) {
                    Image(
                      systemName: index == store.currentBookIndex
                        ? "checkmark.circle.fill" : "circle"
                    )
                    .foregroundStyle(
                      index == store.currentBookIndex
                        ? Color.accentColor : Color.secondary.opacity(0.5)
                    )
                    VStack(alignment: .leading, spacing: 2) {
                      Text(book.name).lineLimit(1)
                      Text(
                        L10n.pageProgress(
                          current: book.currentPage + 1,
                          total: max(book.totalPages, 1)
                        )
                      )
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
                .help(L10n.removeBookHelp())
              }
            }
          }
        }

        if store.isHidden, !store.books.isEmpty {
          Section {
            Text(L10n.hiddenBookSwitchHint())
              .foregroundStyle(.secondary)
          }
        }

        Section {
          Text(L10n.libraryHelp())
            .font(.callout)
            .foregroundStyle(.secondary)
        }
      }
      .formStyle(.grouped)
      .padding()

      HStack {
        Text(L10n.supportedFormats())
          .font(.caption)
          .foregroundStyle(.secondary)
        Spacer()
        Button(L10n.add()) { store.addBooks() }
      }
      .padding(.horizontal, 20)
      .padding(.bottom, 14)
    }
  }
}

struct PageSizePicker: View {
  @ObservedObject var store: ReaderStore

  var body: some View {
    Picker(L10n.pageSize(), selection: $store.pageSize) {
      ForEach(ReaderOptions.pageSizes, id: \.self) { size in
        Text(L10n.pageSizeValue(size)).tag(size)
      }
    }
  }
}

struct IntervalPicker: View {
  @ObservedObject var store: ReaderStore

  var body: some View {
    Picker(
      L10n.pageInterval(),
      selection: Binding(
        get: { store.pageInterval },
        set: { store.setInterval($0) }
      )
    ) {
      ForEach(ReaderOptions.intervals, id: \.self) { interval in
        Text(L10n.intervalValue(interval)).tag(interval)
      }
    }
  }
}

struct ScreenSelectionPicker: View {
  @ObservedObject var store: ReaderStore

  var body: some View {
    HStack {
      Text(L10n.screens())
      Spacer()
      Menu {
        Button {
          store.selectAllScreens()
        } label: {
          selectionLabel(
            L10n.allScreens(),
            selected: ScreenSelectionLogic.isAllScreensSelected(store.selectedScreenIDs)
          )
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
