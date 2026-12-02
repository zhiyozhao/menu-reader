import CoreGraphics
import Foundation

public enum PageTurnDirection: Equatable, Sendable {
  case previous
  case next
}

public struct PageTurnResult: Equatable, Sendable {
  public let pageIndex: Int
  public let isPlaying: Bool

  public init(pageIndex: Int, isPlaying: Bool) {
    self.pageIndex = pageIndex
    self.isPlaying = isPlaying
  }
}

public enum ReadingInteractionLogic {
  public static func adjacentPage(
    current: Int,
    pageCount: Int,
    direction: PageTurnDirection
  ) -> Int? {
    guard pageCount > 0, current >= 0, current < pageCount else { return nil }
    switch direction {
    case .previous:
      return current > 0 ? current - 1 : nil
    case .next:
      return current + 1 < pageCount ? current + 1 : nil
    }
  }

  /// A manual command always pauses playback, including at a page boundary.
  public static func manualPageTurn(
    current: Int,
    pageCount: Int,
    isPlaying: Bool,
    direction: PageTurnDirection
  ) -> PageTurnResult? {
    guard pageCount > 0, current >= 0, current < pageCount else { return nil }
    let destination =
      adjacentPage(
        current: current,
        pageCount: pageCount,
        direction: direction
      ) ?? current
    return PageTurnResult(pageIndex: destination, isPlaying: false)
  }

  /// Automatic playback stops as soon as the final page is reached.
  public static func automaticNextPage(
    current: Int,
    pageCount: Int
  ) -> PageTurnResult? {
    guard pageCount > 0, current >= 0, current < pageCount else { return nil }
    let destination =
      adjacentPage(current: current, pageCount: pageCount, direction: .next) ?? current
    return PageTurnResult(
      pageIndex: destination,
      isPlaying: destination < pageCount - 1
    )
  }

  public static func adjacentBook(
    current: Int,
    bookCount: Int,
    direction: PageTurnDirection
  ) -> Int? {
    guard bookCount > 1, current >= 0, current < bookCount else { return nil }
    switch direction {
    case .previous:
      return (current - 1 + bookCount) % bookCount
    case .next:
      return (current + 1) % bookCount
    }
  }
}

/// The old `right` value is accepted but always resolves to center without rewriting it.
public enum DisplayMode: String, Sendable {
  case center

  public init(storedValue: String?) {
    self = .center
  }
}

public struct DisplayScreen: Equatable, Hashable, Sendable {
  public let id: String
  public let name: String
  public let isMain: Bool

  public init(id: String, name: String, isMain: Bool) {
    self.id = id
    self.name = name
    self.isMain = isMain
  }
}

public enum ScreenSelectionLogic {
  public static let allScreensID = "all"

  public static func normalizedSelection(
    _ stored: Set<String>,
    screens: [DisplayScreen]
  ) -> Set<String> {
    let availableIDs = Set(screens.map(\.id))
    guard !availableIDs.isEmpty else { return [] }
    if stored.contains(allScreensID) { return [allScreensID] }

    let validCustomSelection = stored.intersection(availableIDs)
    if !validCustomSelection.isEmpty { return validCustomSelection }
    if let main = screens.first(where: \.isMain)?.id { return [main] }
    return [screens[0].id]
  }

  public static func targetScreenIDs(
    _ stored: Set<String>,
    screens: [DisplayScreen]
  ) -> Set<String> {
    let normalized = normalizedSelection(stored, screens: screens)
    return normalized.contains(allScreensID) ? Set(screens.map(\.id)) : normalized
  }

  public static func selectAllScreens() -> Set<String> {
    [allScreensID]
  }

  public static func togglingScreen(
    _ screenID: String,
    stored: Set<String>,
    screens: [DisplayScreen]
  ) -> Set<String> {
    let previous = normalizedSelection(stored, screens: screens)
    guard screens.contains(where: { $0.id == screenID }) else { return previous }

    var selection = previous.contains(allScreensID) ? Set(screens.map(\.id)) : previous
    if selection.contains(screenID) {
      guard selection.count > 1 else { return previous }
      selection.remove(screenID)
    } else {
      selection.insert(screenID)
    }
    if selection == Set(screens.map(\.id)) {
      return selectAllScreens()
    }
    return selection
  }

  public static func isAllScreensSelected(_ selection: Set<String>) -> Bool {
    selection.contains(allScreensID)
  }

  public static func isScreenSelected(
    _ screenID: String,
    stored: Set<String>,
    screens: [DisplayScreen]
  ) -> Bool {
    targetScreenIDs(stored, screens: screens).contains(screenID)
  }
}

public struct MenuState: Equatable, Sendable {
  public let hasBooks: Bool
  public let hasPages: Bool
  public let isHidden: Bool
  public let isPlaying: Bool
  public let currentPage: Int
  public let totalPages: Int
  public let bookCount: Int

  public init(
    hasBooks: Bool,
    hasPages: Bool,
    isHidden: Bool,
    isPlaying: Bool,
    currentPage: Int,
    totalPages: Int,
    bookCount: Int
  ) {
    self.hasBooks = hasBooks
    self.hasPages = hasPages
    self.isHidden = isHidden
    self.isPlaying = isPlaying
    self.currentPage = currentPage
    self.totalPages = totalPages
    self.bookCount = bookCount
  }

  public var canToggleVisibility: Bool { hasPages }
  private var canInteractWithVisibleReading: Bool { hasPages && !isHidden }
  public var canPreviousPage: Bool { canInteractWithVisibleReading && currentPage > 0 }
  public var canNextPage: Bool {
    canInteractWithVisibleReading && currentPage + 1 < totalPages
  }
  public var canTogglePlayback: Bool { canNextPage }
  public var canSelectBook: Bool { canInteractWithVisibleReading }
  public var canSwitchBook: Bool { canInteractWithVisibleReading && bookCount > 1 }
}

public struct MenuBarTextHitZone {
  public static func contains(_ point: CGPoint, in bounds: CGRect) -> Bool {
    bounds.contains(point)
  }
}

public struct MenuBarTextLayout {
  public static func frame(
    screenFrame: CGRect,
    safeAreaTop: CGFloat,
    width: CGFloat,
    menuBarHeight: CGFloat
  ) -> CGRect {
    let x = screenFrame.midX - width / 2
    // Keep this independent so a future notch strategy can replace only this calculation.
    let y =
      safeAreaTop > 0
      ? screenFrame.maxY - safeAreaTop - menuBarHeight
      : screenFrame.maxY - menuBarHeight
    return CGRect(x: x, y: y, width: width, height: menuBarHeight)
  }
}

public enum ScrollGesturePhase: Sendable {
  case none
  case began
  case changed
  case ended
  case cancelled
}

public struct ScrollSample: Sendable {
  public let verticalDelta: Double
  public let horizontalDelta: Double
  public let timestamp: TimeInterval
  public let isPrecise: Bool
  public let phase: ScrollGesturePhase
  public let momentumPhase: ScrollGesturePhase

  public init(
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

public struct ScrollTurnLimiter: Sendable {
  public static let distanceThreshold = 8.0
  public static let wheelCooldown = 0.25

  private var trackpadDistance = 0.0
  private var wheelDistance = 0.0
  private var didTurnInTrackpadGesture = false
  private var lastWheelEventTimestamp: TimeInterval?
  private var lastWheelTurnTimestamp: TimeInterval?

  public init() {}

  public mutating func reset() {
    trackpadDistance = 0
    wheelDistance = 0
    didTurnInTrackpadGesture = false
    lastWheelEventTimestamp = nil
    lastWheelTurnTimestamp = nil
  }

  public mutating func command(for sample: ScrollSample) -> PageTurnDirection? {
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

  private mutating func trackpadCommand(
    for sample: ScrollSample
  ) -> PageTurnDirection? {
    guard sample.momentumPhase == .none else { return nil }
    guard !didTurnInTrackpadGesture else { return nil }

    trackpadDistance += sample.verticalDelta
    guard abs(trackpadDistance) >= Self.distanceThreshold else { return nil }
    let direction: PageTurnDirection = trackpadDistance < 0 ? .next : .previous
    didTurnInTrackpadGesture = true
    trackpadDistance = 0
    return direction
  }

  private mutating func wheelCommand(
    for sample: ScrollSample
  ) -> PageTurnDirection? {
    if let lastTurn = lastWheelTurnTimestamp,
      sample.timestamp - lastTurn < Self.wheelCooldown
    {
      return nil
    }
    if let lastEvent = lastWheelEventTimestamp,
      sample.timestamp - lastEvent > Self.wheelCooldown
    {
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
