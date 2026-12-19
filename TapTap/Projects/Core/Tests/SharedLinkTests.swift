import XCTest

@testable import Core

final class SharedLinkTests: XCTestCase {
  private func link(_ text: String) -> String? {
    SharedLink.firstWebURL(in: text)?.absoluteString
  }

  func test_링크만_있는_글() {
    XCTAssertEqual(link("https://example.com/a?q=1&y=2#z"), "https://example.com/a?q=1&y=2#z")
    XCTAssertEqual(link("http://example.com"), "http://example.com")
  }

  func test_제목과_링크가_섞인_글() {
    XCTAssertEqual(link("[제목] 확인해 보세요\nhttps://naver.me/xYz 끝."), "https://naver.me/xYz")
    XCTAssertEqual(link("보세요https://example.com/a"), "https://example.com/a")
    XCTAssertEqual(link("(https://example.com/a)"), "https://example.com/a")
  }

  func test_링크가_여럿이면_첫_번째() {
    XCTAssertEqual(link("https://a.com 그리고 https://b.com"), "https://a.com")
  }

  func test_웹이_아닌_것은_건너뛴다() {
    XCTAssertEqual(link("a@b.com naver.com https://b.com"), "https://b.com")
  }

  func test_링크가_없는_글() {
    XCTAssertNil(link(""))
    XCTAssertNil(link("오늘 저녁 뭐 먹지"))
    XCTAssertNil(link("a@b.com"))
    XCTAssertNil(link("naver.com"))
    XCTAssertNil(link("ftp://example.com/file"))
    XCTAssertNil(link("http://"))
  }

  func test_파일_주소는_웹_주소가_아니다() throws {
    XCTAssertFalse(SharedLink.isWeb(URL(filePath: "/tmp/photo.jpg")))
    XCTAssertTrue(SharedLink.isWeb(try XCTUnwrap(URL(string: "HTTPS://example.com"))))
  }
}
