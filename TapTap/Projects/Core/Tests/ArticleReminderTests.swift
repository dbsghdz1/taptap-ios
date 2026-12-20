import XCTest

@testable import Core

final class ArticleReminderTests: XCTestCase {
  func test_알림_제목은_글_제목이고_제목이_비면_사이트_주소다() {
    XCTAssertEqual(
      ArticleReminder.title(for: " 공릉동 커피축제\n", urlString: "https://example.com/a"),
      "공릉동 커피축제"
    )
    XCTAssertEqual(
      ArticleReminder.title(for: "", urlString: "https://www.rfc-editor.org/rfc/rfc2606.html"),
      "www.rfc-editor.org"
    )
    XCTAssertEqual(ArticleReminder.title(for: "  ", urlString: "주소가 아닌 글"), "주소가 아닌 글")
  }

  func test_예약_식별자는_글_id로_만든다() {
    XCTAssertEqual(ArticleReminder.identifier(for: "abc-123"), "article-reminder-abc-123")
  }

  func test_알림에_실은_글_id를_되읽는다() {
    let userInfo: [AnyHashable: Any] = ArticleReminder.userInfo(for: "abc-123")

    XCTAssertEqual(ArticleReminder.articleID(from: userInfo), "abc-123")
  }

  func test_알림에는_글_id만_싣는다() {
    XCTAssertEqual(ArticleReminder.userInfo(for: "abc-123"), ["articleID": "abc-123"])
  }

  func test_글_id가_없는_알림은_글을_찾지_않는다() {
    XCTAssertNil(ArticleReminder.articleID(from: ["kind": "highlight"]))
    XCTAssertNil(ArticleReminder.articleID(from: ["articleID": 12]))
  }
}
