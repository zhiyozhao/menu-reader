import CoreGraphics
import Foundation

/// Stable preference keys. Renaming these would make existing user data unreadable.
public enum UserDefaultsKey {
  public static let library = "reader.library"
  public static let displayMode = "reader.displayMode"
  public static let pageSize = "reader.pageSize"
  public static let pageInterval = "reader.pageInterval"
  public static let selectedScreenIDs = "reader.selectedScreenIDs"
  public static let launchAtLogin = "reader.launchAtLogin"
}

public enum ReaderConstants {
  public static let menuBarHeight: CGFloat = 22
  public static let bookSwitchDelay: UInt64 = 1_500_000_000
  public static let persistDebounceDelay: UInt64 = 2_000_000_000
  public static let windowPadding: CGFloat = 8
  public static let defaultPageSize = 20
  public static let breakSearchRange = 6
}
