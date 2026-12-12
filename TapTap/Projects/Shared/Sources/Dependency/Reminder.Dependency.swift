import ComposableArchitecture

public struct ReminderClient: Sendable {
  public var status: @Sendable () async -> ReminderStatus
  public var cardSentence: @Sendable () async -> String?
  public var enable: @Sendable () async -> Bool
  public var decline: @Sendable () async -> Void
  public var update: @Sendable (ReminderSettings) async -> Void
  public var refresh: @Sendable () async -> Int
}

extension ReminderClient: DependencyKey {
  public static let liveValue = Self(
    status: { await ReminderScheduler.shared.status() },
    cardSentence: { await ReminderScheduler.shared.cardSentence() },
    enable: { await ReminderScheduler.shared.enable() },
    decline: { await ReminderScheduler.shared.decline() },
    update: { await ReminderScheduler.shared.update($0) },
    refresh: { await ReminderScheduler.shared.refresh() }
  )

  public static let testValue = Self(
    status: unimplemented(
      "ReminderClient.status",
      placeholder: ReminderStatus(settings: ReminderSettings(), authorization: .notDetermined)
    ),
    cardSentence: unimplemented("ReminderClient.cardSentence", placeholder: nil),
    enable: unimplemented("ReminderClient.enable", placeholder: false),
    decline: unimplemented("ReminderClient.decline"),
    update: unimplemented("ReminderClient.update"),
    refresh: unimplemented("ReminderClient.refresh", placeholder: 0)
  )
}

extension DependencyValues {
  public var reminderClient: ReminderClient {
    get { self[ReminderClient.self] }
    set { self[ReminderClient.self] = newValue }
  }
}
