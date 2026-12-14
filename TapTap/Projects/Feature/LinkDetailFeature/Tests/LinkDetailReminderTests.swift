import SwiftData
import XCTest

import ComposableArchitecture

import AnalyticsKit
import Core
import Shared
@testable import LinkDetailFeature

@MainActor
final class LinkDetailReminderTests: XCTestCase {
  private var context: ModelContext!
  private var article: ArticleItem!
  private let date = Date(timeIntervalSince1970: 1_800_000_000)
  private var now: Date { date.addingTimeInterval(-26.5 * 3600) }

  override func setUp() async throws {
    let schema = Schema(versionedSchema: TapTapSchemaV2.self)
    let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true, cloudKitDatabase: .none)
    context = ModelContext(try ModelContainer(for: schema, configurations: [configuration]))

    article = ArticleItem(urlString: "https://example.com", title: "공릉동 커피축제")
    context.insert(article)
    try context.save()
  }

  func test_예약된_시각과_허용_상태를_그_글의_id로_읽는다() async {
    let askedID = LockIsolated<String?>(nil)
    let store = TestStore(initialState: LinkDetailFeature.State(article: article)) {
      LinkDetailFeature()
    } withDependencies: { [date] in
      $0.articleReminder.scheduledDate = { articleID in
        askedID.setValue(articleID)
        return date
      }
      $0.articleReminder.isDenied = { true }
    }

    await store.send(.reminderStatusRequested)
    await store.receive(.reminderStatusLoaded(date: date, isDenied: true, revision: 0)) {
      $0.reminderDate = self.date
      $0.isReminderDenied = true
    }

    XCTAssertEqual(askedID.value, article.id)
  }

  func test_알림이_나간_뒤에_다시_읽으면_줄이_알림_없는_모습으로_돌아간다() async {
    var state = LinkDetailFeature.State(article: article)
    state.reminderDate = date
    let store = TestStore(initialState: state) {
      LinkDetailFeature()
    } withDependencies: {
      $0.articleReminder.scheduledDate = { _ in nil }
      $0.articleReminder.isDenied = { false }
    }

    await store.send(.reminderStatusRequested)
    await store.receive(.reminderStatusLoaded(date: nil, isDenied: false, revision: 0)) {
      $0.reminderDate = nil
    }
  }

  func test_알림_줄을_누르면_고르는_화면이_뜨고_보임_이벤트가_나간다() async {
    let tracked = LockIsolated<[AnalyticsEvent]>([])
    let store = TestStore(initialState: LinkDetailFeature.State(article: article)) {
      LinkDetailFeature()
    } withDependencies: {
      $0.analytics = recordingAnalytics(tracked)
      $0.articleReminder.scheduledDate = { _ in nil }
      $0.articleReminder.isDenied = { false }
    }

    await store.send(.reminderRowTapped) {
      $0.isReminderPickerPresented = true
    }
    await store.receive(.reminderStatusLoaded(date: nil, isDenied: false, revision: 0))

    XCTAssertEqual(tracked.value, [
      AnalyticsEvent(name: "article_reminder_picker_view", parameters: ["surface": .string("link_detail")])
    ])
  }

  func test_고르는_화면을_닫으면_아무것도_예약하지_않는다() async {
    let tracked = LockIsolated<[AnalyticsEvent]>([])
    let store = TestStore(initialState: pickerState()) {
      LinkDetailFeature()
    } withDependencies: {
      $0.analytics = recordingAnalytics(tracked)
    }

    await store.send(.reminderPickerDismissed) {
      $0.isReminderPickerPresented = false
    }

    XCTAssertEqual(tracked.value, [])
  }

  func test_시각을_고르면_그_글의_제목으로_예약하고_맞춤_이벤트가_나간다() async {
    let tracked = LockIsolated<[AnalyticsEvent]>([])
    let scheduled = LockIsolated<[String]>([])
    let store = TestStore(initialState: pickerState()) {
      LinkDetailFeature()
    } withDependencies: { [date, now] in
      $0.analytics = recordingAnalytics(tracked)
      $0.date.now = now
      $0.articleReminder.authorize = { ArticleReminder.Authorization(isGranted: true, didPrompt: false) }
      $0.articleReminder.scheduledDate = { _ in nil }
      $0.articleReminder.schedule = { articleID, title, scheduledDate in
        scheduled.setValue([articleID, title, scheduledDate == date ? "고른 시각" : "다른 시각"])
        return true
      }
    }

    await store.send(.reminderPicked(date: date, option: .tomorrowEvening))
    await store.receive(.reminderScheduled(date: date, option: .tomorrowEvening, isChange: false)) {
      $0.reminderDate = self.date
      $0.reminderRevision = 1
      $0.isReminderPickerPresented = false
    }

    XCTAssertEqual(scheduled.value, [article.id, "공릉동 커피축제", "고른 시각"])
    XCTAssertEqual(tracked.value, [
      AnalyticsEvent(
        name: "article_reminder_set",
        parameters: [
          "surface": .string("link_detail"),
          "option": .string("tomorrow_evening"),
          "lead_hours": .int(27),
          "is_change": .bool(false)
        ]
      )
    ])
  }

  func test_제목이_빈_글은_사이트_주소를_제목으로_예약한다() async throws {
    article.title = ""
    try context.save()
    let scheduled = LockIsolated<[String]>([])
    let store = TestStore(initialState: pickerState()) {
      LinkDetailFeature()
    } withDependencies: { [now] in
      $0.analytics = recordingAnalytics(LockIsolated([]))
      $0.date.now = now
      $0.articleReminder.authorize = { ArticleReminder.Authorization(isGranted: true, didPrompt: false) }
      $0.articleReminder.scheduledDate = { _ in nil }
      $0.articleReminder.schedule = { _, title, _ in
        scheduled.setValue([title])
        return true
      }
    }
    store.exhaustivity = .off

    await store.send(.reminderPicked(date: date, option: .custom))
    await store.receive(.reminderScheduled(date: date, option: .custom, isChange: false))

    XCTAssertEqual(scheduled.value, ["example.com"])
  }

  func test_이미_맞춘_알림을_바꾸면_is_change가_true다() async {
    let tracked = LockIsolated<[AnalyticsEvent]>([])
    var state = pickerState()
    state.reminderDate = date.addingTimeInterval(-3600)
    let store = TestStore(initialState: state) {
      LinkDetailFeature()
    } withDependencies: { [date, now] in
      $0.analytics = recordingAnalytics(tracked)
      $0.date.now = now
      $0.articleReminder.authorize = { ArticleReminder.Authorization(isGranted: true, didPrompt: false) }
      $0.articleReminder.scheduledDate = { _ in date.addingTimeInterval(-3600) }
      $0.articleReminder.schedule = { _, _, _ in true }
    }

    await store.send(.reminderPicked(date: date, option: .custom))
    await store.receive(.reminderScheduled(date: date, option: .custom, isChange: true)) {
      $0.reminderDate = self.date
      $0.reminderRevision = 1
      $0.isReminderPickerPresented = false
    }

    XCTAssertEqual(tracked.value.map(\.name), ["article_reminder_set"])
    XCTAssertEqual(tracked.value.first?.parameters["option"], .string("custom"))
    XCTAssertEqual(tracked.value.first?.parameters["is_change"], .bool(true))
  }

  func test_허용_창에서_허용하면_허용_이벤트_뒤에_예약한다() async {
    let tracked = LockIsolated<[AnalyticsEvent]>([])
    let store = TestStore(initialState: pickerState()) {
      LinkDetailFeature()
    } withDependencies: { [now] in
      $0.analytics = recordingAnalytics(tracked)
      $0.date.now = now
      $0.articleReminder.authorize = { ArticleReminder.Authorization(isGranted: true, didPrompt: true) }
      $0.articleReminder.scheduledDate = { _ in nil }
      $0.articleReminder.schedule = { _, _, _ in true }
    }

    await store.send(.reminderPicked(date: date, option: .custom))
    await store.receive(.reminderPermissionAnswered(isGranted: true))
    await store.receive(.reminderScheduled(date: date, option: .custom, isChange: false)) {
      $0.reminderDate = self.date
      $0.reminderRevision = 1
      $0.isReminderPickerPresented = false
    }

    XCTAssertEqual(tracked.value.map(\.name), ["article_reminder_permission", "article_reminder_set"])
    XCTAssertEqual(tracked.value.first?.parameters, ["surface": .string("link_detail"), "is_granted": .bool(true)])
  }

  func test_허용_창에서_거절하면_예약하지_않고_안내를_보인다() async {
    let tracked = LockIsolated<[AnalyticsEvent]>([])
    let store = TestStore(initialState: pickerState()) {
      LinkDetailFeature()
    } withDependencies: {
      $0.analytics = recordingAnalytics(tracked)
      $0.articleReminder.authorize = { ArticleReminder.Authorization(isGranted: false, didPrompt: true) }
    }

    await store.send(.reminderPicked(date: date, option: .tomorrowEvening))
    await store.receive(.reminderPermissionAnswered(isGranted: false))
    await store.receive(.reminderAuthorizationDenied) {
      $0.isReminderDenied = true
    }

    XCTAssertEqual(tracked.value, [
      AnalyticsEvent(
        name: "article_reminder_permission",
        parameters: ["surface": .string("link_detail"), "is_granted": .bool(false)]
      )
    ])
  }

  func test_이미_꺼_둔_알림이면_허용_이벤트_없이_안내만_보인다() async {
    let tracked = LockIsolated<[AnalyticsEvent]>([])
    let store = TestStore(initialState: pickerState()) {
      LinkDetailFeature()
    } withDependencies: {
      $0.analytics = recordingAnalytics(tracked)
      $0.articleReminder.authorize = { ArticleReminder.Authorization(isGranted: false, didPrompt: false) }
    }

    await store.send(.reminderPicked(date: date, option: .tomorrowEvening))
    await store.receive(.reminderAuthorizationDenied) {
      $0.isReminderDenied = true
    }

    XCTAssertEqual(tracked.value, [])
  }

  func test_예약하지_못하면_고르는_화면이_그대로_남고_이벤트도_없다() async {
    let tracked = LockIsolated<[AnalyticsEvent]>([])
    let store = TestStore(initialState: pickerState()) {
      LinkDetailFeature()
    } withDependencies: {
      $0.analytics = recordingAnalytics(tracked)
      $0.articleReminder.authorize = { ArticleReminder.Authorization(isGranted: true, didPrompt: false) }
      $0.articleReminder.scheduledDate = { _ in nil }
      $0.articleReminder.schedule = { _, _, _ in false }
    }

    await store.send(.reminderPicked(date: date, option: .custom))
    await store.finish()

    XCTAssertEqual(tracked.value, [])
  }

  func test_알림을_끄면_예약을_취소하고_끔_이벤트가_나간다() async {
    let tracked = LockIsolated<[AnalyticsEvent]>([])
    let cancelled = LockIsolated<[[String]]>([])
    var state = pickerState()
    state.reminderDate = date
    let store = TestStore(initialState: state) {
      LinkDetailFeature()
    } withDependencies: { [date] in
      $0.analytics = recordingAnalytics(tracked)
      $0.articleReminder.scheduledDate = { _ in date }
      $0.articleReminder.cancel = { articleIDs in
        cancelled.withValue { $0.append(articleIDs) }
      }
    }

    await store.send(.reminderClearTapped) {
      $0.reminderDate = nil
      $0.reminderRevision = 1
      $0.isReminderPickerPresented = false
    }
    await store.receive(.reminderCancelled)

    XCTAssertEqual(cancelled.value, [[article.id]])
    XCTAssertEqual(tracked.value, [
      AnalyticsEvent(name: "article_reminder_cancel", parameters: ["surface": .string("link_detail")])
    ])
  }

  func test_이미_나간_알림을_끄면_끔_이벤트가_나가지_않는다() async {
    let tracked = LockIsolated<[AnalyticsEvent]>([])
    let cancelled = LockIsolated<[[String]]>([])
    var state = pickerState()
    state.reminderDate = date
    let store = TestStore(initialState: state) {
      LinkDetailFeature()
    } withDependencies: {
      $0.analytics = recordingAnalytics(tracked)
      $0.articleReminder.scheduledDate = { _ in nil }
      $0.articleReminder.cancel = { articleIDs in
        cancelled.withValue { $0.append(articleIDs) }
      }
    }

    await store.send(.reminderClearTapped) {
      $0.reminderDate = nil
      $0.reminderRevision = 1
      $0.isReminderPickerPresented = false
    }
    await store.finish()

    XCTAssertEqual(cancelled.value, [[article.id]])
    XCTAssertEqual(tracked.value, [])
  }

  func test_맞춘_뒤에_도착한_예전_읽기_결과는_알림_시각을_지우지_않는다() async {
    let store = TestStore(initialState: pickerState()) {
      LinkDetailFeature()
    } withDependencies: { [now] in
      $0.analytics = recordingAnalytics(LockIsolated([]))
      $0.date.now = now
    }

    await store.send(.reminderScheduled(date: date, option: .custom, isChange: false)) {
      $0.reminderDate = self.date
      $0.reminderRevision = 1
      $0.isReminderPickerPresented = false
    }
    await store.send(.reminderStatusLoaded(date: nil, isDenied: true, revision: 0)) {
      $0.isReminderDenied = true
    }
    await store.send(.reminderStatusLoaded(date: nil, isDenied: false, revision: 1)) {
      $0.reminderDate = nil
      $0.isReminderDenied = false
    }
  }

  func test_끈_뒤에_도착한_예전_읽기_결과는_알림_시각을_되살리지_않는다() async {
    var state = pickerState()
    state.reminderDate = date
    let store = TestStore(initialState: state) {
      LinkDetailFeature()
    } withDependencies: {
      $0.articleReminder.scheduledDate = { _ in nil }
      $0.articleReminder.cancel = { _ in }
    }

    await store.send(.reminderClearTapped) {
      $0.reminderDate = nil
      $0.reminderRevision = 1
      $0.isReminderPickerPresented = false
    }
    await store.finish()
    await store.send(.reminderStatusLoaded(date: date, isDenied: false, revision: 0))
  }

  func test_설정_열기를_누르면_알림_설정을_연다() async {
    let opened = LockIsolated(0)
    let store = TestStore(initialState: pickerState()) {
      LinkDetailFeature()
    } withDependencies: {
      $0.articleReminder.openSettings = { opened.withValue { $0 += 1 } }
    }

    await store.send(.reminderSettingsTapped)
    await store.finish()

    XCTAssertEqual(opened.value, 1)
  }

  func test_글을_지우면_그_글의_알림도_취소하고_끔_이벤트는_나가지_않는다() async throws {
    let tracked = LockIsolated<[AnalyticsEvent]>([])
    let cancelled = LockIsolated<[[String]]>([])
    let articleID = article.id
    let store = TestStore(initialState: LinkDetailFeature.State(article: article)) {
      LinkDetailFeature()
    } withDependencies: {
      $0.analytics = recordingAnalytics(tracked)
      $0.swiftDataClient = SwiftDataClient(context: context)
      $0.articleReminder.cancel = { articleIDs in
        cancelled.withValue { $0.append(articleIDs) }
      }
    }

    await store.send(.deleteTapped)
    await store.receive(.deleteSucceeded) {
      $0.isDeleted = true
    }

    XCTAssertEqual(cancelled.value, [[articleID]])
    XCTAssertTrue(try context.fetch(FetchDescriptor<ArticleItem>()).isEmpty)
    XCTAssertFalse(tracked.value.map(\.name).contains("article_reminder_cancel"))
  }

  func test_알림_이벤트에는_글_제목과_주소가_실리지_않는다() async {
    let tracked = LockIsolated<[AnalyticsEvent]>([])
    let store = TestStore(initialState: LinkDetailFeature.State(article: article)) {
      LinkDetailFeature()
    } withDependencies: { [date, now] in
      $0.analytics = recordingAnalytics(tracked)
      $0.date.now = now
      $0.articleReminder.isDenied = { false }
      $0.articleReminder.authorize = { ArticleReminder.Authorization(isGranted: true, didPrompt: true) }
      $0.articleReminder.scheduledDate = { _ in date }
      $0.articleReminder.schedule = { _, _, _ in true }
      $0.articleReminder.cancel = { _ in }
    }
    store.exhaustivity = .off

    await store.send(.reminderRowTapped)
    await store.send(.reminderPicked(date: date, option: .custom))
    await store.receive(.reminderScheduled(date: date, option: .custom, isChange: true))
    await store.send(.reminderClearTapped)
    await store.receive(.reminderCancelled)

    XCTAssertEqual(
      tracked.value.map(\.name),
      [
        "article_reminder_picker_view",
        "article_reminder_permission",
        "article_reminder_set",
        "article_reminder_cancel"
      ]
    )
    let texts = tracked.value.flatMap { event in
      event.parameters.values.compactMap { value -> String? in
        if case .string(let text) = value { return text }
        return nil
      }
    }
    XCTAssertEqual(Set(texts), ["link_detail", "custom"])
    XCTAssertEqual(
      Set(tracked.value.flatMap { $0.parameters.keys }),
      ["surface", "is_granted", "option", "lead_hours", "is_change"]
    )
  }

  private func pickerState() -> LinkDetailFeature.State {
    var state = LinkDetailFeature.State(article: article)
    state.isReminderPickerPresented = true
    return state
  }

  private func recordingAnalytics(_ tracked: LockIsolated<[AnalyticsEvent]>) -> AnalyticsClient {
    var client = AnalyticsClient.testValue
    client.trackEvent = { event in
      tracked.withValue { $0.append(event) }
    }
    return client
  }
}
