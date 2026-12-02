import AppKit
import SwiftUI
import XCTest
@testable import MenuReader
@testable import MenuReaderCore

@MainActor
final class ScreenshotTests: XCTestCase {
  func testRenderReviewScreenshotsOffscreen() throws {
    guard let outputPath = ProcessInfo.processInfo.environment["MENUREADER_SCREENSHOT_DIR"] else {
      throw XCTSkip("Set MENUREADER_SCREENSHOT_DIR to render review screenshots")
    }
    let output = URL(fileURLWithPath: outputPath, isDirectory: true)
    try FileManager.default.createDirectory(at: output, withIntermediateDirectories: true)
    LocalizationEnvironment.resourceBundle = .module
    defer { LocalizationEnvironment.resourceBundle = .main }

    let language = ProcessInfo.processInfo.environment["MENUREADER_SCREENSHOT_LANGUAGE"] ?? "en"
    if language == "zh-Hans" {
      try renderChineseScreenshots(output: output)
    } else {
      try renderEnglishScreenshots(output: output)
    }
  }

  private func renderEnglishScreenshots(output: URL) throws {
    try withLanguage("en") {
      let menu = MainMenuBuilder().buildMenu(snapshot: .screenshotSample)
      let view = MenuOffscreenView(menu: menu)
      try render(
        view, size: view.requiredSize, to: output.appendingPathComponent("01-menu-en@2x.png"))
      try render(
        GeneralSettingsView(store: makeScreenshotStore()),
        size: CGSize(width: 640, height: 650),
        to: output.appendingPathComponent("03-settings-en@2x.png")
      )
      try render(
        LibrarySettingsView(store: makeScreenshotStore()),
        size: CGSize(width: 640, height: 500),
        to: output.appendingPathComponent("04-library-en@2x.png")
      )
    }
  }

  private func renderChineseScreenshots(output: URL) throws {
    try withLanguage("zh-Hans") {
      let menu = MainMenuBuilder().buildMenu(snapshot: .screenshotSample)
      let view = MenuOffscreenView(menu: menu)
      try render(
        view, size: view.requiredSize, to: output.appendingPathComponent("02-menu-zh@2x.png"))
      try render(
        GeneralSettingsView(store: makeScreenshotStore()),
        size: CGSize(width: 640, height: 650),
        to: output.appendingPathComponent("05-settings-zh@2x.png")
      )
      try render(
        LibrarySettingsView(store: makeScreenshotStore()),
        size: CGSize(width: 640, height: 500),
        to: output.appendingPathComponent("06-library-zh@2x.png")
      )
      try render(
        LibrarySettingsView(store: makeEmptyScreenshotStore()),
        size: CGSize(width: 640, height: 500),
        to: output.appendingPathComponent("10-empty-library-zh@2x.png")
      )

      let text = "雨还在下，陈守一站在旧站台的雨棚下。"
      try render(
        MenuBarPreview(text: text, safeAreaTop: 0, appearanceName: .aqua),
        size: MenuBarPreview.size,
        to: output.appendingPathComponent("07-menu-bar-center@2x.png")
      )
      try render(
        MenuBarPreview(text: text, safeAreaTop: 32, appearanceName: .darkAqua),
        size: MenuBarPreview.size,
        to: output.appendingPathComponent("08-notch-below@2x.png")
      )
      try render(
        MenuBarPreview(text: L10n.readError(), safeAreaTop: 0, appearanceName: .aqua),
        size: MenuBarPreview.size,
        to: output.appendingPathComponent("09-read-error@2x.png")
      )
    }
  }

  private func withLanguage(_ language: String, perform: () throws -> Void) throws {
    let key = "AppleLanguages"
    let previous = UserDefaults.standard.object(forKey: key)
    UserDefaults.standard.set([language], forKey: key)
    defer {
      if let previous {
        UserDefaults.standard.set(previous, forKey: key)
      } else {
        UserDefaults.standard.removeObject(forKey: key)
      }
    }
    try perform()
  }

  private func makeScreenshotStore() -> ReaderStore {
    let suite = "MenuReaderTests.Screenshots.\(UUID().uuidString)"
    let defaults = UserDefaults(suiteName: suite)!
    defaults.set(true, forKey: UserDefaultsKey.launchAtLogin)
    let books = MainMenuSnapshot.screenshotSample.books
    let text = String(repeating: "Synthetic reading page. 雨还在下。", count: 80)
    return ReaderStore(
      defaults: defaults,
      screenProvider: { MainMenuSnapshot.screenshotSample.screens },
      windowController: nil,
      textLoader: { _ in text },
      libraryLoader: { _ in ReaderLibrary(books: books, currentBookIndex: 0) }
    )
  }

  private func makeEmptyScreenshotStore() -> ReaderStore {
    let suite = "MenuReaderTests.EmptyScreenshots.\(UUID().uuidString)"
    let defaults = UserDefaults(suiteName: suite)!
    return ReaderStore(
      defaults: defaults,
      screenProvider: { MainMenuSnapshot.screenshotSample.screens },
      windowController: nil,
      textLoader: { _ in "" },
      libraryLoader: { _ in ReaderLibrary(books: [], currentBookIndex: 0) }
    )
  }

  private func render<V: View>(_ view: V, size: CGSize, to url: URL) throws {
    let hosting = NSHostingView(
      rootView: AnyView(
        view.frame(width: size.width, height: size.height)
      ))
    let container = NSView(frame: CGRect(origin: .zero, size: size))
    container.wantsLayer = true
    container.layer?.backgroundColor = NSColor.windowBackgroundColor.cgColor
    hosting.frame = container.bounds
    container.addSubview(hosting)
    container.layoutSubtreeIfNeeded()
    try render(container, size: size, to: url)
  }

  private func render(_ view: NSView, size: CGSize, to url: URL) throws {
    view.frame = CGRect(origin: .zero, size: size)
    view.layoutSubtreeIfNeeded()
    let scale = 2
    guard
      let context = CGContext(
        data: nil,
        width: Int(size.width) * scale,
        height: Int(size.height) * scale,
        bitsPerComponent: 8,
        bytesPerRow: 0,
        space: CGColorSpaceCreateDeviceRGB(),
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
      )
    else {
      XCTFail("Could not create offscreen graphics context")
      return
    }
    context.scaleBy(x: CGFloat(scale), y: CGFloat(scale))
    let graphics = NSGraphicsContext(cgContext: context, flipped: false)
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = graphics
    view.displayIgnoringOpacity(view.bounds, in: graphics)
    graphics.flushGraphics()
    NSGraphicsContext.restoreGraphicsState()

    guard let image = context.makeImage() else {
      XCTFail("Could not create offscreen image")
      return
    }
    let bitmap = NSBitmapImageRep(cgImage: image)
    guard let data = bitmap.representation(using: .png, properties: [:]) else {
      XCTFail("Could not encode PNG")
      return
    }
    try data.write(to: url)
  }
}

private extension MainMenuSnapshot {
  static var screenshotSample: MainMenuSnapshot {
    let books = [
      Book(name: "The Longest Ride.txt", path: "/tmp/menu-one.txt", currentPage: 2, totalPages: 10),
      Book(name: "夜航西飞.txt", path: "/tmp/menu-two.txt", currentPage: 0, totalPages: 8),
      Book(
        name: "The Little Prince.txt", path: "/tmp/menu-three.txt", currentPage: 0, totalPages: 12),
    ]
    return MainMenuSnapshot(
      state: MenuState(
        hasBooks: true,
        hasPages: true,
        isHidden: false,
        isPlaying: true,
        currentPage: 2,
        totalPages: 10,
        bookCount: books.count
      ),
      books: books,
      currentBookIndex: 0,
      currentBookReadError: nil,
      pageSize: 20,
      pageInterval: 1.0,
      screens: [
        DisplayScreen(id: "main", name: L10n.mainDisplay(), isMain: true),
        DisplayScreen(id: "external", name: "External Display", isMain: false),
      ],
      selectedScreenIDs: ["main"],
      launchAtLogin: true,
      shortcuts: MenuShortcut.defaults
    )
  }
}

/// Draws the actual NSMenu hierarchy without opening a tracking menu on the desktop.
private final class MenuOffscreenView: NSView {
  private let menuModel: NSMenu
  private let rowHeight: CGFloat = 34
  private let separatorHeight: CGFloat = 11
  private let verticalPadding: CGFloat = 12
  private let menuWidth: CGFloat = 440

  init(menu: NSMenu) {
    self.menuModel = menu
    super.init(frame: .zero)
  }

  @available(*, unavailable)
  required init?(coder: NSCoder) {
    fatalError("init(coder:) has not been implemented")
  }

  var requiredSize: CGSize {
    let rows = menuModel.items.reduce(CGFloat.zero) { result, item in
      result + (item.isSeparatorItem ? separatorHeight : rowHeight)
    }
    return CGSize(width: menuWidth, height: rows + verticalPadding * 2)
  }

  override func draw(_ dirtyRect: NSRect) {
    super.draw(dirtyRect)
    NSColor(calibratedWhite: 0.82, alpha: 1).setFill()
    bounds.fill()
    let panelRect = bounds.insetBy(dx: 8, dy: 8)
    let panel = NSBezierPath(roundedRect: panelRect, xRadius: 10, yRadius: 10)
    NSColor.windowBackgroundColor.setFill()
    panel.fill()
    NSColor.separatorColor.setStroke()
    panel.lineWidth = 1
    panel.stroke()

    var y = bounds.height - verticalPadding - 8
    for item in menuModel.items {
      if item.isSeparatorItem {
        y -= separatorHeight
        let line = NSBezierPath()
        line.move(to: NSPoint(x: 22, y: y + separatorHeight / 2))
        line.line(to: NSPoint(x: bounds.width - 22, y: y + separatorHeight / 2))
        NSColor.separatorColor.setStroke()
        line.stroke()
        continue
      }

      y -= rowHeight
      let color: NSColor = item.isEnabled ? .labelColor : .tertiaryLabelColor
      let attributes: [NSAttributedString.Key: Any] = [
        .font: NSFont.systemFont(ofSize: 15),
        .foregroundColor: color,
      ]
      if item.state == .on {
        "✓".draw(at: NSPoint(x: 26, y: y + 8), withAttributes: attributes)
      }
      item.title.draw(at: NSPoint(x: 48, y: y + 8), withAttributes: attributes)

      if item.submenu != nil {
        "›".draw(at: NSPoint(x: bounds.width - 32, y: y + 7), withAttributes: attributes)
      } else if !item.keyEquivalent.isEmpty {
        let shortcut = shortcutText(for: item)
        let textSize = shortcut.size(withAttributes: attributes)
        shortcut.draw(
          at: NSPoint(x: bounds.width - 28 - textSize.width, y: y + 8),
          withAttributes: attributes
        )
      }
    }
  }

  private func shortcutText(for item: NSMenuItem) -> String {
    var result = ""
    if item.keyEquivalentModifierMask.contains(.control) { result += "⌃" }
    if item.keyEquivalentModifierMask.contains(.option) { result += "⌥" }
    if item.keyEquivalentModifierMask.contains(.shift) { result += "⇧" }
    if item.keyEquivalentModifierMask.contains(.command) { result += "⌘" }
    return result + item.keyEquivalent.uppercased()
  }
}

/// Synthetic system chrome surrounds the actual product text view.
private struct MenuBarPreview: View {
  static let size = CGSize(width: 720, height: 180)

  let text: String
  let safeAreaTop: CGFloat
  let appearanceName: NSAppearance.Name

  private var isDark: Bool { safeAreaTop > 0 }
  private var textColor: Color {
    Color(MenuBarTextAppearance.textColor(for: NSAppearance(named: appearanceName)))
  }

  var body: some View {
    ZStack(alignment: .top) {
      isDark ? Color(white: 0.12) : Color(white: 0.82)

      VStack(spacing: 0) {
        HStack {
          Text("Pages    文件    编辑    显示")
          Spacer()
          Text("100%    周一 10:28")
        }
        .font(.system(size: 12))
        .foregroundColor(textColor)
        .padding(.horizontal, 18)
        .frame(height: ReaderConstants.menuBarHeight)
        .background(isDark ? Color(white: 0.16) : Color(white: 0.96))
        Spacer()
      }

      VStack(spacing: 0) {
        if safeAreaTop > 0 {
          Spacer().frame(height: safeAreaTop)
        }
        CenterTextView(
          text: text,
          width: CenterDisplayWindow.widthForPageSize(20),
          foregroundColor: textColor
        )
        Spacer()
      }

      if safeAreaTop > 0 {
        VStack {
          RoundedRectangle(cornerRadius: 12, style: .continuous)
            .fill(.black)
            .frame(width: 190, height: safeAreaTop)
          Spacer()
        }
      }
    }
    .frame(width: Self.size.width, height: Self.size.height)
    .environment(\.colorScheme, isDark ? .dark : .light)
  }
}
