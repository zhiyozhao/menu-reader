import XCTest
@testable import MenuReader

final class LocalizationTests: XCTestCase {
  func testCatalogContainsBothTranslationsForEveryLocalizedValue() throws {
    let catalog = try loadCatalog()
    XCTAssertEqual(catalog["sourceLanguage"] as? String, "en")
    let strings = try XCTUnwrap(catalog["strings"] as? [String: Any])
    XCTAssertEqual(L10n.all.count, Set(L10n.all.map(\.identifier)).count)
    for removed in ["settings.shortcutHelp", "library.help", "library.supportedFormats"] {
      XCTAssertNil(strings[removed])
    }
    XCTAssertEqual(Set(strings.keys), Set(L10n.all.map(\.identifier)))

    for localizedText in L10n.all {
      let entry = try XCTUnwrap(strings[localizedText.identifier] as? [String: Any])
      let localizations = try XCTUnwrap(entry["localizations"] as? [String: Any])
      for language in ["en", "zh-Hans"] {
        let localization = try XCTUnwrap(localizations[language] as? [String: Any])
        let unit = try XCTUnwrap(localization["stringUnit"] as? [String: Any])
        XCTAssertEqual(unit["state"] as? String, "translated", localizedText.identifier)
        XCTAssertFalse((unit["value"] as? String)?.isEmpty ?? true, localizedText.identifier)
      }
    }
  }

  func testActualEnglishAndSimplifiedChineseResourceBundles() throws {
    let bundle = Bundle.module
    let english = try languageBundle(named: "en", in: bundle)
    let chinese = try languageBundle(named: "zh-Hans", in: bundle)

    XCTAssertEqual(L10n.hide(bundle: english), "Hide")
    XCTAssertEqual(L10n.hide(bundle: chinese), "隐藏")
    XCTAssertEqual(L10n.pageSize(bundle: english), "Page Size")
    XCTAssertEqual(L10n.pageSize(bundle: chinese), "每页字数")
    XCTAssertEqual(L10n.pageInterval(bundle: english), "Page Interval")
    XCTAssertEqual(L10n.pageInterval(bundle: chinese), "翻页间隔")
    XCTAssertEqual(L10n.openAtLogin(bundle: english), "Open at Login")
    XCTAssertEqual(L10n.openAtLogin(bundle: chinese), "开机启动")
    XCTAssertEqual(L10n.previousBook(bundle: chinese), "上一本")
    XCTAssertEqual(L10n.nextBook(bundle: chinese), "下一本")
    XCTAssertEqual(
      L10n.emptyLibrary(bundle: english), "No books yet. Choose Add… to import a TXT file.")
    XCTAssertEqual(L10n.emptyLibrary(bundle: chinese), "还没有书，点「添加…」导入 TXT")
    XCTAssertEqual(L10n.readError(bundle: chinese), "读不到这本书，已移动或删除？")
  }

  func testEnglishCommandsDistinguishPagesAndBooks() throws {
    let english = try languageBundle(named: "en", in: .module)
    XCTAssertEqual(L10n.previous(bundle: english), "Previous Page")
    XCTAssertEqual(L10n.next(bundle: english), "Next Page")
    XCTAssertEqual(L10n.previousBook(bundle: english), "Previous Book")
    XCTAssertEqual(L10n.nextBook(bundle: english), "Next Book")
    XCTAssertNotEqual(L10n.previous(bundle: english), L10n.previousBook(bundle: english))
    XCTAssertNotEqual(L10n.next(bundle: english), L10n.nextBook(bundle: english))
  }

  func testLanguageVariantsAndUnsupportedLanguagesResolveCorrectly() throws {
    let chinese = LocalizationResolver(
      bundle: .module,
      preferredLanguages: ["zh-CN"]
    ).localizedBundle()
    let fallback = LocalizationResolver(
      bundle: .module,
      preferredLanguages: ["ja-JP"]
    ).localizedBundle()
    let expectedEnglishPath = try XCTUnwrap(Bundle.module.path(forResource: "en", ofType: "lproj"))
    XCTAssertEqual(fallback.bundlePath, expectedEnglishPath)
    XCTAssertEqual(L10n.hide(bundle: chinese), "隐藏")
    XCTAssertEqual(L10n.hide(bundle: fallback), "Hide")
  }

  func testAppSourceDoesNotHardcodeChineseText() throws {
    let source = repositoryRoot().appendingPathComponent("Sources/MenuReader")
    guard
      let enumerator = FileManager.default.enumerator(
        at: source,
        includingPropertiesForKeys: nil
      )
    else { return }
    var offenders: [String] = []
    for case let url as URL in enumerator where url.pathExtension == "swift" {
      let content = try String(contentsOf: url, encoding: .utf8)
      for line in content.split(separator: "\n")
      where line.contains("\"") && containsChinese(line) {
        offenders.append("\(url.lastPathComponent): \(line)")
      }
    }
    XCTAssertTrue(offenders.isEmpty, offenders.joined(separator: "\n"))
  }

  private func languageBundle(named language: String, in bundle: Bundle) throws -> Bundle {
    let url = try XCTUnwrap(
      bundle.url(
        forResource: "Localizable",
        withExtension: "strings",
        subdirectory: nil,
        localization: language
      ))
    return try XCTUnwrap(Bundle(url: url.deletingLastPathComponent()))
  }

  private func containsChinese(_ line: some StringProtocol) -> Bool {
    line.unicodeScalars.contains { (0x4E00...0x9FFF).contains($0.value) }
  }

  private func loadCatalog() throws -> [String: Any] {
    let url = repositoryRoot().appendingPathComponent(
      "Sources/MenuReader/Resources/Localizable.xcstrings"
    )
    let data = try Data(contentsOf: url)
    return try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
  }

  private func repositoryRoot() -> URL {
    URL(fileURLWithPath: #filePath)
      .deletingLastPathComponent()
      .deletingLastPathComponent()
      .deletingLastPathComponent()
      .standardizedFileURL
  }
}
