import AppKit
import CoreGraphics
import XCTest
@testable import MenuReader

final class PageNavigationTests: XCTestCase {
    func testPaginationProducesStableOrderedPages() {
        let pages = PageSlicer.slice(content: "一二三四五六七八九十。十一十二十三十四十五十六十七十八十九二十。", pageSize: 10)
        XCTAssertGreaterThan(pages.count, 2)
        XCTAssertEqual(pages.first?.startOffset, 0)
        XCTAssertEqual(pages.last?.endOffset, ReaderTextPipeline.normalize("一二三四五六七八九十。十一十二十三十四十五十六十七十八十九二十。").count)
        for (previous, next) in zip(pages, pages.dropFirst()) {
            XCTAssertLessThanOrEqual(previous.startOffset, next.startOffset)
            XCTAssertLessThanOrEqual(previous.endOffset, next.endOffset)
        }
    }

    func testManualPagesDoNotWrapAtEitherBoundary() {
        let first = ReadingInteractionLogic.manualPageTurn(current: 0, pageCount: 3, isPlaying: false, direction: .previous)
        XCTAssertEqual(first, PageTurnResult(pageIndex: 0, isPlaying: false))

        XCTAssertEqual(
            ReadingInteractionLogic.manualPageTurn(current: 0, pageCount: 3, isPlaying: false, direction: .next),
            PageTurnResult(pageIndex: 1, isPlaying: false)
        )
        XCTAssertEqual(
            ReadingInteractionLogic.manualPageTurn(current: 2, pageCount: 3, isPlaying: false, direction: .previous),
            PageTurnResult(pageIndex: 1, isPlaying: false)
        )
        let last = ReadingInteractionLogic.manualPageTurn(current: 2, pageCount: 3, isPlaying: false, direction: .next)
        XCTAssertEqual(last, PageTurnResult(pageIndex: 2, isPlaying: false))
    }

    func testEveryManualPageTurnPausesPlaybackIncludingBoundaries() {
        for current in 0..<3 {
            for direction in [PageTurnDirection.previous, .next] {
                let result = ReadingInteractionLogic.manualPageTurn(
                    current: current,
                    pageCount: 3,
                    isPlaying: true,
                    direction: direction
                )
                XCTAssertEqual(result?.isPlaying, false, "page \(current), direction \(direction)")
            }
        }
    }

    func testAutomaticPlaybackStopsWhenItReachesLastPage() {
        XCTAssertEqual(
            ReadingInteractionLogic.automaticNextPage(current: 0, pageCount: 3),
            PageTurnResult(pageIndex: 1, isPlaying: true)
        )
        XCTAssertEqual(
            ReadingInteractionLogic.automaticNextPage(current: 1, pageCount: 3),
            PageTurnResult(pageIndex: 2, isPlaying: false)
        )
        XCTAssertEqual(
            ReadingInteractionLogic.automaticNextPage(current: 2, pageCount: 3),
            PageTurnResult(pageIndex: 2, isPlaying: false)
        )
    }

    func testBookNavigationStillWraps() {
        XCTAssertEqual(ReadingInteractionLogic.adjacentBook(current: 0, bookCount: 3, direction: .previous), 2)
        XCTAssertEqual(ReadingInteractionLogic.adjacentBook(current: 2, bookCount: 3, direction: .next), 0)
        XCTAssertNil(ReadingInteractionLogic.adjacentBook(current: 0, bookCount: 1, direction: .next))
    }

    func testLegacyRightDisplayModeResolvesToCenterWithoutMigration() {
        XCTAssertEqual(DisplayMode(storedValue: "right"), .center)
        XCTAssertEqual(DisplayMode(storedValue: "center"), .center)
        XCTAssertEqual(DisplayMode(storedValue: nil), .center)
    }
}

final class FloatingInteractionTests: XCTestCase {
    private let bounds = CGRect(x: 0, y: 0, width: 300, height: 22)

    func testEntireMenuBarTextLineIsClickable() {
        XCTAssertTrue(MenuBarTextHitZone.contains(CGPoint(x: 0, y: 0), in: bounds))
        XCTAssertTrue(MenuBarTextHitZone.contains(CGPoint(x: 150, y: 11), in: bounds))
        XCTAssertTrue(MenuBarTextHitZone.contains(CGPoint(x: 299, y: 21), in: bounds))
        XCTAssertFalse(MenuBarTextHitZone.contains(CGPoint(x: 301, y: 11), in: bounds))
        XCTAssertFalse(MenuBarTextHitZone.contains(CGPoint(x: 150, y: -1), in: bounds))
    }

    func testTrackpadGestureAndMomentumTurnAtMostOnce() {
        var limiter = ScrollTurnLimiter()
        let began = ScrollSample(verticalDelta: -9, timestamp: 0, isPrecise: true, phase: .began)
        XCTAssertEqual(limiter.command(for: began), .next)
        XCTAssertNil(limiter.command(for: ScrollSample(
            verticalDelta: -30,
            timestamp: 0.02,
            isPrecise: true,
            phase: .changed
        )))
        XCTAssertNil(limiter.command(for: ScrollSample(
            verticalDelta: -30,
            timestamp: 0.1,
            isPrecise: true,
            phase: .ended,
            momentumPhase: .began
        )))
        XCTAssertNil(limiter.command(for: ScrollSample(
            verticalDelta: -30,
            timestamp: 0.2,
            isPrecise: true,
            momentumPhase: .changed
        )))
        XCTAssertNil(limiter.command(for: ScrollSample(
            verticalDelta: -30,
            timestamp: 0.3,
            isPrecise: true,
            momentumPhase: .ended
        )))
        XCTAssertNil(limiter.command(for: ScrollSample(
            verticalDelta: 0,
            timestamp: 0.35,
            isPrecise: true,
            phase: .began
        )))
        XCTAssertEqual(limiter.command(for: ScrollSample(
            verticalDelta: 9,
            timestamp: 0.4,
            isPrecise: true,
            phase: .changed
        )), .previous)
    }

    func testTrackpadAccumulatesSmallMovementButIgnoresHorizontalScroll() {
        var limiter = ScrollTurnLimiter()
        XCTAssertNil(limiter.command(for: ScrollSample(
            verticalDelta: -4,
            timestamp: 0,
            isPrecise: true,
            phase: .began
        )))
        XCTAssertEqual(limiter.command(for: ScrollSample(
            verticalDelta: -5,
            timestamp: 0.01,
            isPrecise: true,
            phase: .changed
        )), .next)

        var horizontal = ScrollTurnLimiter()
        XCTAssertNil(horizontal.command(for: ScrollSample(
            verticalDelta: -9,
            horizontalDelta: -20,
            timestamp: 0,
            isPrecise: true,
            phase: .began
        )))
        XCTAssertNil(horizontal.command(for: ScrollSample(
            verticalDelta: -9,
            horizontalDelta: -9,
            timestamp: 0.01,
            isPrecise: true,
            phase: .changed
        )))
    }

    func testMouseWheelDropsStaleAccumulationAfterIdleGap() {
        var burst = ScrollTurnLimiter()
        XCTAssertNil(burst.command(for: ScrollSample(verticalDelta: -4, timestamp: 1, isPrecise: false)))
        XCTAssertEqual(burst.command(for: ScrollSample(verticalDelta: -4, timestamp: 1.1, isPrecise: false)), .next)

        var stale = ScrollTurnLimiter()
        XCTAssertNil(stale.command(for: ScrollSample(verticalDelta: -4, timestamp: 1, isPrecise: false)))
        XCTAssertNil(stale.command(for: ScrollSample(verticalDelta: -4, timestamp: 2, isPrecise: false)))
    }

    func testMouseWheelUsesCooldownAndDoesNotRepeatWithin250ms() {
        var limiter = ScrollTurnLimiter()
        XCTAssertEqual(limiter.command(for: ScrollSample(
            verticalDelta: -10,
            timestamp: 1,
            isPrecise: false
        )), .next)
        XCTAssertNil(limiter.command(for: ScrollSample(
            verticalDelta: -10,
            timestamp: 1.1,
            isPrecise: false
        )))
        XCTAssertNil(limiter.command(for: ScrollSample(
            verticalDelta: -10,
            timestamp: 1.249,
            isPrecise: false
        )))
        XCTAssertEqual(limiter.command(for: ScrollSample(
            verticalDelta: -10,
            timestamp: 1.25,
            isPrecise: false
        )), .next)
    }
}

@MainActor
final class MenuBarLayoutTests: XCTestCase {
    func testNonNotchedScreenCentersSingleLineAtTopMenuBarRow() {
        let screen = CGRect(x: 0, y: 0, width: 1920, height: 1080)
        let frame = MenuBarTextLayout.frame(
            screenFrame: screen,
            safeAreaTop: 0,
            width: 268,
            menuBarHeight: ReaderConstants.menuBarHeight
        )
        XCTAssertEqual(frame.midX, 960)
        XCTAssertEqual(frame.maxY, 1080)
        XCTAssertEqual(frame.height, 22)
        XCTAssertEqual(frame.height, NSStatusBar.system.thickness)
    }

    func testNotchedScreenPlacesWholeLineImmediatelyBelowSafeArea() {
        let screen = CGRect(x: 0, y: 0, width: 1512, height: 982)
        let frame = MenuBarTextLayout.frame(
            screenFrame: screen,
            safeAreaTop: 32,
            width: 268,
            menuBarHeight: ReaderConstants.menuBarHeight
        )
        XCTAssertEqual(frame.midX, 756)
        XCTAssertEqual(frame.maxY, screen.maxY - 32)
        XCTAssertEqual(frame.minY, screen.maxY - 32 - ReaderConstants.menuBarHeight)
    }

    func testMultipleScreensUseTheirOwnOriginsAndNotchInsets() {
        let external = CGRect(x: 1920, y: 0, width: 1920, height: 1080)
        let externalFrame = MenuBarTextLayout.frame(
            screenFrame: external,
            safeAreaTop: 0,
            width: 268,
            menuBarHeight: ReaderConstants.menuBarHeight
        )
        XCTAssertEqual(externalFrame.midX, external.midX)
        XCTAssertEqual(externalFrame.maxY, external.maxY)

        let internalNotched = CGRect(x: -1512, y: 0, width: 1512, height: 982)
        let internalFrame = MenuBarTextLayout.frame(
            screenFrame: internalNotched,
            safeAreaTop: 32,
            width: 268,
            menuBarHeight: ReaderConstants.menuBarHeight
        )
        XCTAssertEqual(internalFrame.midX, internalNotched.midX)
        XCTAssertEqual(internalFrame.maxY, internalNotched.maxY - 32)
    }

    func testMenuBarTextAppearanceFollowsLightAndDark() {
        let aqua = NSAppearance(named: .aqua)
        let dark = NSAppearance(named: .darkAqua)
        let vibrantDark = NSAppearance(named: .vibrantDark)
        XCTAssertFalse(MenuBarTextAppearance.isDark(aqua))
        XCTAssertTrue(MenuBarTextAppearance.isDark(dark))
        XCTAssertTrue(MenuBarTextAppearance.isDark(vibrantDark))
        XCTAssertEqual(MenuBarTextAppearance.textColor(for: aqua), .black)
        XCTAssertEqual(MenuBarTextAppearance.textColor(for: dark), .white)
        XCTAssertEqual(MenuBarTextAppearance.textColor(for: nil), .labelColor)
    }
}

final class ScreenSelectionTests: XCTestCase {
    private let screens = [
        DisplayScreen(id: "main", name: "主显示器", isMain: true),
        DisplayScreen(id: "external", name: "外接显示器", isMain: false),
    ]

    func testEmptyAndDisconnectedSelectionsDefaultToMainScreen() {
        XCTAssertEqual(ScreenSelectionLogic.normalizedSelection([], screens: screens), ["main"])
        XCTAssertEqual(ScreenSelectionLogic.normalizedSelection(["offline"], screens: screens), ["main"])
        XCTAssertEqual(
            ScreenSelectionLogic.targetScreenIDs(["offline"], screens: screens),
            ["main"]
        )
    }

    func testAllScreensIsAnExplicitPersistableSelection() {
        let all = ScreenSelectionLogic.selectAllScreens()
        XCTAssertEqual(all, [ScreenSelectionLogic.allScreensID])
        XCTAssertEqual(ScreenSelectionLogic.targetScreenIDs(all, screens: screens), ["main", "external"])
        XCTAssertEqual(ScreenSelectionLogic.normalizedSelection(all, screens: screens), all)
    }

    func testCannotDeselectLastScreen() {
        XCTAssertEqual(
            ScreenSelectionLogic.togglingScreen("main", stored: ["main"], screens: screens),
            ["main"]
        )
    }

    func testDeselectingFromAllKeepsOtherScreensSelected() {
        XCTAssertEqual(
            ScreenSelectionLogic.togglingScreen("main", stored: [ScreenSelectionLogic.allScreensID], screens: screens),
            ["external"]
        )
        XCTAssertEqual(
            ScreenSelectionLogic.togglingScreen("external", stored: ["main"], screens: screens),
            ["main", "external"]
        )
    }
}
