import CoreGraphics
import Foundation

enum PageTurnDirection: Equatable {
    case previous
    case next
}

struct PageTurnResult: Equatable {
    let pageIndex: Int
    let isPlaying: Bool
}

enum ReadingInteractionLogic {
    static func adjacentPage(current: Int, pageCount: Int, direction: PageTurnDirection) -> Int? {
        guard pageCount > 0, current >= 0, current < pageCount else { return nil }
        switch direction {
        case .previous:
            return current > 0 ? current - 1 : nil
        case .next:
            return current + 1 < pageCount ? current + 1 : nil
        }
    }

    /// A manual command always pauses playback, including at a page boundary.
    static func manualPageTurn(
        current: Int,
        pageCount: Int,
        isPlaying: Bool,
        direction: PageTurnDirection
    ) -> PageTurnResult? {
        guard pageCount > 0, current >= 0, current < pageCount else { return nil }
        let destination = adjacentPage(current: current, pageCount: pageCount, direction: direction) ?? current
        return PageTurnResult(pageIndex: destination, isPlaying: false)
    }

    /// Automatic playback stops as soon as the final page is reached.
    static func automaticNextPage(current: Int, pageCount: Int) -> PageTurnResult? {
        guard pageCount > 0, current >= 0, current < pageCount else { return nil }
        let destination = adjacentPage(current: current, pageCount: pageCount, direction: .next) ?? current
        return PageTurnResult(pageIndex: destination, isPlaying: destination < pageCount - 1)
    }

    static func adjacentBook(current: Int, bookCount: Int, direction: PageTurnDirection) -> Int? {
        guard bookCount > 1, current >= 0, current < bookCount else { return nil }
        switch direction {
        case .previous:
            return (current - 1 + bookCount) % bookCount
        case .next:
            return (current + 1) % bookCount
        }
    }
}

/// The old `right` value is intentionally accepted but always resolves to center.
/// No defaults are rewritten, so this is compatibility rather than migration.
enum DisplayMode: String {
    case center

    init(storedValue: String?) {
        self = .center
    }
}

struct DisplayScreen: Equatable, Hashable {
    let id: String
    let name: String
    let isMain: Bool
}

enum ScreenSelectionLogic {
    static let allScreensID = "all"

    static func normalizedSelection(_ stored: Set<String>, screens: [DisplayScreen]) -> Set<String> {
        let availableIDs = Set(screens.map(\.id))
        guard !availableIDs.isEmpty else { return [] }
        if stored.contains(allScreensID) { return [allScreensID] }

        let validCustomSelection = stored.intersection(availableIDs)
        if !validCustomSelection.isEmpty { return validCustomSelection }
        if let main = screens.first(where: \.isMain)?.id { return [main] }
        return [screens[0].id]
    }

    static func targetScreenIDs(_ stored: Set<String>, screens: [DisplayScreen]) -> Set<String> {
        let normalized = normalizedSelection(stored, screens: screens)
        return normalized.contains(allScreensID) ? Set(screens.map(\.id)) : normalized
    }

    static func selectAllScreens() -> Set<String> {
        [allScreensID]
    }

    static func togglingScreen(
        _ screenID: String,
        stored: Set<String>,
        screens: [DisplayScreen]
    ) -> Set<String> {
        let previous = normalizedSelection(stored, screens: screens)
        guard screens.contains(where: { $0.id == screenID }) else { return previous }

        var selection = previous.contains(allScreensID) ? Set(screens.map(\.id)) : previous
        if selection.contains(screenID) {
            // Cancelling the last selected screen leaves that screen selected.
            guard selection.count > 1 else { return previous }
            selection.remove(screenID)
        } else {
            selection.insert(screenID)
        }
        return selection
    }

    static func isAllScreensSelected(_ selection: Set<String>) -> Bool {
        selection.contains(allScreensID)
    }
}

struct MenuState: Equatable {
    let hasBooks: Bool
    let hasPages: Bool
    let isHidden: Bool
    let isPlaying: Bool
    let currentPage: Int
    let totalPages: Int
    let bookCount: Int

    var visibilityTitle: String { isHidden ? "显示阅读" : "隐藏阅读" }
    var playbackTitle: String { isPlaying ? "暂停自动翻页" : "开始自动翻页" }

    var canToggleVisibility: Bool { hasPages }
    private var canInteractWithVisibleReading: Bool { hasPages && !isHidden }
    var canPreviousPage: Bool { canInteractWithVisibleReading && currentPage > 0 }
    var canNextPage: Bool { canInteractWithVisibleReading && currentPage + 1 < totalPages }
    var canTogglePlayback: Bool { canNextPage }
    var canSelectBook: Bool { canInteractWithVisibleReading }
    var canSwitchBook: Bool { canInteractWithVisibleReading && bookCount > 1 }
}

struct MenuBarTextHitZone {
    /// The entire single menu-bar-height line hides reading on left click.
    static func contains(_ point: CGPoint, in bounds: CGRect) -> Bool {
        bounds.contains(point)
    }
}

struct MenuBarTextLayout {
    static func frame(
        screenFrame: CGRect,
        safeAreaTop: CGFloat,
        width: CGFloat,
        menuBarHeight: CGFloat
    ) -> CGRect {
        let x = screenFrame.midX - width / 2
        // A notch occupies the center itself. Place the line immediately below
        // its safe area; other screens use the actual top menu-bar row.
        let y = safeAreaTop > 0
            ? screenFrame.maxY - safeAreaTop - menuBarHeight
            : screenFrame.maxY - menuBarHeight
        return CGRect(x: x, y: y, width: width, height: menuBarHeight)
    }
}

enum ScrollGesturePhase {
    case none
    case began
    case changed
    case ended
    case cancelled
}

struct ScrollSample {
    let verticalDelta: Double
    let horizontalDelta: Double
    let timestamp: TimeInterval
    let isPrecise: Bool
    let phase: ScrollGesturePhase
    let momentumPhase: ScrollGesturePhase

    init(
        verticalDelta: Double,
        horizontalDelta: Double = 0,
        timestamp: TimeInterval,
        isPrecise: Bool,
        phase: ScrollGesturePhase = .none,
        momentumPhase: ScrollGesturePhase = .none
    ) {
        self.verticalDelta = verticalDelta
        self.horizontalDelta = horizontalDelta
        self.timestamp = timestamp
        self.isPrecise = isPrecise
        self.phase = phase
        self.momentumPhase = momentumPhase
    }
}

struct ScrollTurnLimiter {
    static let distanceThreshold = 8.0
    static let wheelCooldown = 0.25

    private var trackpadDistance = 0.0
    private var wheelDistance = 0.0
    private var didTurnInTrackpadGesture = false
    private var lastWheelEventTimestamp: TimeInterval?
    private var lastWheelTurnTimestamp: TimeInterval?

    mutating func reset() {
        trackpadDistance = 0
        wheelDistance = 0
        didTurnInTrackpadGesture = false
        lastWheelEventTimestamp = nil
        lastWheelTurnTimestamp = nil
    }

    mutating func command(for sample: ScrollSample) -> PageTurnDirection? {
        if sample.isPrecise {
            if sample.phase == .began {
                trackpadDistance = 0
                didTurnInTrackpadGesture = false
            }
            if sample.phase == .ended || sample.phase == .cancelled {
                trackpadDistance = 0
                didTurnInTrackpadGesture = false
                return nil
            }
        }
        guard abs(sample.verticalDelta) > 0 else { return nil }
        guard abs(sample.verticalDelta) > abs(sample.horizontalDelta) else { return nil }
        return sample.isPrecise ? trackpadCommand(for: sample) : wheelCommand(for: sample)
    }

    private mutating func trackpadCommand(for sample: ScrollSample) -> PageTurnDirection? {
        // Every momentum event belongs to the preceding gesture and can never
        // trigger another turn. A new deliberate gesture starts with .began.
        guard sample.momentumPhase == .none else { return nil }
        guard !didTurnInTrackpadGesture else { return nil }

        trackpadDistance += sample.verticalDelta
        guard abs(trackpadDistance) >= Self.distanceThreshold else { return nil }
        let direction: PageTurnDirection = trackpadDistance < 0 ? .next : .previous
        didTurnInTrackpadGesture = true
        trackpadDistance = 0
        return direction
    }

    private mutating func wheelCommand(for sample: ScrollSample) -> PageTurnDirection? {
        if let lastTurn = lastWheelTurnTimestamp,
           sample.timestamp - lastTurn < Self.wheelCooldown {
            return nil
        }
        // Small wheel deltas may accumulate within one burst, but an idle gap
        // starts fresh instead of turning on a later, unrelated notch.
        if let lastEvent = lastWheelEventTimestamp,
           sample.timestamp - lastEvent > Self.wheelCooldown {
            wheelDistance = 0
        }
        lastWheelEventTimestamp = sample.timestamp

        wheelDistance += sample.verticalDelta
        guard abs(wheelDistance) >= Self.distanceThreshold else { return nil }
        let direction: PageTurnDirection = wheelDistance < 0 ? .next : .previous
        wheelDistance = 0
        lastWheelTurnTimestamp = sample.timestamp
        return direction
    }
}
