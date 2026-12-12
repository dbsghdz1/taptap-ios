import XCTest

@testable import Shared

final class ReminderPlannerTests: XCTestCase {
  private var calendar = Calendar(identifier: .gregorian)
  private var planner: ReminderPlanner { ReminderPlanner(calendar: calendar) }
  private let settings = ReminderSettings(isEnabled: true, weekday: 1, hour: 20)

  override func setUp() {
    calendar.timeZone = TimeZone(identifier: "Asia/Seoul")!
  }

  func test_허용한_날의_3일_뒤_저녁_8시에_첫_알림을_보낸다() {
    let plans = plan([sentence("a", "2026-12-14 10:00")], enabledAt: "2026-12-14 10:05", now: "2026-12-14 10:05")

    XCTAssertEqual(plans.map(\.kind), [.first])
    XCTAssertEqual(text(plans[0].date), "2026-12-17 20:00")
    XCTAssertEqual(plans[0].title, "3일 전에 남긴 문장")
    XCTAssertEqual(plans[0].body, "「문장 a」")
  }

  func test_다음부터는_고른_요일에_전에_남긴_다른_문장을_보낸다() {
    let sentences = [
      sentence("new", "2026-12-14 10:00"),
      sentence("old", "2026-10-01 10:00"),
      sentence("middle", "2026-11-20 10:00")
    ]
    let plans = plan(sentences, enabledAt: "2026-12-14 10:05", now: "2026-12-14 10:05")

    XCTAssertEqual(plans.map(\.sentenceID), ["new", "old", "middle"])
    XCTAssertEqual(plans.map { text($0.date) }, ["2026-12-17 20:00", "2026-12-27 20:00", "2027-01-03 20:00"])
    XCTAssertEqual(plans[1].title, "2달 전에 남긴 문장")
  }

  func test_앱을_연_지_7일이_안_된_주는_건너뛴다() {
    let plans = plan(
      [sentence("a", "2026-12-01 10:00"), sentence("b", "2026-12-02 10:00")],
      enabledAt: "2026-12-01 10:00",
      now: "2026-12-16 09:00",
      hasSentFirst: true,
      history: ["a": "2026-12-04 20:00"]
    )

    XCTAssertEqual(plans.map { text($0.date) }, ["2026-12-27 20:00"])
    XCTAssertEqual(plans.map(\.sentenceID), ["b"])
  }

  func test_앱을_열지_않으면_네_번까지만_보낸다() {
    let sentences = (1...9).map { sentence("\($0)", "2026-11-0\($0) 10:00") }
    let plans = plan(sentences, enabledAt: "2026-12-14 10:00", now: "2026-12-14 10:00")

    XCTAssertEqual(plans.count, 4)
    XCTAssertEqual(Set(plans.map(\.sentenceID)).count, 4)
  }

  func test_같은_문장은_8주_안에_다시_보내지_않는다() {
    let recent = plan(
      [sentence("a", "2026-12-01 10:00")],
      enabledAt: "2026-12-01 10:00",
      now: "2026-12-20 10:00",
      hasSentFirst: true,
      history: ["a": "2026-12-04 20:00"]
    )
    XCTAssertEqual(recent, [])

    let later = plan(
      [sentence("a", "2026-12-01 10:00")],
      enabledAt: "2026-12-01 10:00",
      now: "2027-01-25 10:00",
      hasSentFirst: true,
      history: ["a": "2026-12-04 20:00"]
    )
    XCTAssertEqual(later.map { text($0.date) }, ["2027-02-07 20:00"])
  }

  func test_첫_알림_시각이_지났는데_보내지_못했으면_가장_가까운_저녁에_보낸다() {
    let morning = plan([sentence("a", "2026-12-01 10:00")], enabledAt: "2026-12-01 10:00", now: "2026-12-10 09:00")
    XCTAssertEqual(morning.first.map { text($0.date) }, "2026-12-10 20:00")

    let night = plan([sentence("a", "2026-12-01 10:00")], enabledAt: "2026-12-01 10:00", now: "2026-12-10 21:00")
    XCTAssertEqual(night.first.map { text($0.date) }, "2026-12-11 20:00")
  }

  func test_꺼져_있거나_남긴_문장이_없으면_보내지_않는다() {
    var off = settings
    off.isEnabled = false
    XCTAssertEqual(plan([sentence("a", "2026-12-14 10:00")], settings: off, enabledAt: "2026-12-14 10:00", now: "2026-12-14 10:00"), [])
    XCTAssertEqual(plan([], enabledAt: "2026-12-14 10:00", now: "2026-12-14 10:00"), [])
  }

  func test_줄바꿈을_없애고_긴_문장은_줄인다() {
    let long = ReminderSentence(
      id: "a",
      text: "첫 줄\n  둘째 줄 " + String(repeating: "가", count: 300),
      articleID: "article",
      createdAt: date("2026-12-14 10:00")
    )
    let body = plan([long], enabledAt: "2026-12-14 10:00", now: "2026-12-14 10:00")[0].body

    XCTAssertTrue(body.hasPrefix("「첫 줄 둘째 줄 가"))
    XCTAssertTrue(body.hasSuffix("…」"))
    XCTAssertEqual(body.count, ReminderPlanner.maximumLength + 3)
  }

  private func plan(
    _ sentences: [ReminderSentence],
    settings: ReminderSettings? = nil,
    enabledAt: String,
    now: String,
    hasSentFirst: Bool = false,
    history: [String: String] = [:]
  ) -> [PlannedReminder] {
    planner.plan(
      sentences: sentences,
      settings: settings ?? self.settings,
      enabledAt: date(enabledAt),
      hasSentFirst: hasSentFirst,
      history: history.mapValues(date),
      now: date(now)
    )
  }

  private func sentence(_ id: String, _ createdAt: String) -> ReminderSentence {
    ReminderSentence(id: id, text: "문장 \(id)", articleID: "article-\(id)", createdAt: date(createdAt))
  }

  private var formatter: DateFormatter {
    let formatter = DateFormatter()
    formatter.calendar = calendar
    formatter.timeZone = calendar.timeZone
    formatter.locale = Locale(identifier: "en_US_POSIX")
    formatter.dateFormat = "yyyy-MM-dd HH:mm"
    return formatter
  }

  private func date(_ text: String) -> Date { formatter.date(from: text)! }
  private func text(_ date: Date) -> String { formatter.string(from: date) }
}
