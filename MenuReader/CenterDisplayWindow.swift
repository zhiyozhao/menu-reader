import AppKit
import CoreGraphics
import SwiftUI

@MainActor
protocol ReaderWindowControlling: AnyObject {
    func show(text: String)
    func hide()
    func updateWidth(forPageSize pageSize: Int)
    func updateScreens(_ screenIDs: Set<String>)
}

@MainActor
final class CenterDisplayWindow: ReaderWindowControlling {
    static let shared = CenterDisplayWindow()

    private var windows: [String: NSPanel] = [:]
    private var hostingViews: [String: NSHostingView<CenterTextView>] = [:]
    private var screenObserver: Any?
    private var activeSpaceObserver: Any?
    private var windowWidth = CenterDisplayWindow.widthForPageSize(ReaderConstants.defaultPageSize)
    private var selectedScreenIDs: Set<String> = []
    private var currentText = ""
    private var isVisible = false
    private var menuBarAppearance: NSAppearance?

    var onHide: (() -> Void)?
    var onRightClick: ((NSView) -> Void)?
    var onPageTurn: ((PageTurnDirection) -> Void)?

    private init() {
        setupObservers()
    }

    static func widthForPageSize(_ pageSize: Int) -> CGFloat {
        let charWidth = NSFont.systemFontSize(for: .regular)
        return CGFloat(pageSize) * charWidth + ReaderConstants.windowPadding
    }

    func show(text: String) {
        currentText = text
        isVisible = true
        let screens = targetScreens()

        for screen in screens {
            guard let uuid = screen.displayUUID else { continue }
            if windows[uuid] == nil {
                createWindow(for: screen, uuid: uuid)
            }
            hostingViews[uuid]?.rootView = CenterTextView(text: text, width: windowWidth)
            windows[uuid]?.orderFrontRegardless()
        }

        let activeUUIDs = Set(screens.compactMap { $0.displayUUID })
        for uuid in windows.keys where !activeUUIDs.contains(uuid) {
            windows[uuid]?.orderOut(nil)
            windows[uuid]?.close()
            windows.removeValue(forKey: uuid)
            hostingViews.removeValue(forKey: uuid)
        }
        repositionAll()
    }

    func hide() {
        isVisible = false
        for panel in windows.values {
            panel.orderOut(nil)
            (panel as? ClickablePanel)?.resetScrollGesture()
        }
    }

    func updateWidth(forPageSize pageSize: Int) {
        windowWidth = Self.widthForPageSize(pageSize)
        for (uuid, hostingView) in hostingViews {
            hostingView.rootView = CenterTextView(text: currentText, width: windowWidth)
            guard let window = windows[uuid] else { continue }
            window.setFrame(
                NSRect(origin: window.frame.origin, size: NSSize(width: windowWidth, height: ReaderConstants.floatingWindowHeight)),
                display: true
            )
        }
        repositionAll()
    }

    func updateScreens(_ screenIDs: Set<String>) {
        selectedScreenIDs = screenIDs
        guard isVisible else { return }
        show(text: currentText)
    }

    func updateMenuBarAppearance(_ appearance: NSAppearance?) {
        menuBarAppearance = appearance
        for panel in windows.values {
            panel.appearance = appearance
        }
    }

    private func targetScreens() -> [NSScreen] {
        let descriptors = NSScreen.menuReaderScreens
        let targetIDs = ScreenSelectionLogic.targetScreenIDs(selectedScreenIDs, screens: descriptors)
        return NSScreen.screens.filter { screen in
            guard let id = screen.displayUUID else { return false }
            return targetIDs.contains(id)
        }
    }

    private func createWindow(for screen: NSScreen, uuid: String) {
        let panel = ClickablePanel(
            contentRect: NSRect(x: 0, y: 0, width: windowWidth, height: ReaderConstants.floatingWindowHeight),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        panel.level = .statusBar
        panel.backgroundColor = .clear
        panel.isOpaque = false
        panel.hasShadow = false
        panel.ignoresMouseEvents = false
        panel.acceptsMouseMovedEvents = true
        panel.collectionBehavior = [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary]
        panel.isMovableByWindowBackground = false
        panel.appearance = menuBarAppearance
        panel.onHide = { [weak self] in self?.onHide?() }
        panel.onRightClick = { [weak self] view in self?.onRightClick?(view) }
        panel.onPageTurn = { [weak self] direction in self?.onPageTurn?(direction) }

        let hostingView = NSHostingView(rootView: CenterTextView(text: currentText, width: windowWidth))
        panel.contentView = hostingView
        windows[uuid] = panel
        hostingViews[uuid] = hostingView
        positionWindow(panel, on: screen)
    }

    private func positionWindow(_ window: NSPanel, on screen: NSScreen) {
        let safeAreaTop = screen.frame.maxY - screen.safeAreaInsets.top
        let unobscuredTop = min(screen.visibleFrame.maxY, safeAreaTop)
        let top = unobscuredTop - ReaderConstants.floatingTopSafeAreaSpacing
        let x = screen.frame.midX - windowWidth / 2
        let y = top - ReaderConstants.floatingWindowHeight
        window.setFrame(
            NSRect(x: x, y: y, width: windowWidth, height: ReaderConstants.floatingWindowHeight),
            display: true
        )
    }

    private func repositionAll() {
        for screen in NSScreen.screens {
            guard let uuid = screen.displayUUID, let panel = windows[uuid] else { continue }
            positionWindow(panel, on: screen)
        }
    }

    private func setupObservers() {
        screenObserver = NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                guard let self, self.isVisible else { return }
                self.show(text: self.currentText)
            }
        }

        activeSpaceObserver = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.activeSpaceDidChangeNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                self?.repositionAll()
            }
        }
    }
}

struct CenterTextView: View {
    let text: String
    let width: CGFloat
    @State private var isHoveringHideZone: Bool

    init(text: String, width: CGFloat, initiallyHoveringHideZone: Bool = false) {
        self.text = text
        self.width = width
        _isHoveringHideZone = State(initialValue: initiallyHoveringHideZone)
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 5) {
                Image(systemName: "chevron.down")
                    .font(.system(size: 10, weight: .semibold))
                if isHoveringHideZone {
                    Text("点击隐藏")
                        .font(.system(size: 11))
                }
            }
            .foregroundStyle(isHoveringHideZone ? Color.primary : Color.secondary)
            .frame(width: width, height: FloatingHideZone.height)
            .background(isHoveringHideZone ? Color.primary.opacity(0.09) : Color.clear)
            .contentShape(Rectangle())
            .onHover { isHoveringHideZone = $0 }
            .help("点击隐藏")

            Text(text)
                .font(.readerFloating)
                .foregroundColor(.primary)
                .lineLimit(1)
                .frame(width: width, height: ReaderConstants.floatingTextHeight)
        }
        .frame(width: width, height: ReaderConstants.floatingWindowHeight)
        .background(.regularMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 7, style: .continuous)
                .stroke(Color.primary.opacity(0.08), lineWidth: 1)
        }
        .shadow(color: .black.opacity(0.16), radius: 8, y: 2)
    }
}

extension Font {
    static let readerFloating = Font.system(size: NSFont.systemFontSize(for: .regular), design: .monospaced)
}

final class ClickablePanel: NSPanel {
    var onHide: (() -> Void)?
    var onRightClick: ((NSView) -> Void)?
    var onPageTurn: ((PageTurnDirection) -> Void)?
    private var scrollTurnLimiter = ScrollTurnLimiter()

    override func mouseUp(with event: NSEvent) {
        guard let contentView else { return }
        let point = contentView.convert(event.locationInWindow, from: nil)
        if FloatingHideZone.contains(point, in: contentView.bounds) {
            onHide?()
        }
    }

    override func rightMouseUp(with event: NSEvent) {
        if let contentView {
            onRightClick?(contentView)
        }
    }

    override func scrollWheel(with event: NSEvent) {
        // Traditional wheel deltas are commonly one line per notch; normalize
        // one notch to 10 pt so it crosses the same 8 pt jitter threshold.
        let multiplier = event.hasPreciseScrollingDeltas ? 1.0 : 10.0
        let sample = ScrollSample(
            verticalDelta: Double(event.scrollingDeltaY) * multiplier,
            horizontalDelta: Double(event.scrollingDeltaX) * multiplier,
            timestamp: event.timestamp,
            isPrecise: event.hasPreciseScrollingDeltas,
            phase: Self.scrollPhase(event.phase),
            momentumPhase: Self.scrollPhase(event.momentumPhase)
        )
        if let direction = scrollTurnLimiter.command(for: sample) {
            onPageTurn?(direction)
        }
    }

    func resetScrollGesture() {
        scrollTurnLimiter.reset()
    }

    private static func scrollPhase(_ phase: NSEvent.Phase) -> ScrollGesturePhase {
        if phase.contains(.ended) { return .ended }
        if phase.contains(.cancelled) { return .cancelled }
        if phase.contains(.began) { return .began }
        if phase.contains(.changed) { return .changed }
        return .none
    }
}

extension NSScreen {
    var displayUUID: String? {
        guard let screenNumber = deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? CGDirectDisplayID else {
            return nil
        }
        return "\(screenNumber)"
    }

    var displayName: String {
        displayUUID == "\(CGMainDisplayID())" ? "主显示器" : localizedName
    }

    @MainActor
    static var menuReaderScreens: [DisplayScreen] {
        screens.compactMap { screen in
            guard let id = screen.displayUUID else { return nil }
            return DisplayScreen(id: id, name: screen.displayName, isMain: id == "\(CGMainDisplayID())")
        }
    }
}
