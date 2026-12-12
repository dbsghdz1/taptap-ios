import Foundation
import SwiftData
import UserNotifications

import Core

struct ReminderState: Codable, Equatable {
  var settings = ReminderSettings()
  var enabledAt: Date?
  var hasAnsweredCard = false
  var hasSentFirst = false
  var history: [String: Date] = [:]
  var scheduled: [PlannedReminder] = []
}

public enum ReminderAuthorization: Equatable, Sendable {
  case notDetermined
  case denied
  case authorized
}

public struct ReminderStatus: Equatable, Sendable {
  public var settings: ReminderSettings
  public var authorization: ReminderAuthorization
  public var nextDate: Date?

  public init(settings: ReminderSettings, authorization: ReminderAuthorization, nextDate: Date? = nil) {
    self.settings = settings
    self.authorization = authorization
    self.nextDate = nextDate
  }
}

actor ReminderScheduler {
  static let shared = ReminderScheduler()

  private let defaults = UserDefaults.standard
  private let stateKey = "reminderState"
  private let planner = ReminderPlanner()
  private var center: UNUserNotificationCenter { .current() }

  private static let identifiers = (0..<ReminderPlanner.maximumCount).map { "reminder-\($0)" }

  func status() async -> ReminderStatus {
    let state = loadState()
    let authorization = await authorization()
    return ReminderStatus(
      settings: state.settings,
      authorization: authorization,
      nextDate: authorization == .authorized ? state.scheduled.map(\.date).filter { $0 > Date() }.min() : nil
    )
  }

  func cardSentence() async -> String? {
    let state = loadState()
    guard !state.hasAnsweredCard, !state.settings.isEnabled, await authorization() != .denied else { return nil }
    return loadSentences().max { $0.createdAt < $1.createdAt }?.text
  }

  func decline() {
    var state = loadState()
    state.hasAnsweredCard = true
    save(state)
  }

  func enable() async -> Bool {
    let isGranted = (try? await center.requestAuthorization(options: [.alert, .sound])) ?? false
    var state = loadState()
    state.hasAnsweredCard = true
    if isGranted {
      state.settings.isEnabled = true
      state.enabledAt = Date()
    }
    save(state)
    _ = await refresh()
    return isGranted
  }

  func update(_ settings: ReminderSettings) async {
    var state = loadState()
    if settings.isEnabled, !state.settings.isEnabled {
      state.enabledAt = Date()
    }
    state.settings = settings
    state.hasAnsweredCard = true
    save(state)
    _ = await refresh()
  }

  func refresh() async -> Int {
    let isAuthorized = await authorization() == .authorized
    var state = loadState()
    let now = Date()

    let due = isAuthorized ? state.scheduled.filter { $0.date <= now } : []
    for reminder in due {
      state.history[reminder.sentenceID] = reminder.date
      if reminder.kind == .first { state.hasSentFirst = true }
    }

    state.scheduled = isAuthorized
      ? planner.plan(
        sentences: state.settings.isEnabled ? loadSentences() : [],
        settings: state.settings,
        enabledAt: state.enabledAt ?? now,
        hasSentFirst: state.hasSentFirst,
        history: state.history,
        now: now
      )
      : []
    save(state)

    center.removePendingNotificationRequests(withIdentifiers: Self.identifiers)
    for (identifier, reminder) in zip(Self.identifiers, state.scheduled) {
      do {
        try await center.add(request(for: reminder, identifier: identifier))
      } catch {
        print("schedule reminder failed: \(error)")
      }
    }
    return due.count
  }

  private func request(for reminder: PlannedReminder, identifier: String) -> UNNotificationRequest {
    let content = UNMutableNotificationContent()
    content.title = reminder.title
    content.body = reminder.body
    content.sound = .default
    content.threadIdentifier = "reminder"
    content.userInfo = ReminderRequest(articleID: reminder.articleID, kind: reminder.kind).userInfo

    let components = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: reminder.date)
    let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
    return UNNotificationRequest(identifier: identifier, content: content, trigger: trigger)
  }

  private func authorization() async -> ReminderAuthorization {
    switch await center.notificationSettings().authorizationStatus {
    case .notDetermined: return .notDetermined
    case .denied: return .denied
    default: return .authorized
    }
  }

  private func loadSentences() -> [ReminderSentence] {
    let context = ModelContext(AppGroupContainer.shared)
    let highlights = (try? context.fetch(FetchDescriptor<HighlightItem>())) ?? []
    return highlights.compactMap { highlight in
      let text = highlight.sentence.trimmingCharacters(in: .whitespacesAndNewlines)
      guard let articleID = highlight.link?.id, !text.isEmpty else { return nil }
      return ReminderSentence(id: highlight.id, text: text, articleID: articleID, createdAt: highlight.createdAt)
    }
  }

  private func loadState() -> ReminderState {
    guard let data = defaults.data(forKey: stateKey) else { return ReminderState() }
    return (try? JSONDecoder().decode(ReminderState.self, from: data)) ?? ReminderState()
  }

  private func save(_ state: ReminderState) {
    guard let data = try? JSONEncoder().encode(state) else { return }
    defaults.set(data, forKey: stateKey)
  }
}
