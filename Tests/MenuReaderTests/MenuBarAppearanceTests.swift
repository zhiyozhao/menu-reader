import AppKit
import XCTest
@testable import MenuReader

@MainActor
final class MenuBarAppearanceTests: XCTestCase {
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
