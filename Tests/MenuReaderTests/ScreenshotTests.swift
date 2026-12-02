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

        let text = "雨还在下，陈守一站在旧站台的雨棚下。"
        try render(
            MenuBarPreview(text: text, safeAreaTop: 0, appearanceName: .aqua),
            size: MenuBarPreview.size,
            to: output.appendingPathComponent("01-menu-bar-center@2x.png")
        )
        try render(
            MenuBarPreview(text: text, safeAreaTop: 32, appearanceName: .darkAqua),
            size: MenuBarPreview.size,
            to: output.appendingPathComponent("02-notch@2x.png")
        )
        try render(
            MenuBarPreview(text: ReaderConstants.readErrorMessage, safeAreaTop: 0, appearanceName: .aqua),
            size: MenuBarPreview.size,
            to: output.appendingPathComponent("03-read-error@2x.png")
        )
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

/// Synthetic system chrome surrounds the actual product text view. No app,
/// status item, panel or system menu is opened on the user's desktop.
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
