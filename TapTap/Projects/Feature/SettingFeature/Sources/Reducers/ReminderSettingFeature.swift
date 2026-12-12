import Foundation

import ComposableArchitecture

import AnalyticsKit
import Shared

@Reducer
public struct ReminderSettingFeature {
  @Dependency(\.analytics) var analytics
  @Dependency(\.reminderClient) var reminderClient

  @ObservableState
  public struct State: Equatable {
    var settings = ReminderSettings()
    var authorization: ReminderAuthorization = .notDetermined
    var nextDate: Date?
    var hasLoaded = false

    var isOn: Bool { settings.isEnabled && authorization == .authorized }
    var needsSystemSetting: Bool { authorization == .denied }

    public init() {}
  }

  public enum Action: Equatable {
    case onAppear
    case becameActive
    case statusLoaded(ReminderStatus)
    case toggled(Bool)
    case permissionAnswered(Bool)
    case weekdaySelected(Int)
    case timeChanged(hour: Int, minute: Int)
    case backButtonTapped

    case delegate(Delegate)
    public enum Delegate: Equatable {
      case route(AppRoute)
    }
  }

  private enum CancelID { case save }

  public init() {}

  public var body: some ReducerOf<Self> {
    Reduce { state, action in
      switch action {
      case .onAppear:
        analytics.track(UsageEvent.screenViewed(.settingReminder))
        return load()

      case .becameActive:
        return load()

      case .statusLoaded(let status):
        state.settings = status.settings
        state.authorization = status.authorization
        state.nextDate = status.nextDate
        state.hasLoaded = true
        return .none

      case .toggled(let isOn):
        guard isOn != state.isOn else { return .none }
        analytics.track(UsageEvent.reminderSettingChanged(field: .onOff))

        guard isOn else {
          state.settings.isEnabled = false
          analytics.setUserProperty(.hasReminder(false))
          return save(state.settings)
        }

        state.settings.isEnabled = true
        guard state.authorization == .notDetermined else {
          analytics.setUserProperty(.hasReminder(true))
          return save(state.settings)
        }
        return .run { [reminderClient] send in
          await send(.permissionAnswered(reminderClient.enable()))
        }

      case .permissionAnswered(let isGranted):
        analytics.track(UsageEvent.reminderPermissionAnswered(isGranted: isGranted))
        analytics.setUserProperty(.hasReminder(isGranted))
        return load()

      case .weekdaySelected(let weekday):
        guard weekday != state.settings.weekday else { return .none }
        state.settings.weekday = weekday
        analytics.track(UsageEvent.reminderSettingChanged(field: .weekday))
        return save(state.settings)

      case let .timeChanged(hour, minute):
        guard hour != state.settings.hour || minute != state.settings.minute else { return .none }
        state.settings.hour = hour
        state.settings.minute = minute
        return .run { [analytics, reminderClient, settings = state.settings] send in
          try await Task.sleep(for: .milliseconds(600))
          analytics.track(UsageEvent.reminderSettingChanged(field: .time))
          await reminderClient.update(settings)
          await send(.statusLoaded(reminderClient.status()))
        }
        .cancellable(id: CancelID.save, cancelInFlight: true)

      case .backButtonTapped:
        return .run { [reminderClient, settings = state.settings, isOn = state.isOn] send in
          if isOn { await reminderClient.update(settings) }
          await send(.delegate(.route(.back)))
        }

      case .delegate:
        return .none
      }
    }
  }

  private func load() -> Effect<Action> {
    .run { [reminderClient] send in
      await send(.statusLoaded(reminderClient.status()))
    }
  }

  private func save(_ settings: ReminderSettings) -> Effect<Action> {
    .run { [reminderClient] send in
      await reminderClient.update(settings)
      await send(.statusLoaded(reminderClient.status()))
    }
    .cancellable(id: CancelID.save, cancelInFlight: true)
  }
}
