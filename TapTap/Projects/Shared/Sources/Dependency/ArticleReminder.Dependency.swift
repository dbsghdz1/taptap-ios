import Foundation
import UIKit

import ComposableArchitecture

import Core

public struct ArticleReminderClient: Sendable {
  public var isDenied: @Sendable () async -> Bool
  public var authorize: @Sendable () async -> ArticleReminder.Authorization
  public var schedule: @Sendable (_ articleID: String, _ title: String, _ date: Date) async -> Bool
  public var cancel: @Sendable (_ articleIDs: [String]) async -> Void
  public var scheduledDate: @Sendable (_ articleID: String) async -> Date?
  public var openSettings: @Sendable () async -> Void

  public init(
    isDenied: @escaping @Sendable () async -> Bool,
    authorize: @escaping @Sendable () async -> ArticleReminder.Authorization,
    schedule: @escaping @Sendable (_ articleID: String, _ title: String, _ date: Date) async -> Bool,
    cancel: @escaping @Sendable (_ articleIDs: [String]) async -> Void,
    scheduledDate: @escaping @Sendable (_ articleID: String) async -> Date?,
    openSettings: @escaping @Sendable () async -> Void
  ) {
    self.isDenied = isDenied
    self.authorize = authorize
    self.schedule = schedule
    self.cancel = cancel
    self.scheduledDate = scheduledDate
    self.openSettings = openSettings
  }
}

extension ArticleReminderClient: DependencyKey {
  public static let liveValue = Self(
    isDenied: { await ArticleReminder.isDenied() },
    authorize: { await ArticleReminder.authorize() },
    schedule: { await ArticleReminder.schedule(articleID: $0, title: $1, date: $2) },
    cancel: { ArticleReminder.cancel(articleIDs: $0) },
    scheduledDate: { await ArticleReminder.scheduledDate(articleID: $0) },
    openSettings: { await openNotificationSettings() }
  )

  public static let testValue = Self(
    isDenied: unimplemented("ArticleReminderClient.isDenied", placeholder: false),
    authorize: unimplemented(
      "ArticleReminderClient.authorize",
      placeholder: ArticleReminder.Authorization(isGranted: false, didPrompt: false)
    ),
    schedule: unimplemented("ArticleReminderClient.schedule", placeholder: false),
    cancel: unimplemented("ArticleReminderClient.cancel"),
    scheduledDate: unimplemented("ArticleReminderClient.scheduledDate", placeholder: nil),
    openSettings: unimplemented("ArticleReminderClient.openSettings")
  )

  public static let previewValue = Self(
    isDenied: { false },
    authorize: { ArticleReminder.Authorization(isGranted: true, didPrompt: false) },
    schedule: { _, _, _ in true },
    cancel: { _ in },
    scheduledDate: { _ in nil },
    openSettings: {}
  )

  @MainActor
  private static func openNotificationSettings() async {
    guard let url = URL(string: UIApplication.openNotificationSettingsURLString) else { return }
    await UIApplication.shared.open(url)
  }
}

extension DependencyValues {
  public var articleReminder: ArticleReminderClient {
    get { self[ArticleReminderClient.self] }
    set { self[ArticleReminderClient.self] = newValue }
  }
}
