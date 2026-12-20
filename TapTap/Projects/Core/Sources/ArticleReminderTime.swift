import Foundation

public enum ArticleReminderOption: String, Equatable, Sendable {
  case tomorrowEvening = "tomorrow_evening"
  case custom
}

public enum ArticleReminderTime {
  public static func tomorrowEvening(from now: Date, calendar: Calendar = .current) -> Date {
    let today = calendar.startOfDay(for: now)
    let tomorrow = calendar.date(byAdding: .day, value: 1, to: today) ?? now.addingTimeInterval(86_400)
    return calendar.date(bySettingHour: 20, minute: 0, second: 0, of: tomorrow) ?? tomorrow
  }

  public static func components(for date: Date, calendar: Calendar = .current) -> DateComponents {
    calendar.dateComponents([.year, .month, .day, .hour, .minute], from: date)
  }

  public static func fireDate(for date: Date, calendar: Calendar = .current) -> Date {
    calendar.date(from: components(for: date, calendar: calendar)) ?? date
  }

  public static func earliestSelectable(after now: Date, calendar: Calendar = .current) -> Date {
    fireDate(for: now, calendar: calendar).addingTimeInterval(60)
  }

  public static func isSelectable(_ date: Date, now: Date, calendar: Calendar = .current) -> Bool {
    fireDate(for: date, calendar: calendar) > now
  }

  public static func leadHours(from now: Date, to date: Date) -> Int {
    max(0, Int((date.timeIntervalSince(now) / 3600).rounded(.up)))
  }

  public static func text(for date: Date, now: Date, calendar: Calendar = .current, locale: Locale = .current) -> String {
    let formatter = DateFormatter()
    formatter.locale = locale
    formatter.calendar = calendar
    formatter.timeZone = calendar.timeZone

    let isThisYear = calendar.component(.year, from: date) == calendar.component(.year, from: now)
    if locale.language.languageCode == "ko" {
      let day = isThisYear ? "M월 d일(E)" : "yyyy년 M월 d일(E)"
      let time = calendar.component(.minute, from: date) == 0 ? "a h시" : "a h:mm"
      formatter.dateFormat = "\(day) \(time)"
    } else {
      formatter.setLocalizedDateFormatFromTemplate(isThisYear ? "MMMEdjm" : "yMMMEdjm")
    }
    return formatter.string(from: date)
  }
}
