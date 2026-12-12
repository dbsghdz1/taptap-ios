import SwiftData
import XCTest

import ComposableArchitecture

import AnalyticsKit
import Core
import Shared

@testable import HomeFeature

@MainActor
final class HomeFeatureTests: XCTestCase {
  func test_새_설치에서_확장이_동작하기_전이면_카드를_기다린다() async {
    let store = store(needsGuide: true, isActivated: false)

    await store.send(.articlesResponse([])) {
      $0.articleList.hasLoadedArticles = true
      $0.articleList.isWaitingForExtension = true
    }
    await store.receive(.articleList(.checkReminderCard))
    await store.receive(.articleList(.reminderCardLoaded(nil)))
  }

  func test_확장이_동작했으면_카드를_기다리지_않는다() async {
    let store = store(needsGuide: true, isActivated: true)

    await store.send(.articlesResponse([])) {
      $0.articleList.hasLoadedArticles = true
    }
    await store.receive(.articleList(.checkReminderCard))
    await store.receive(.articleList(.reminderCardLoaded(nil)))
  }

  func test_업데이트한_사람은_카드를_기다리지_않는다() async {
    let store = store(needsGuide: false, isActivated: false)

    await store.send(.articlesResponse([])) {
      $0.articleList.hasLoadedArticles = true
    }
    await store.receive(.articleList(.checkReminderCard))
    await store.receive(.articleList(.reminderCardLoaded(nil)))
  }

  func test_확장_신호가_오면_바로_카드를_기다리지_않는다() async {
    var state = HomeFeature.State()
    state.articleList.isWaitingForExtension = true
    let store = TestStore(initialState: state) { HomeFeature() }

    await store.send(.extensionActivated) {
      $0.articleList.isWaitingForExtension = false
    }
  }

  func test_화면_폭이_바뀌면_들고_있던_글을_비우고_화면_진입을_한_번만_센다() async throws {
    let schema = Schema(versionedSchema: TapTapSchemaV2.self)
    let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true, cloudKitDatabase: .none)
    let context = ModelContext(try ModelContainer(for: schema, configurations: [configuration]))
    let events = LockIsolated<[String]>([])
    var state = HomeFeature.State()
    state.articleList.articles = [ArticleItem(urlString: "https://example.com", title: "글")]
    state.articleList.hasLoadedArticles = true
    state.prepareForLayoutChange()

    XCTAssertTrue(state.articleList.articles.isEmpty)
    XCTAssertFalse(state.articleList.hasLoadedArticles)

    let store = TestStore(initialState: state) {
      HomeFeature()
    } withDependencies: {
      $0.swiftDataClient = SwiftDataClient(context: context)
      $0.reminderClient.cardSentence = { nil }
      $0.userDefaultsClient.loadFirstHighlightCardDismissed = { false }
      $0.userDefaultsClient.loadNeedsExtensionGuide = { false }
      $0.analytics.trackEvent = { event in events.withValue { $0.append(event.name) } }
    }
    store.exhaustivity = .off

    await store.send(.onAppear) { $0.isReturningFromLayoutChange = false }
    await store.receive(.articlesResponse([]))
    XCTAssertEqual(events.value, [])

    await store.send(.onAppear)
    await store.receive(.articlesResponse([]))
    XCTAssertEqual(events.value, ["screen_view"])
  }

  private func store(needsGuide: Bool, isActivated: Bool) -> TestStoreOf<HomeFeature> {
    TestStore(initialState: HomeFeature.State()) {
      HomeFeature()
    } withDependencies: {
      $0.userDefaultsClient.loadNeedsExtensionGuide = { needsGuide }
      $0.userDefaultsClient.loadExtensionActivated = { isActivated }
      $0.reminderClient.cardSentence = { nil }
    }
  }
}
