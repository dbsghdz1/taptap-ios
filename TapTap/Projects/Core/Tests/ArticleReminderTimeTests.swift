import XCTest

@testable import Core

final class ArticleReminderTimeTests: XCTestCase {
  private var calendar: Calendar {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "Asia/Seoul")!
    return calendar
  }

  private func date(_ year: Int, _ month: Int, _ day: Int, _ hour: Int, _ minute: Int, _ second: Int = 0) -> Date {
    calendar.date(
      from: DateComponents(year: year, month: month, day: day, hour: hour, minute: minute, second: second)
    )!
  }

  func test_양력이_아닌_달력에서도_초만_버리고_같은_분으로_돌아온다() {
    let moment = date(2026, 12, 19, 20, 15, 42)
    let expected = date(2026, 12, 19, 20, 15)
    let identifiers: [Calendar.Identifier] = [.japanese, .buddhist, .republicOfChina, .islamicUmmAlQura, .hebrew]

    for identifier in identifiers {
      var other = Calendar(identifier: identifier)
      other.timeZone = calendar.timeZone

      XCTAssertEqual(ArticleReminderTime.fireDate(for: moment, calendar: other), expected, "\(identifier)")
    }
  }

  func test_내일_저녁_8시는_다음_날_20시다() {
    XCTAssertEqual(
      ArticleReminderTime.tomorrowEvening(from: date(2026, 12, 14, 23, 10, 42), calendar: calendar),
      date(2026, 12, 15, 20, 0)
    )
    XCTAssertEqual(
      ArticleReminderTime.tomorrowEvening(from: date(2026, 12, 14, 0, 5), calendar: calendar),
      date(2026, 12, 15, 20, 0)
    )
  }

  func test_내일_저녁_8시는_해가_바뀌어도_다음_날이다() {
    XCTAssertEqual(
      ArticleReminderTime.tomorrowEvening(from: date(2026, 12, 31, 21, 0), calendar: calendar),
      date(2027, 1, 1, 20, 0)
    )
  }

  func test_직접_고른_시각은_분까지만_남는다() {
    XCTAssertEqual(
      ArticleReminderTime.fireDate(for: date(2026, 12, 19, 20, 15, 42), calendar: calendar),
      date(2026, 12, 19, 20, 15)
    )
  }

  func test_예약에_넣는_값은_연_월_일_시_분이다() {
    let components = ArticleReminderTime.components(for: date(2026, 12, 19, 20, 15, 42), calendar: calendar)

    XCTAssertEqual(components.year, 2026)
    XCTAssertEqual(components.month, 12)
    XCTAssertEqual(components.day, 19)
    XCTAssertEqual(components.hour, 20)
    XCTAssertEqual(components.minute, 15)
    XCTAssertNil(components.second)
  }

  func test_지난_시각은_고를_수_없다() {
    let now = date(2026, 12, 14, 20, 15, 30)

    XCTAssertFalse(ArticleReminderTime.isSelectable(date(2026, 12, 14, 20, 14), now: now, calendar: calendar))
    XCTAssertFalse(ArticleReminderTime.isSelectable(date(2026, 12, 13, 21, 0), now: now, calendar: calendar))
  }

  func test_지금과_같은_분은_이미_지나서_고를_수_없다() {
    let now = date(2026, 12, 14, 20, 15, 30)

    XCTAssertFalse(ArticleReminderTime.isSelectable(date(2026, 12, 14, 20, 15, 59), now: now, calendar: calendar))
  }

  func test_다음_분부터_고를_수_있다() {
    let now = date(2026, 12, 14, 20, 15, 30)

    XCTAssertTrue(ArticleReminderTime.isSelectable(date(2026, 12, 14, 20, 16), now: now, calendar: calendar))
    XCTAssertEqual(
      ArticleReminderTime.earliestSelectable(after: now, calendar: calendar),
      date(2026, 12, 14, 20, 16)
    )
  }

  func test_가장_이른_시각은_언제나_지금보다_뒤다() {
    let now = date(2026, 12, 14, 20, 15, 0)
    let earliest = ArticleReminderTime.earliestSelectable(after: now, calendar: calendar)

    XCTAssertEqual(earliest, date(2026, 12, 14, 20, 16))
    XCTAssertTrue(ArticleReminderTime.isSelectable(earliest, now: now, calendar: calendar))
  }

  func test_올해_정각은_날짜와_요일과_시만_보인다() {
    XCTAssertEqual(
      ArticleReminderTime.text(
        for: date(2026, 12, 19, 20, 0),
        now: date(2026, 12, 14, 23, 0),
        calendar: calendar,
        locale: Locale(identifier: "ko_KR")
      ),
      "12월 19일(토) 오후 8시"
    )
  }

  func test_정각이_아니면_분까지_보인다() {
    XCTAssertEqual(
      ArticleReminderTime.text(
        for: date(2026, 12, 19, 20, 30),
        now: date(2026, 12, 14, 23, 0),
        calendar: calendar,
        locale: Locale(identifier: "ko_KR")
      ),
      "12월 19일(토) 오후 8:30"
    )
  }

  func test_다른_해면_연도가_붙는다() {
    XCTAssertEqual(
      ArticleReminderTime.text(
        for: date(2027, 1, 3, 9, 0),
        now: date(2026, 12, 14, 23, 0),
        calendar: calendar,
        locale: Locale(identifier: "ko_KR")
      ),
      "2027년 1월 3일(일) 오전 9시"
    )
  }

  func test_남은_시간은_올림한_시간_수다() {
    let now = date(2026, 12, 14, 23, 10)

    XCTAssertEqual(ArticleReminderTime.leadHours(from: now, to: date(2026, 12, 15, 20, 0)), 21)
    XCTAssertEqual(ArticleReminderTime.leadHours(from: now, to: date(2026, 12, 14, 23, 40)), 1)
    XCTAssertEqual(ArticleReminderTime.leadHours(from: now, to: date(2026, 12, 15, 23, 10)), 24)
  }

  func test_지난_시각의_남은_시간은_0이다() {
    XCTAssertEqual(
      ArticleReminderTime.leadHours(from: date(2026, 12, 14, 23, 10), to: date(2026, 12, 14, 20, 0)),
      0
    )
  }

  func test_선택지_값은_이벤트에_싣는_문자열이다() {
    XCTAssertEqual(ArticleReminderOption.tomorrowEvening.rawValue, "tomorrow_evening")
    XCTAssertEqual(ArticleReminderOption.custom.rawValue, "custom")
  }
}
