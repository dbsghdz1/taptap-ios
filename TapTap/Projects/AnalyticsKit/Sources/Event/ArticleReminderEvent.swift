import Foundation

public enum ArticleReminderEvent: AnalyticsEventConvertible, Equatable, Sendable {
  case pickerViewed(surface: Surface)
  case permissionAnswered(surface: Surface, isGranted: Bool)
  case set(surface: Surface, option: Option, leadHours: Int, isChange: Bool)
  case cancelled(surface: Surface)
  case opened

  public enum Surface: String, Equatable, Sendable {
    case shareExtension = "share_extension"
    case linkDetail = "link_detail"
  }

  public enum Option: String, Equatable, Sendable {
    case tomorrowEvening = "tomorrow_evening"
    case custom
  }

  public var event: AnalyticsEvent {
    switch self {
    case .pickerViewed(let surface):
      return AnalyticsEvent(
        name: "article_reminder_picker_view",
        parameters: ["surface": .string(surface.rawValue)]
      )

    case .permissionAnswered(let surface, let isGranted):
      return AnalyticsEvent(
        name: "article_reminder_permission",
        parameters: [
          "surface": .string(surface.rawValue),
          "is_granted": .bool(isGranted)
        ]
      )

    case .set(let surface, let option, let leadHours, let isChange):
      return AnalyticsEvent(
        name: "article_reminder_set",
        parameters: [
          "surface": .string(surface.rawValue),
          "option": .string(option.rawValue),
          "lead_hours": .int(leadHours),
          "is_change": .bool(isChange)
        ]
      )

    case .cancelled(let surface):
      return AnalyticsEvent(
        name: "article_reminder_cancel",
        parameters: ["surface": .string(surface.rawValue)]
      )

    case .opened:
      return AnalyticsEvent(name: "article_reminder_open")
    }
  }
}
