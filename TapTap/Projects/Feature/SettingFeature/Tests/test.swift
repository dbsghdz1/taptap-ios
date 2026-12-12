import XCTest

import ComposableArchitecture

import Shared
@testable import SettingFeature

@MainActor
final class ReminderSettingFeatureTests: XCTestCase {
  func test_끄면_설정을_저장하고_꺼진_상태를_보여_준다() async {
    let saved = LockIsolated<[ReminderSettings]>([])
    var state = ReminderSettingFeature.State()
    state.settings = ReminderSettings(isEnabled: true)
    state.authorization = .authorized
    let store = TestStore(initialState: state) { ReminderSettingFeature() } withDependencies: {
      $0.reminderClient.update = { settings in saved.withValue { $0.append(settings) } }
      $0.reminderClient.status = { ReminderStatus(settings: ReminderSettings(), authorization: .authorized) }
    }

    await store.send(.toggled(false)) { $0.settings.isEnabled = false }
    await store.receive(.statusLoaded(ReminderStatus(settings: ReminderSettings(), authorization: .authorized))) {
      $0.hasLoaded = true
    }
    XCTAssertEqual(saved.value, [ReminderSettings(isEnabled: false)])
    XCTAssertFalse(store.state.isOn)
  }

  func test_처음_켜면_iOS_허용을_묻는다() async {
    let on = ReminderStatus(settings: ReminderSettings(isEnabled: true), authorization: .authorized)
    let store = TestStore(initialState: ReminderSettingFeature.State()) { ReminderSettingFeature() } withDependencies: {
      $0.reminderClient.enable = { true }
      $0.reminderClient.status = { on }
    }

    await store.send(.toggled(true)) { $0.settings.isEnabled = true }
    await store.receive(.permissionAnswered(true))
    await store.receive(.statusLoaded(on)) {
      $0.authorization = .authorized
      $0.hasLoaded = true
    }
    XCTAssertTrue(store.state.isOn)
  }

  func test_iOS에서_꺼져_있으면_설정_앱으로_안내한다() async {
    let denied = ReminderStatus(settings: ReminderSettings(isEnabled: true), authorization: .denied)
    let store = TestStore(initialState: ReminderSettingFeature.State()) { ReminderSettingFeature() } withDependencies: {
      $0.reminderClient.status = { denied }
    }

    await store.send(.becameActive)
    await store.receive(.statusLoaded(denied)) {
      $0.settings.isEnabled = true
      $0.authorization = .denied
      $0.hasLoaded = true
    }
    XCTAssertTrue(store.state.needsSystemSetting)
    XCTAssertFalse(store.state.isOn)
  }
}
