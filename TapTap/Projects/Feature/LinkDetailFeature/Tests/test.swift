import SwiftData
import XCTest

import AnalyticsKit
import Core
import Shared
@testable import LinkDetailFeature

@MainActor
final class LinkDetailDraftTests: XCTestCase {
  private var context: ModelContext!
  private var article: ArticleItem!
  private var highlight: HighlightItem!

  override func setUp() async throws {
    let schema = Schema(versionedSchema: TapTapSchemaV2.self)
    let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true, cloudKitDatabase: .none)
    context = ModelContext(try ModelContainer(for: schema, configurations: [configuration]))

    article = ArticleItem(urlString: "https://example.com", title: "제목")
    article.userMemo = "저장된 메모"
    context.insert(article)
    highlight = HighlightItem(id: "h1", sentence: "문장", type: "What", createdAt: Date())
    highlight.comments = [Comment(id: 1, type: "What", text: "문장 메모")]
    context.insert(highlight)
    highlight.link = article
    try context.save()
  }

  func test_고친_것이_없으면_남길_것도_없다() {
    XCTAssertNil(LinkDetailFeature.State(article: article).draft)
  }

  func test_손대지_않은_메모는_밖에서_바뀌어도_덮지_않는다() {
    let state = LinkDetailFeature.State(article: article)
    article.userMemo = "다른 기기 메모"

    XCTAssertNil(state.draft)
  }

  func test_쓰던_제목과_메모를_저장한다() throws {
    var state = LinkDetailFeature.State(article: article)
    state.isEditingTitle = true
    state.editedTitle = "새 제목 "
    state.editedMemo = "쓰던 메모 "
    state.hasEditedMemo = true

    try save(state)

    XCTAssertEqual(article.title, "새 제목")
    XCTAssertEqual(article.userMemo, "쓰던 메모")
  }

  func test_쓰던_문장_메모를_저장한다() throws {
    var state = LinkDetailFeature.State(article: article)
    state.summary.editingCommentId = 1
    state.summary.editedCommentText = "고친 문장 메모"
    state.summary.addingCommentToHighlightId = "h1"
    state.summary.newCommentText = "새 문장 메모"

    try save(state)

    XCTAssertEqual(highlight.comments.map(\.text), ["고친 문장 메모", "새 문장 메모"])
  }

  func test_지운_글은_남기지_않는다() {
    var state = LinkDetailFeature.State(article: article)
    state.editedMemo = "쓰던 메모"
    state.hasEditedMemo = true
    state.isDeleted = true

    XCTAssertNil(state.draft)
  }

  private func save(_ state: LinkDetailFeature.State) throws {
    let draft = try XCTUnwrap(state.draft)
    try draft.save(using: SwiftDataClient(context: context), analytics: .testValue)
  }
}
