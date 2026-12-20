#if os(iOS)
import Foundation
import UserNotifications

public enum ArticleReminder {
  public struct Authorization: Equatable, Sendable {
    public let isGranted: Bool
    public let didPrompt: Bool

    public init(isGranted: Bool, didPrompt: Bool) {
      self.isGranted = isGranted
      self.didPrompt = didPrompt
    }
  }

  public static func identifier(for articleID: String) -> String {
    "article-reminder-\(articleID)"
  }

  public static func userInfo(for articleID: String) -> [String: String] {
    ["articleID": articleID]
  }

  public static func articleID(from userInfo: [AnyHashable: Any]) -> String? {
    userInfo["articleID"] as? String
  }

  public static func title(for title: String, urlString: String) -> String {
    let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
    guard trimmed.isEmpty else { return trimmed }
    return URL(string: urlString)?.host ?? urlString
  }

  public static func isDenied() async -> Bool {
    await UNUserNotificationCenter.current().notificationSettings().authorizationStatus == .denied
  }

  public static func authorize() async -> Authorization {
    let center = UNUserNotificationCenter.current()

    switch await center.notificationSettings().authorizationStatus {
    case .authorized, .provisional, .ephemeral:
      return Authorization(isGranted: true, didPrompt: false)
    case .notDetermined:
      let isGranted = (try? await center.requestAuthorization(options: [.alert, .sound])) ?? false
      return Authorization(isGranted: isGranted, didPrompt: true)
    default:
      return Authorization(isGranted: false, didPrompt: false)
    }
  }

  public static func schedule(articleID: String, title: String, date: Date) async -> Bool {
    guard ArticleReminderTime.isSelectable(date, now: Date()) else { return false }

    let content = UNMutableNotificationContent()
    content.title = title
    content.body = String(localized: "You wanted to revisit this article.")
    content.sound = .default
    content.userInfo = userInfo(for: articleID)

    let request = UNNotificationRequest(
      identifier: identifier(for: articleID),
      content: content,
      trigger: UNCalendarNotificationTrigger(
        dateMatching: ArticleReminderTime.components(for: date),
        repeats: false
      )
    )

    do {
      try await UNUserNotificationCenter.current().add(request)
      return true
    } catch {
      return false
    }
  }

  public static func cancel(articleIDs: [String]) {
    guard !articleIDs.isEmpty else { return }
    let identifiers = articleIDs.map(identifier(for:))
    let center = UNUserNotificationCenter.current()
    center.removePendingNotificationRequests(withIdentifiers: identifiers)
    center.removeDeliveredNotifications(withIdentifiers: identifiers)
  }

  public static func scheduledDate(articleID: String) async -> Date? {
    let target = identifier(for: articleID)
    let requests = await UNUserNotificationCenter.current().pendingNotificationRequests()

    return requests
      .first { $0.identifier == target }
      .flatMap { ($0.trigger as? UNCalendarNotificationTrigger)?.nextTriggerDate() }
  }
}
#endif
