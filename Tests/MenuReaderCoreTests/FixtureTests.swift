import XCTest
@testable import MenuReaderCore

final class FixtureTests: XCTestCase {
  func testSyntheticFixturesSupportEnglishChineseAndGB18030() throws {
    let english = try TextBookLoader.loadText(from: fixture("en-basic.txt").path)
    let chinese = try TextBookLoader.loadText(from: fixture("zh-basic.txt").path)
    let encoded = try TextBookLoader.loadText(from: fixture("gb18030.txt").path)

    XCTAssertTrue(english.contains("Synthetic English fixture"))
    XCTAssertTrue(chinese.contains("合成中文样例"))
    XCTAssertTrue(encoded.contains("合成编码样例"))
    XCTAssertFalse(PageSlicer.slice(content: english, pageSize: 10).isEmpty)
    XCTAssertFalse(PageSlicer.slice(content: chinese, pageSize: 10).isEmpty)
  }

  func testSyntheticEmptyFixtureHasNoPages() throws {
    let content = try TextBookLoader.loadText(from: fixture("empty.txt").path)
    XCTAssertTrue(PageSlicer.slice(content: content).isEmpty)
  }

  private func fixture(_ name: String) -> URL {
    URL(fileURLWithPath: #filePath)
      .deletingLastPathComponent()
      .deletingLastPathComponent()
      .deletingLastPathComponent()
      .appendingPathComponent("Fixtures/Books")
      .appendingPathComponent(name)
      .standardizedFileURL
  }
}
