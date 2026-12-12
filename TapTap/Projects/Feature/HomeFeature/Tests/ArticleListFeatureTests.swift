import Foundation
import XCTest

import ComposableArchitecture

import Shared

import AnalyticsKit
import Core
@testable import HomeFeature

@MainActor
final class ArticleListFeatureTests: XCTestCase {
  func test_목록을_읽기_전에는_첫하이라이트_카드가_보이지_않는다() {
    var state = ArticleListFeature.State()
    XCTAssertFalse(state.isFirstHighlightCardVisible)

    state.hasLoadedArticles = true
    XCTAssertTrue(state.isFirstHighlightCardVisible)

    state.isFirstHighlightCardDismissed = true
    XCTAssertFalse(state.isFirstHighlightCardVisible)
  }

  func test_글이_있으면_확장을_기다리는_새_설치에서만_카드가_보인다() {
    var state = loadedState()
    state.articles = [ArticleItem(urlString: "https://example.com", title: "글")]
    XCTAssertFalse(state.isFirstHighlightCardVisible)

    state.isWaitingForExtension = true
    XCTAssertTrue(state.isFirstHighlightCardVisible)

    state.isFirstHighlightCardDismissed = true
    XCTAssertFalse(state.isFirstHighlightCardVisible)
  }

  func test_글이_있는_홈의_카드_진입은_has_links가_true다() async {
    let hasLinks = LockIsolated<[AnalyticsValue?]>([])
    var state = loadedState()
    state.articles = [ArticleItem(urlString: "https://example.com", title: "글")]
    state.isWaitingForExtension = true
    var analytics = AnalyticsClient.testValue
    analytics.trackEvent = { event in
      hasLinks.withValue { $0.append(event.parameters["has_links"]) }
    }
    let store = TestStore(initialState: state) {
      ArticleListFeature()
    } withDependencies: { [analytics] in
      $0.analytics = analytics
    }

    await store.send(.firstHighlightCardAppeared) {
      $0.hasTrackedFirstHighlightCardView = true
    }

    XCTAssertEqual(hasLinks.value, [.bool(true)])
  }

  func test_카드_진입_이벤트는_한_번만_나간다() async {
    let tracked = LockIsolated<[String]>([])
    let store = TestStore(initialState: loadedState()) {
      ArticleListFeature()
    } withDependencies: {
      $0.analytics = recordingAnalytics(tracked)
    }

    await store.send(.firstHighlightCardAppeared) {
      $0.hasTrackedFirstHighlightCardView = true
    }
    await store.send(.firstHighlightCardAppeared)

    XCTAssertEqual(tracked.value, ["first_highlight_card_view"])
  }

  func test_카드를_닫으면_닫은_상태를_저장한다() async {
    let tracked = LockIsolated<[String]>([])
    let saved = LockIsolated(false)
    let store = TestStore(initialState: loadedState()) {
      ArticleListFeature()
    } withDependencies: {
      $0.analytics = recordingAnalytics(tracked)
      $0.userDefaultsClient.saveFirstHighlightCardDismissed = { saved.setValue(true) }
    }

    await store.send(.firstHighlightCardCloseTapped) {
      $0.isFirstHighlightCardDismissed = true
    }

    XCTAssertTrue(saved.value)
    XCTAssertEqual(tracked.value, ["first_highlight_card_dismiss"])
  }

  func test_카드를_누르면_Safari_주소로_연습용_글을_연다() async {
    let tracked = LockIsolated<[String]>([])
    let opened = LockIsolated<[String]>([])
    let store = TestStore(initialState: loadedState()) {
      ArticleListFeature()
    } withDependencies: {
      $0.analytics = recordingAnalytics(tracked)
      $0.openURL = OpenURLEffect { url in
        opened.withValue { $0.append(url.absoluteString) }
        return true
      }
    }

    await store.send(.firstHighlightCardTapped)
    await store.finish()

    XCTAssertEqual(opened.value, ["x-safari-https://dbsghdz1.github.io/taptap-docs/practice/"])
    XCTAssertEqual(tracked.value, ["first_highlight_card_tap"])
  }

  func test_Safari_주소가_열리지_않으면_https로_다시_연다() async {
    let opened = LockIsolated<[String]>([])
    let store = TestStore(initialState: loadedState()) {
      ArticleListFeature()
    } withDependencies: {
      $0.openURL = OpenURLEffect { url in
        opened.withValue { $0.append(url.absoluteString) }
        return url.scheme == "https"
      }
    }

    await store.send(.firstHighlightCardTapped)
    await store.finish()

    XCTAssertEqual(
      opened.value,
      [
        "x-safari-https://dbsghdz1.github.io/taptap-docs/practice/",
        "https://dbsghdz1.github.io/taptap-docs/practice/"
      ]
    )
  }

  private func loadedState() -> ArticleListFeature.State {
    var state = ArticleListFeature.State()
    state.hasLoadedArticles = true
    return state
  }

  private func recordingAnalytics(_ tracked: LockIsolated<[String]>) -> AnalyticsClient {
    var client = AnalyticsClient.testValue
    client.trackEvent = { event in
      tracked.withValue { $0.append(event.name) }
    }
    return client
  }

  func test_남긴_문장이_있으면_알림_카드가_그_문장을_보여_준다() async {
    var state = ArticleListFeature.State()
    state.articles = [ArticleItem(urlString: "https://example.com", title: "글")]
    state.hasLoadedArticles = true
    let store = TestStore(initialState: state) { ArticleListFeature() } withDependencies: {
      $0.reminderClient.cardSentence = { "남긴 문장" }
    }

    await store.send(.checkReminderCard)
    await store.receive(.reminderCardLoaded("남긴 문장")) {
      $0.reminderCard = .question(sentence: "남긴 문장")
    }
    XCTAssertTrue(store.state.isReminderCardVisible)
  }

  func test_첫하이라이트_카드가_보이면_알림_카드는_숨는다() {
    var state = ArticleListFeature.State()
    state.hasLoadedArticles = true
    state.reminderCard = .question(sentence: "남긴 문장")

    XCTAssertTrue(state.isFirstHighlightCardVisible)
    XCTAssertFalse(state.isReminderCardVisible)
  }

  func test_좋아요를_누르고_허용하면_다음_알림_날짜를_보여_준다() async {
    let events = LockIsolated<[String]>([])
    let calendar = Calendar.current
    let date = calendar.date(from: DateComponents(year: 2026, month: 12, day: 15, hour: 20))!
    var state = ArticleListFeature.State()
    state.reminderCard = .question(sentence: "남긴 문장")
    let store = TestStore(initialState: state) { ArticleListFeature() } withDependencies: {
      $0.reminderClient.enable = { true }
      $0.reminderClient.status = {
        ReminderStatus(settings: ReminderSettings(isEnabled: true), authorization: .authorized, nextDate: date)
      }
      $0.analytics.trackEvent = { event in events.withValue { $0.append(event.name) } }
    }

    await store.send(.reminderCardAnswered(true))
    await store.receive(.reminderPermissionAnswered(isGranted: true, dateText: "12월 15일 저녁 8시")) {
      $0.reminderCard = .scheduled(dateText: "12월 15일 저녁 8시")
    }
    XCTAssertEqual(events.value, ["reminder_card_answer", "reminder_permission"])
  }

  func test_허용하지_않으면_알림_카드가_사라진다() async {
    var state = ArticleListFeature.State()
    state.reminderCard = .question(sentence: "남긴 문장")
    let store = TestStore(initialState: state) { ArticleListFeature() } withDependencies: {
      $0.reminderClient.enable = { false }
      $0.reminderClient.status = { ReminderStatus(settings: ReminderSettings(), authorization: .denied) }
    }

    await store.send(.reminderCardAnswered(true))
    await store.receive(.reminderPermissionAnswered(isGranted: false, dateText: nil)) {
      $0.reminderCard = nil
    }
  }

  func test_괜찮아요를_누르면_다시_묻지_않게_저장한다() async {
    let hasDeclined = LockIsolated(false)
    var state = ArticleListFeature.State()
    state.reminderCard = .question(sentence: "남긴 문장")
    let store = TestStore(initialState: state) { ArticleListFeature() } withDependencies: {
      $0.reminderClient.decline = { hasDeclined.setValue(true) }
    }

    await store.send(.reminderCardAnswered(false)) { $0.reminderCard = nil }
    await store.finish()
    XCTAssertTrue(hasDeclined.value)
  }
}
