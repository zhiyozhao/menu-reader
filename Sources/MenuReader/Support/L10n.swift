import Foundation

struct LocalizedText {
  let identifier: String
  let key: String
  let defaultValue: String

  init(
    _ identifier: String,
    key: String,
    defaultValue: String
  ) {
    self.identifier = identifier
    self.key = key
    self.defaultValue = defaultValue
  }

  func callAsFunction(bundle: Bundle = LocalizationEnvironment.resourceBundle) -> String {
    let localizedBundle = LocalizationResolver(bundle: bundle).localizedBundle()
    return NSLocalizedString(key, bundle: localizedBundle, value: defaultValue, comment: "")
  }
}

enum L10n {
  static let hide = LocalizedText("menu.hide", key: "menu.hide", defaultValue: "Hide")
  static let show = LocalizedText("menu.show", key: "menu.show", defaultValue: "Show")
  static let autoPage = LocalizedText(
    "menu.autoPage", key: "menu.autoPage", defaultValue: "Auto-Page")
  static let previous = LocalizedText(
    "menu.previous", key: "menu.previous", defaultValue: "Previous")
  static let next = LocalizedText("menu.next", key: "menu.next", defaultValue: "Next")
  static let previousBook = LocalizedText(
    "menu.previousBook", key: "menu.previousBook", defaultValue: "Previous")
  static let nextBook = LocalizedText("menu.nextBook", key: "menu.nextBook", defaultValue: "Next")
  static let library = LocalizedText("menu.library", key: "menu.library", defaultValue: "Library")
  static let add = LocalizedText("menu.add", key: "menu.add", defaultValue: "Add…")
  static let manage = LocalizedText("menu.manage", key: "menu.manage", defaultValue: "Manage…")
  static let pageSize = LocalizedText(
    "menu.pageSize", key: "menu.pageSize", defaultValue: "Page Size")
  static let pageInterval = LocalizedText(
    "menu.pageInterval", key: "menu.pageInterval", defaultValue: "Page Interval")
  static let screens = LocalizedText("menu.screens", key: "menu.screens", defaultValue: "Screens")
  static let allScreens = LocalizedText(
    "menu.allScreens", key: "menu.allScreens", defaultValue: "All Displays")
  static let mainDisplay = LocalizedText(
    "screen.main", key: "screen.main", defaultValue: "Main Display")
  static let openAtLogin = LocalizedText(
    "menu.openAtLogin", key: "menu.openAtLogin", defaultValue: "Open at Login")
  static let settings = LocalizedText(
    "menu.settings", key: "menu.settings", defaultValue: "Settings…")
  static let quit = LocalizedText("menu.quit", key: "menu.quit", defaultValue: "Quit")
  static let noBooks = LocalizedText("menu.noBooks", key: "menu.noBooks", defaultValue: "No Books")
  static let noBooksStatus = LocalizedText(
    "status.noBooks",
    key: "status.noBooks",
    defaultValue: "MenuReader, no books added"
  )

  static let settingsTab = LocalizedText(
    "settings.tab", key: "settings.tab", defaultValue: "Settings")
  static let libraryTab = LocalizedText(
    "settings.library", key: "settings.library", defaultValue: "Library")
  static let startup = LocalizedText(
    "settings.startup", key: "settings.startup", defaultValue: "Startup")
  static let readingAndDisplay = LocalizedText(
    "settings.readingAndDisplay",
    key: "settings.readingAndDisplay",
    defaultValue: "Reading & Display"
  )
  static let globalShortcuts = LocalizedText(
    "settings.globalShortcuts",
    key: "settings.globalShortcuts",
    defaultValue: "Global Shortcuts"
  )
  static let shortcutHelp = LocalizedText(
    "settings.shortcutHelp",
    key: "settings.shortcutHelp",
    defaultValue: "These shortcuts work in other apps and appear in the menu."
  )
  static let hideShowReading = LocalizedText(
    "settings.hideShowReading",
    key: "settings.hideShowReading",
    defaultValue: "Hide / Show"
  )

  static let allBooks = LocalizedText(
    "library.allBooks", key: "library.allBooks", defaultValue: "All Books")
  static let emptyLibrary = LocalizedText(
    "library.empty",
    key: "library.empty",
    defaultValue: "Your library is empty. Add a TXT novel to begin."
  )
  static let hiddenBookSwitchHint = LocalizedText(
    "library.hiddenBookSwitchHint",
    key: "library.hiddenBookSwitchHint",
    defaultValue: "Show the reader before switching books."
  )
  static let libraryHelp = LocalizedText(
    "library.help",
    key: "library.help",
    defaultValue:
      "Select a book to switch. Deleting removes only its library entry, not the TXT file. Reading progress is saved automatically."
  )
  static let supportedFormats = LocalizedText(
    "library.supportedFormats",
    key: "library.supportedFormats",
    defaultValue: "Multiple selection · UTF-8 / GB18030"
  )
  static let removeBookHelp = LocalizedText(
    "library.removeBookHelp",
    key: "library.removeBookHelp",
    defaultValue: "Remove from library without deleting the file"
  )
  static let readError = LocalizedText(
    "reader.readError",
    key: "reader.readError",
    defaultValue: "Can’t read this book. Was it moved or deleted?"
  )

  static let pageProgress = LocalizedText(
    "library.pageProgress", key: "library.pageProgress", defaultValue: "Page %lld / %lld")
  static let pageSizeValue = LocalizedText(
    "value.pageSize", key: "value.pageSize", defaultValue: "%lld")
  static let intervalValue = LocalizedText(
    "value.interval", key: "value.interval", defaultValue: "%.1f s")
  static let screenCountValue = LocalizedText(
    "value.screenCount", key: "value.screenCount", defaultValue: "%lld Screens")

  static let all: [LocalizedText] = [
    hide, show, autoPage, previous, next, previousBook, nextBook, library, add, manage, pageSize,
    pageInterval, screens, allScreens, mainDisplay, openAtLogin, settings, quit,
    noBooks, noBooksStatus, settingsTab, libraryTab, startup, readingAndDisplay,
    globalShortcuts, shortcutHelp, hideShowReading, allBooks, emptyLibrary,
    hiddenBookSwitchHint, libraryHelp, supportedFormats, removeBookHelp, readError,
    pageProgress, pageSizeValue, intervalValue, screenCountValue,
  ]

  static func pageProgress(current: Int, total: Int) -> String {
    String(format: pageProgress(), current, total)
  }

  static func pageSizeValue(_ value: Int) -> String {
    String(format: pageSizeValue(), value)
  }

  static func intervalValue(_ value: TimeInterval) -> String {
    String(format: intervalValue(), value)
  }

  static func screenCountValue(_ value: Int) -> String {
    String(format: screenCountValue(), value)
  }
}
