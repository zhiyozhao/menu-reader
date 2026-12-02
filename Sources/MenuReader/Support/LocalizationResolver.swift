import Foundation

struct LocalizationResolver {
  let bundle: Bundle
  let preferredLanguages: [String]

  init(bundle: Bundle = .main, preferredLanguages: [String]? = nil) {
    self.bundle = bundle
    self.preferredLanguages =
      preferredLanguages
      ?? UserDefaults.standard.stringArray(forKey: "AppleLanguages")
      ?? Locale.preferredLanguages
  }

  func localizedBundle() -> Bundle {
    let supported = Dictionary(
      uniqueKeysWithValues: bundle.localizations.map { ($0.lowercased(), $0) }
    )
    for language in preferredLanguages {
      for candidate in candidates(for: language) {
        guard let localization = supported[candidate.lowercased()],
          let path = bundle.path(forResource: localization, ofType: "lproj"),
          let bundle = Bundle(path: path)
        else { continue }
        return bundle
      }
    }
    return englishFallbackBundle()
  }

  private func candidates(for language: String) -> [String] {
    let normalized = language.replacingOccurrences(of: "_", with: "-")
    let base = normalized.split(separator: "-").first.map(String.init) ?? normalized
    var candidates = [normalized, base]
    if base == "zh", !normalized.lowercased().contains("hant") {
      candidates.append("zh-Hans")
    }
    if base == "en" {
      candidates.append("en")
    }
    return candidates
  }

  private func englishFallbackBundle() -> Bundle {
    guard let path = bundle.path(forResource: "en", ofType: "lproj"),
      let english = Bundle(path: path)
    else { return bundle }
    return english
  }
}
