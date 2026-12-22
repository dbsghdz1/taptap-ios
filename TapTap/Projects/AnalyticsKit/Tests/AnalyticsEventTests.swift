//
//  AnalyticsEventTests.swift
//  AnalyticsKitTests
//
//  Created by 홍 on 9/5/26.
//

import XCTest

@testable import AnalyticsKit

final class AnalyticsEventTests: XCTestCase {
  func test_전환이벤트_이름이_고정되어_있다() {
    XCTAssertEqual(ConversionEvent.onboardingCompleted.event.name, "onboarding_complete")
    XCTAssertEqual(ConversionEvent.linkSaved(source: .app, hasCategory: true).event.name, "link_save")
    XCTAssertEqual(ConversionEvent.linkOpened(source: .search).event.name, "link_open")
    XCTAssertEqual(ConversionEvent.linkDeleted(count: 1).event.name, "link_delete")
    XCTAssertEqual(ConversionEvent.highlightCreated.event.name, "highlight_create")
    XCTAssertEqual(ConversionEvent.memoSaved(isEdit: false).event.name, "memo_save")
    XCTAssertEqual(ConversionEvent.categoryCreated(totalCount: 3).event.name, "category_create")
    XCTAssertEqual(ConversionEvent.linkMovedToCategory(count: 2).event.name, "link_move_category")
    XCTAssertEqual(
      ConversionEvent.searchSubmitted(queryLength: 3, resultCount: 0).event.name,
      "search_submit"
    )
  }

  func test_링크저장_파라미터() {
    let event = ConversionEvent.linkSaved(source: .safariExtension, hasCategory: false).event

    XCTAssertEqual(event.parameters["link_source"], .string("safari_extension"))
    XCTAssertEqual(event.parameters["has_category"], .bool(false))
  }

  func test_검색이벤트는_검색어_원문을_담지_않는다() {
    let event = ConversionEvent.searchSubmitted(queryLength: 12, resultCount: 4).event

    XCTAssertEqual(event.parameters["query_length"], .string("6-15"))
    XCTAssertEqual(event.parameters["result_count"], .int(4))
    XCTAssertEqual(event.parameters["has_result"], .bool(true))
  }

  func test_결과가_없으면_has_result가_false다() {
    let event = ConversionEvent.searchSubmitted(queryLength: 3, resultCount: 0).event

    XCTAssertEqual(event.parameters["has_result"], .bool(false))
  }

  func test_화면이름은_스네이크케이스로_나간다() {
    XCTAssertEqual(
      UsageEvent.screenViewed(.linkDetail).event.parameters["screen_name"],
      .string("link_detail")
    )
    XCTAssertEqual(UsageEvent.screenViewed(.home).event.name, "screen_view")
  }

  func test_개수는_구간으로_뭉갠다() {
    XCTAssertEqual(AnalyticsValue.countBucket(0), .string("0"))
    XCTAssertEqual(AnalyticsValue.countBucket(4), .string("1-4"))
    XCTAssertEqual(AnalyticsValue.countBucket(19), .string("5-19"))
    XCTAssertEqual(AnalyticsValue.countBucket(50), .string("50+"))
    XCTAssertEqual(AnalyticsValue.countBucket(-1), .string("unknown"))
  }

  func test_GA4로_가는_Bool은_문자열이다() {
    XCTAssertEqual(AnalyticsValue.bool(true).firebaseValue as? String, "true")
    XCTAssertEqual(AnalyticsValue.bool(true).amplitudeValue as? Bool, true)
  }

  func test_첫하이라이트_카드_이벤트_이름() {
    let viewed = UsageEvent.firstHighlightCardViewed(hasLinks: true).event
    XCTAssertEqual(viewed.name, "first_highlight_card_view")
    XCTAssertEqual(viewed.parameters["has_links"], .bool(true))
    XCTAssertEqual(UsageEvent.firstHighlightCardTapped.event.name, "first_highlight_card_tap")
    XCTAssertEqual(UsageEvent.firstHighlightCardDismissed.event.name, "first_highlight_card_dismiss")
  }

  func test_표시_언어_유저프로퍼티() {
    for language in ["ko", "en", "ja", "es", "zh-Hans", "zh-Hant"] {
      XCTAssertEqual(AnalyticsUserProperty.appLanguage(language).name, "app_language")
      XCTAssertEqual(AnalyticsUserProperty.appLanguage(language).value, .string(language))
    }
  }

  func test_확장_활성화_유저프로퍼티() {
    XCTAssertEqual(AnalyticsUserProperty.hasActivatedExtension(true).name, "has_activated_extension")
    XCTAssertEqual(AnalyticsUserProperty.hasActivatedExtension(true).value, .bool(true))
  }

  func test_확장이벤트는_받은_속성에_생긴_시각과_전달_경로를_붙인다() {
    let event = ExtensionEvent(
      name: "highlight_created",
      parameters: ["is_practice": .bool(true), "surface": .string("safari_extension")],
      occurredAt: Date(timeIntervalSince1970: 0),
      deliveredBy: .foreground
    ).event

    XCTAssertEqual(event.name, "highlight_created")
    XCTAssertEqual(event.parameters["is_practice"], .bool(true))
    XCTAssertEqual(event.parameters["surface"], .string("safari_extension"))
    XCTAssertEqual(event.parameters["occurred_at"], .string("1970-01-01T00:00:00Z"))
    XCTAssertEqual(event.parameters["delivered_by"], .string("foreground"))
  }

  func test_글_알림_이벤트_이름이_고정되어_있다() {
    XCTAssertEqual(
      ArticleReminderEvent.pickerViewed(surface: .linkDetail).event.name,
      "article_reminder_picker_view"
    )
    XCTAssertEqual(
      ArticleReminderEvent.permissionAnswered(surface: .linkDetail, isGranted: true).event.name,
      "article_reminder_permission"
    )
    XCTAssertEqual(
      ArticleReminderEvent.set(surface: .linkDetail, option: .custom, leadHours: 1, isChange: false).event.name,
      "article_reminder_set"
    )
    XCTAssertEqual(ArticleReminderEvent.cancelled(surface: .linkDetail).event.name, "article_reminder_cancel")
    XCTAssertEqual(ArticleReminderEvent.opened.event.name, "article_reminder_open")
  }

  func test_글_알림_이벤트는_표에_있는_속성만_싣는다() {
    XCTAssertEqual(
      ArticleReminderEvent.pickerViewed(surface: .shareExtension).event.parameters,
      ["surface": .string("share_extension")]
    )
    XCTAssertEqual(
      ArticleReminderEvent.permissionAnswered(surface: .linkDetail, isGranted: false).event.parameters,
      ["surface": .string("link_detail"), "is_granted": .bool(false)]
    )
    XCTAssertEqual(
      ArticleReminderEvent.set(
        surface: .linkDetail,
        option: .tomorrowEvening,
        leadHours: 27,
        isChange: true
      ).event.parameters,
      [
        "surface": .string("link_detail"),
        "option": .string("tomorrow_evening"),
        "lead_hours": .int(27),
        "is_change": .bool(true)
      ]
    )
    XCTAssertEqual(
      ArticleReminderEvent.set(surface: .linkDetail, option: .custom, leadHours: 1, isChange: false)
        .event.parameters["option"],
      .string("custom")
    )
    XCTAssertEqual(
      ArticleReminderEvent.cancelled(surface: .linkDetail).event.parameters,
      ["surface": .string("link_detail")]
    )
    XCTAssertEqual(ArticleReminderEvent.opened.event.parameters, [:])
  }

  func test_알림으로_연_글은_link_source가_reminder다() {
    XCTAssertEqual(
      ConversionEvent.linkOpened(source: .reminder).event.parameters,
      ["link_source": .string("reminder")]
    )
  }
}
