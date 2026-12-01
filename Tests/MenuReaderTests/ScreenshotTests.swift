import AppKit
import SwiftUI
import XCTest
@testable import MenuReader

@MainActor
final class ScreenshotTests: XCTestCase {
    func testRenderReviewScreenshotsOffscreen() throws {
        guard let outputPath = ProcessInfo.processInfo.environment["MENUREADER_SCREENSHOT_DIR"] else {
            throw XCTSkip("Set MENUREADER_SCREENSHOT_DIR to render review screenshots")
        }
        let output = URL(fileURLWithPath: outputPath, isDirectory: true)
        try FileManager.default.createDirectory(at: output, withIntermediateDirectories: true)

        let menu = MainMenuBuilder().buildMenu(snapshot: .screenshotSample)
        let menuView = MenuOffscreenView(menu: menu)
        try render(menuView, size: menuView.requiredSize, to: output.appendingPathComponent("01-menu@2x.png"))

        let store = makeScreenshotStore()
        try render(
            GeneralSettingsView(store: store),
            size: CGSize(width: 640, height: 650),
            to: output.appendingPathComponent("02-settings@2x.png")
        )
        try render(
            LibrarySettingsView(store: store),
            size: CGSize(width: 640, height: 500),
            to: output.appendingPathComponent("03-library@2x.png")
        )

        let floatingWidth = CenterDisplayWindow.widthForPageSize(20)
        let text = "雨还在下，陈守一站在旧站台的雨棚下。"
        try render(
            floatingPreview(text: text, width: floatingWidth, hovering: false),
            size: CGSize(width: 420, height: 130),
            to: output.appendingPathComponent("04-reader@2x.png")
        )
        try render(
            floatingPreview(text: text, width: floatingWidth, hovering: true),
            size: CGSize(width: 420, height: 130),
            to: output.appendingPathComponent("05-reader-hover@2x.png")
        )
        try render(
            floatingPreview(text: ReaderConstants.readErrorMessage, width: floatingWidth, hovering: false),
            size: CGSize(width: 420, height: 130),
            to: output.appendingPathComponent("06-read-error@2x.png")
        )
    }

    private func makeScreenshotStore() -> ReaderStore {
        let suite = "MenuReaderTests.Screenshots.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defaults.set(true, forKey: UserDefaultsKey.launchAtLogin)
        let books = MainMenuSnapshot.screenshotSample.books
        let text = String(repeating: "雨还在下，陈守一站在旧站台的雨棚下。", count: 80)
        return ReaderStore(
            defaults: defaults,
            screenProvider: { MainMenuSnapshot.screenshotSample.screens },
            windowController: nil,
            textLoader: { _ in text },
            libraryLoader: { _ in ReaderLibrary(books: books, currentBookIndex: 0) }
        )
    }

    private func floatingPreview(text: String, width: CGFloat, hovering: Bool) -> some View {
        ZStack {
            Color(NSColor.windowBackgroundColor)
            CenterTextView(text: text, width: width, initiallyHoveringHideZone: hovering)
        }
        .frame(width: 420, height: 130)
    }

    private func render<V: View>(_ view: V, size: CGSize, to url: URL) throws {
        let hosting = NSHostingView(rootView: AnyView(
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
        guard let context = CGContext(
            data: nil,
            width: Int(size.width) * scale,
            height: Int(size.height) * scale,
            bitsPerComponent: 8,
            bytesPerRow: 0,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else {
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
            Book(name: "长安的荔枝.txt", path: "/tmp/menu-one.txt", currentPage: 2, totalPages: 10),
            Book(name: "银河系边缘的小失常.txt", path: "/tmp/menu-two.txt", currentPage: 0, totalPages: 8),
            Book(name: "夜航西飞.txt", path: "/tmp/menu-three.txt", currentPage: 0, totalPages: 12),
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
                DisplayScreen(id: "main", name: "主显示器", isMain: true),
                DisplayScreen(id: "external", name: "外接显示器", isMain: false),
            ],
            selectedScreenIDs: ["main"],
            launchAtLogin: true,
            shortcuts: MenuShortcut.defaults
        )
    }
}

/// Draws the actual NSMenu hierarchy without opening a tracking menu on the user's desktop.
private final class MenuOffscreenView: NSView {
    private let menuModel: NSMenu
    private let rowHeight: CGFloat = 34
    private let separatorHeight: CGFloat = 11
    private let verticalPadding: CGFloat = 12
    private let menuWidth: CGFloat = 480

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
