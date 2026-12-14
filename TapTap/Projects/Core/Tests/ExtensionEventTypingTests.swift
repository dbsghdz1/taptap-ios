import XCTest

@testable import Core

final class ExtensionEventTypingTests: XCTestCase {
  func test_is_practice와_is_edit은_Bool로_바뀐다() {
    let typed = ExtensionEventTyping.typedProperties(["is_practice": "true", "is_edit": "false"])

    XCTAssertEqual(typed["is_practice"], .bool(true))
    XCTAssertEqual(typed["is_edit"], .bool(false))
  }

  func test_text_length와_count는_숫자로_바뀐다() {
    let typed = ExtensionEventTyping.typedProperties(["text_length": "12", "count": "3"])

    XCTAssertEqual(typed["text_length"], .int(12))
    XCTAssertEqual(typed["count"], .int(3))
  }

  func test_글_알림_이벤트의_속성도_타입을_되돌린다() {
    let typed = ExtensionEventTyping.typedProperties([
      "surface": "share_extension",
      "option": ArticleReminderOption.tomorrowEvening.rawValue,
      "lead_hours": "27",
      "is_change": "false",
      "is_granted": "true"
    ])

    XCTAssertEqual(typed["surface"], .string("share_extension"))
    XCTAssertEqual(typed["option"], .string("tomorrow_evening"))
    XCTAssertEqual(typed["lead_hours"], .int(27))
    XCTAssertEqual(typed["is_change"], .bool(false))
    XCTAssertEqual(typed["is_granted"], .bool(true))
    XCTAssertEqual(ArticleReminderOption.custom.rawValue, "custom")
  }

  func test_숫자가_아닌_값은_문자열로_남는다() {
    XCTAssertEqual(ExtensionEventTyping.typedValue(forKey: "count", rawValue: "many"), .string("many"))
  }

  func test_표에_없는_속성은_문자열로_남는다() {
    let typed = ExtensionEventTyping.typedProperties([
      "surface": "safari_extension",
      "has_category": "true",
      "highlight_count": "3"
    ])

    XCTAssertEqual(typed["surface"], .string("safari_extension"))
    XCTAssertEqual(typed["has_category"], .string("true"))
    XCTAssertEqual(typed["highlight_count"], .string("3"))
  }

  func test_생긴_시각은_초_단위_ISO8601이다() {
    XCTAssertEqual(
      ExtensionEventTyping.occurredAtText(Date(timeIntervalSince1970: 0)),
      "1970-01-01T00:00:00Z"
    )
  }

  func test_대기열_항목은_같은_표로_타입을_되돌린다() {
    let queued = QueuedAnalyticsEvent(
      name: "highlight_created",
      properties: ["is_practice": "true", "text_length": "7"],
      occurredAt: Date(timeIntervalSince1970: 0)
    )

    XCTAssertEqual(queued.typedProperties, ["is_practice": .bool(true), "text_length": .int(7)])
    XCTAssertFalse(queued.isSentDirectly)
  }
}
