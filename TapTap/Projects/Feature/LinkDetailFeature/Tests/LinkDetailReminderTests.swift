import SwiftData
import XCTest

import ComposableArchitecture

import Core
import Shared
@testable import LinkDetailFeature

@MainActor
final class LinkDetailReminderTests: XCTestCase {
  private var context: ModelContext!
  private var article: ArticleItem!
  private let date = Date(timeIntervalSince1970: 1_800_000_000)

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
    await store.receive(.reminderStatusLoaded(date: date, isDenied: true)) {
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
    await store.receive(.reminderStatusLoaded(date: nil, isDenied: false)) {
      $0.reminderDate = nil
    }
  }

  func test_알림_줄을_누르면_고르는_화면이_뜬다() async {
    let store = TestStore(initialState: LinkDetailFeature.State(article: article)) {
      LinkDetailFeature()
    } withDependencies: {
      $0.articleReminder.scheduledDate = { _ in nil }
      $0.articleReminder.isDenied = { false }
    }

    await store.send(.reminderRowTapped) {
      $0.isReminderPickerPresented = true
    }
    await store.receive(.reminderStatusLoaded(date: nil, isDenied: false))
  }

  func test_고르는_화면을_닫으면_아무것도_예약하지_않는다() async {
    var state = LinkDetailFeature.State(article: article)
    state.isReminderPickerPresented = true
    let store = TestStore(initialState: state) {
      LinkDetailFeature()
    }

    await store.send(.reminderPickerDismissed) {
      $0.isReminderPickerPresented = false
    }
  }

  func test_시각을_고르면_그_글의_제목으로_예약하고_화면을_닫는다() async {
    let scheduled = LockIsolated<[String]>([])
    let store = TestStore(initialState: pickerState()) {
      LinkDetailFeature()
    } withDependencies: { [date] in
      $0.articleReminder.authorize = { ArticleReminder.Authorization(isGranted: true, didPrompt: false) }
      $0.articleReminder.schedule = { articleID, title, scheduledDate in
        scheduled.setValue([articleID, title, scheduledDate == date ? "고른 시각" : "다른 시각"])
        return true
      }
    }

    await store.send(.reminderPicked(date))
    await store.receive(.reminderScheduled(date)) {
      $0.reminderDate = self.date
      $0.isReminderPickerPresented = false
    }

    XCTAssertEqual(scheduled.value, [article.id, "공릉동 커피축제", "고른 시각"])
  }

  func test_허용을_거절하면_예약하지_않고_안내를_보인다() async {
    let store = TestStore(initialState: pickerState()) {
      LinkDetailFeature()
    } withDependencies: {
      $0.articleReminder.authorize = { ArticleReminder.Authorization(isGranted: false, didPrompt: true) }
    }

    await store.send(.reminderPicked(date))
    await store.receive(.reminderAuthorizationDenied) {
      $0.isReminderDenied = true
    }
  }

  func test_예약하지_못하면_고르는_화면이_그대로_남는다() async {
    let store = TestStore(initialState: pickerState()) {
      LinkDetailFeature()
    } withDependencies: {
      $0.articleReminder.authorize = { ArticleReminder.Authorization(isGranted: true, didPrompt: false) }
      $0.articleReminder.schedule = { _, _, _ in false }
    }

    await store.send(.reminderPicked(date))
    await store.finish()
  }

  func test_알림을_끄면_예약을_취소하고_화면을_닫는다() async {
    let cancelled = LockIsolated<[[String]]>([])
    var state = pickerState()
    state.reminderDate = date
    let store = TestStore(initialState: state) {
      LinkDetailFeature()
    } withDependencies: {
      $0.articleReminder.cancel = { articleIDs in
        cancelled.withValue { $0.append(articleIDs) }
      }
    }

    await store.send(.reminderClearTapped) {
      $0.reminderDate = nil
      $0.isReminderPickerPresented = false
    }
    await store.finish()

    XCTAssertEqual(cancelled.value, [[article.id]])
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

  func test_글을_지우면_그_글의_알림도_취소한다() async throws {
    let cancelled = LockIsolated<[[String]]>([])
    let articleID = article.id
    let store = TestStore(initialState: LinkDetailFeature.State(article: article)) {
      LinkDetailFeature()
    } withDependencies: {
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
  }

  private func pickerState() -> LinkDetailFeature.State {
    var state = LinkDetailFeature.State(article: article)
    state.isReminderPickerPresented = true
    return state
  }
}
