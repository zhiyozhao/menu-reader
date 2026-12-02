import Foundation

enum LocalizationEnvironment {
  /// Production always uses the app bundle. SwiftPM screenshot tests inject Bundle.module.
  static var resourceBundle: Bundle = .main
}
