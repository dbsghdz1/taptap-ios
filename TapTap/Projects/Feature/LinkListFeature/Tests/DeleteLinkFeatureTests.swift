import SwiftData
import XCTest

import ComposableArchitecture

import Core
import Shared
@testable import LinkListFeature

@MainActor
final class DeleteLinkFeatureTests: XCTestCase {
  func test_고른_글을_지우면_그_글의_알림만_취소한다() async throws {
    let schema = Schema(versionedSchema: TapTapSchemaV2.self)
    let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true, cloudKitDatabase: .none)
    let context = ModelContext(try ModelContainer(for: schema, configurations: [configuration]))
    let kept = ArticleItem(urlString: "https://example.com/1", title: "남길 글")
    let deleted = ArticleItem(urlString: "https://example.com/2", title: "지울 글")
    context.insert(kept)
    context.insert(deleted)
    try context.save()
    let deletedID = deleted.id

    let cancelled = LockIsolated<[[String]]>([])
    var state = DeleteLinkFeature.State(allLinks: [kept, deleted], categoryName: "전체", totalCount: 2)
    state.selectedLinks = [deletedID]
    let store = TestStore(initialState: state) {
      DeleteLinkFeature()
    } withDependencies: {
      $0.swiftDataClient = SwiftDataClient(context: context)
      $0.articleReminder.cancel = { articleIDs in
        cancelled.withValue { $0.append(articleIDs) }
      }
    }

    await store.send(.confirmDeleteTapped)
    await store.receive(.deleteDone(1))
    await store.receive(.delegate(.route(.back)))

    XCTAssertEqual(cancelled.value, [[deletedID]])
    XCTAssertEqual(try context.fetch(FetchDescriptor<ArticleItem>()).map(\.title), ["남길 글"])
  }
}
