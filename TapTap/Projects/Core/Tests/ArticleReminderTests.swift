import XCTest

@testable import Core

final class ArticleReminderTests: XCTestCase {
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
