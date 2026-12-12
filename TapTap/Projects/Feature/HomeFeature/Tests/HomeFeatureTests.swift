import XCTest

import ComposableArchitecture

@testable import HomeFeature

@MainActor
final class HomeFeatureTests: XCTestCase {
  func test_새_설치에서_확장이_동작하기_전이면_카드를_기다린다() async {
    let store = store(needsGuide: true, isActivated: false)

    await store.send(.articlesResponse([])) {
      $0.articleList.hasLoadedArticles = true
      $0.articleList.isWaitingForExtension = true
    }
  }

  func test_확장이_동작했으면_카드를_기다리지_않는다() async {
    let store = store(needsGuide: true, isActivated: true)

    await store.send(.articlesResponse([])) {
      $0.articleList.hasLoadedArticles = true
    }
  }

  func test_업데이트한_사람은_카드를_기다리지_않는다() async {
    let store = store(needsGuide: false, isActivated: false)

    await store.send(.articlesResponse([])) {
      $0.articleList.hasLoadedArticles = true
    }
  }

  func test_확장_신호가_오면_바로_카드를_기다리지_않는다() async {
    var state = HomeFeature.State()
    state.articleList.isWaitingForExtension = true
    let store = TestStore(initialState: state) { HomeFeature() }

    await store.send(.extensionActivated) {
      $0.articleList.isWaitingForExtension = false
    }
  }

  private func store(needsGuide: Bool, isActivated: Bool) -> TestStoreOf<HomeFeature> {
    TestStore(initialState: HomeFeature.State()) {
      HomeFeature()
    } withDependencies: {
      $0.userDefaultsClient.loadNeedsExtensionGuide = { needsGuide }
      $0.userDefaultsClient.loadExtensionActivated = { isActivated }
    }
  }
}
