import XCTest

@testable import Core

final class DisplayLanguageTests: XCTestCase {
  func test_지원하는_여섯_로컬라이제이션은_그대로_나온다() {
    for identifier in ["ko", "en", "ja", "es", "zh-Hans", "zh-Hant"] {
      XCTAssertEqual(DisplayLanguage.identifier(from: [identifier]), identifier)
    }
  }

  func test_지역이_붙은_식별자는_로컬라이제이션으로_줄인다() {
    XCTAssertEqual(DisplayLanguage.identifier(from: ["ko-KR"]), "ko")
    XCTAssertEqual(DisplayLanguage.identifier(from: ["zh-Hans-CN"]), "zh-Hans")
    XCTAssertEqual(DisplayLanguage.identifier(from: ["zh-Hant-TW"]), "zh-Hant")
  }

  func test_첫_번째_로컬라이제이션만_본다() {
    XCTAssertEqual(DisplayLanguage.identifier(from: ["ja", "en"]), "ja")
  }

  func test_비어_있으면_nil() {
    XCTAssertNil(DisplayLanguage.identifier(from: []))
  }
}
