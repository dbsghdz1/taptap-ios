import Foundation
import XCTest

import ComposableArchitecture

import AnalyticsKit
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
}
