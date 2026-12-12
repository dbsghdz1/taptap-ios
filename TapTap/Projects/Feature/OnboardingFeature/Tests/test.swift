import XCTest

import ComposableArchitecture

import AnalyticsKit
import Shared
@testable import OnboardingFeature

@MainActor
final class OnboardingSafariSettingFeatureTests: XCTestCase {
  func test_확장을_켜고_돌아오면_다음_단계로_넘어간다() async {
    let (store, events) = makeStore(opensDirectly: true, isEnabled: true)
    XCTAssertFalse(store.state.showsFullPath)

    await store.send(.settingButtonTapped) { $0.hasOpenedSettings = true }
    await store.send(.returnedFromSettings)
    await store.receive(.extensionStateChecked(true))
    await store.receive(.delegate(.route(.onboardingHighlightMemo)))
    XCTAssertEqual(events.value, ["extension_setting_return"])
  }

  func test_켜지_않고_돌아오면_알리고_전체_길을_보여_준다() async {
    let (store, _) = makeStore(opensDirectly: true, isEnabled: false)

    await store.send(.settingButtonTapped) { $0.hasOpenedSettings = true }
    await store.send(.returnedFromSettings)
    await store.receive(.extensionStateChecked(false)) {
      $0.hasOpenedSettings = false
      $0.showsFullPath = true
      $0.isAlert = true
    }
  }

  func test_상태를_알_수_없는_버전에서는_돌아오면_다음_단계로_넘어간다() async {
    let (store, events) = makeStore(opensDirectly: false, isEnabled: nil)
    XCTAssertTrue(store.state.showsFullPath)

    await store.send(.settingsOpened) { $0.hasOpenedSettings = true }
    await store.send(.returnedFromSettings)
    await store.receive(.extensionStateChecked(nil))
    await store.receive(.delegate(.route(.onboardingHighlightMemo)))
    XCTAssertEqual(events.value, [])
  }

  private func makeStore(
    opensDirectly: Bool,
    isEnabled: Bool?
  ) -> (TestStoreOf<OnboardingSafariSettingFeature>, LockIsolated<[String]>) {
    let events = LockIsolated<[String]>([])
    let store = withDependencies {
      $0.safariExtensionClient.opensSettingsDirectly = { opensDirectly }
    } operation: {
      TestStore(initialState: OnboardingSafariSettingFeature.State()) {
        OnboardingSafariSettingFeature()
      } withDependencies: {
        $0.safariExtensionClient.openSettings = {}
        $0.safariExtensionClient.isEnabled = { isEnabled }
        $0.analytics.trackEvent = { event in events.withValue { $0.append(event.name) } }
      }
    }
    return (store, events)
  }
}
