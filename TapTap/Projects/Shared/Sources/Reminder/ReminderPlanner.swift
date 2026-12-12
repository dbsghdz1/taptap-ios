import Foundation

public struct ReminderSettings: Codable, Equatable, Sendable {
  public var isEnabled: Bool
  public var weekday: Int
  public var hour: Int
  public var minute: Int

  public init(isEnabled: Bool = false, weekday: Int = 1, hour: Int = 20, minute: Int = 0) {
    self.isEnabled = isEnabled
    self.weekday = weekday
    self.hour = hour
    self.minute = minute
  }
}

public struct ReminderSentence: Equatable, Sendable {
  public let id: String
  public let text: String
  public let articleID: String
  public let createdAt: Date

  public init(id: String, text: String, articleID: String, createdAt: Date) {
    self.id = id
    self.text = text
    self.articleID = articleID
    self.createdAt = createdAt
  }
}

public struct PlannedReminder: Codable, Equatable, Sendable {
  public enum Kind: String, Codable, Sendable {
    case first
    case weekly
  }

  public let kind: Kind
  public let sentenceID: String
  public let articleID: String
  public let date: Date
  public let title: String
  public let body: String
}

public struct ReminderPlanner: Sendable {
  public static let maximumCount = 4
  public static let daysBeforeFirst = 3
  public static let daysBetween = 7
  public static let daysBeforeRepeat = 56
  static let maximumLength = 180

  private let calendar: Calendar

  public init(calendar: Calendar = .current) {
    self.calendar = calendar
  }

  public func plan(
    sentences: [ReminderSentence],
    settings: ReminderSettings,
    enabledAt: Date,
    hasSentFirst: Bool,
    history: [String: Date],
    now: Date
  ) -> [PlannedReminder] {
    guard settings.isEnabled, !sentences.isEmpty else { return [] }

    var shownAt = history
    var plans: [PlannedReminder] = []

    if !hasSentFirst,
       let date = firstDate(settings: settings, enabledAt: enabledAt, now: now),
       let sentence = latestSentence(in: sentences, before: date) {
      plans.append(reminder(.first, sentence: sentence, date: date))
      shownAt[sentence.id] = date
    }

    var date = firstWeeklyDate(settings: settings, after: [now] + shownAt.values)
    while plans.count < Self.maximumCount, let current = date {
      guard let sentence = nextSentence(in: sentences, shownAt: shownAt, on: current) else { break }
      plans.append(reminder(.weekly, sentence: sentence, date: current))
      shownAt[sentence.id] = current
      date = calendar.date(byAdding: .day, value: Self.daysBetween, to: current)
    }

    return plans
  }

  public func firstDate(settings: ReminderSettings, enabledAt: Date, now: Date) -> Date? {
    let planned = dateAtSettingTime(settings, daysAfter: Self.daysBeforeFirst, from: enabledAt)
    if let planned, planned > now { return planned }

    let today = dateAtSettingTime(settings, daysAfter: 0, from: now)
    if let today, today > now { return today }
    return dateAtSettingTime(settings, daysAfter: 1, from: now)
  }

  private func firstWeeklyDate(settings: ReminderSettings, after dates: [Date]) -> Date? {
    guard let latest = dates.max(),
          let earliest = calendar.date(
            byAdding: .day,
            value: Self.daysBetween,
            to: calendar.startOfDay(for: latest)
          )
    else { return nil }

    return (0..<7).lazy
      .compactMap { self.dateAtSettingTime(settings, daysAfter: $0, from: earliest) }
      .first { self.calendar.component(.weekday, from: $0) == settings.weekday }
  }

  private func dateAtSettingTime(_ settings: ReminderSettings, daysAfter days: Int, from date: Date) -> Date? {
    guard let day = calendar.date(byAdding: .day, value: days, to: calendar.startOfDay(for: date)) else { return nil }
    return calendar.date(bySettingHour: settings.hour, minute: settings.minute, second: 0, of: day)
  }

  private func latestSentence(in sentences: [ReminderSentence], before date: Date) -> ReminderSentence? {
    let newestFirst = sentences.sorted { $0.createdAt > $1.createdAt }
    return newestFirst.first { daysSince($0.createdAt, until: date) >= Self.daysBeforeFirst - 1 } ?? newestFirst.first
  }

  private func nextSentence(
    in sentences: [ReminderSentence],
    shownAt: [String: Date],
    on date: Date
  ) -> ReminderSentence? {
    sentences
      .filter { sentence in
        guard let shown = shownAt[sentence.id] else { return true }
        return daysSince(shown, until: date) >= Self.daysBeforeRepeat
      }
      .min { left, right in
        switch (shownAt[left.id], shownAt[right.id]) {
        case (nil, .some): return true
        case (.some, nil): return false
        case let (.some(leftDate), .some(rightDate)) where leftDate != rightDate: return leftDate < rightDate
        default: return left.createdAt < right.createdAt
        }
      }
  }

  private func reminder(_ kind: PlannedReminder.Kind, sentence: ReminderSentence, date: Date) -> PlannedReminder {
    PlannedReminder(
      kind: kind,
      sentenceID: sentence.id,
      articleID: sentence.articleID,
      date: date,
      title: title(days: daysSince(sentence.createdAt, until: date)),
      body: "「\(shortened(sentence.text))」"
    )
  }

  private func title(days: Int) -> String {
    switch days {
    case ..<1: return "오늘 남긴 문장"
    case ..<14: return "\(days)일 전에 남긴 문장"
    case ..<60: return "\(days / 7)주 전에 남긴 문장"
    case ..<365: return "\(days / 30)달 전에 남긴 문장"
    default: return "\(days / 365)년 전에 남긴 문장"
    }
  }

  private func shortened(_ text: String) -> String {
    let line = text.split(whereSeparator: \.isWhitespace).joined(separator: " ")
    guard line.count > Self.maximumLength else { return line }
    return line.prefix(Self.maximumLength).trimmingCharacters(in: .whitespaces) + "…"
  }

  private func daysSince(_ start: Date, until end: Date) -> Int {
    calendar.dateComponents(
      [.day],
      from: calendar.startOfDay(for: start),
      to: calendar.startOfDay(for: end)
    ).day ?? 0
  }
}
