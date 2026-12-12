import SwiftData
import XCTest

import Core
import MacLinkDetailFeature
@testable import MacLinkListFeature

@MainActor
final class LinkDetailPersistenceTests: XCTestCase {
  private var folder: URL!
  private var app: ModelContext!

  override func setUp() async throws {
    folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    app = try makeContext()

    for title in ["첫 글", "둘째 글"] {
      let article = ArticleItem(urlString: "https://example.com/\(title)", title: title)
      app.insert(article)
      let highlight = HighlightItem(id: "h-\(title)", sentence: "문장", type: "What", createdAt: Date())
      app.insert(highlight)
      highlight.link = article
    }
    try app.save()
  }

  override func tearDown() async throws {
    app = nil
    try? FileManager.default.removeItem(at: folder)
  }

  func test_Safari에서_단_메모를_지우지_않고_메모를_더한다() throws {
    let article = try article("첫 글", in: app)
    let viewModel = makeViewModel(article)
    let highlight = try XCTUnwrap(viewModel.highlights.first)
    XCTAssertEqual(highlight.comments.count, 0)

    try writeFromOutside { context in
      try self.article("첫 글", in: context).highlights?.first?.comments = [Comment(id: 1, type: "What", text: "Safari 메모")]
    }
    viewModel.beginCommentAdding(to: highlight)
    viewModel.draftCommentText = "앱 메모"
    viewModel.saveCommentEditing(for: highlight)

    XCTAssertEqual(try storedComments("첫 글"), ["Safari 메모", "앱 메모"])
  }

  func test_다시_읽으면_밖에서_단_메모가_보인다() throws {
    let viewModel = makeViewModel(try article("첫 글", in: app))
    XCTAssertEqual(viewModel.highlights.first?.comments.count, 0)

    try writeFromOutside { context in
      try self.article("첫 글", in: context).highlights?.first?.comments = [Comment(id: 1, type: "What", text: "Safari 메모")]
    }
    viewModel.refresh()

    XCTAssertEqual(viewModel.highlights.first?.comments.map(\.text), ["Safari 메모"])
  }

  func test_메모를_건드리지_않고_나가면_밖에서_고친_메모가_남는다() throws {
    let viewModel = makeViewModel(try article("첫 글", in: app))

    try writeFromOutside { try self.article("첫 글", in: $0).userMemo = "다른 기기 메모" }
    viewModel.commitPendingEdits()
    viewModel.saveMemoIfNeeded()

    XCTAssertEqual(try storedMemo("첫 글"), "다른 기기 메모")

    viewModel.refresh()
    XCTAssertEqual(viewModel.editedMemo, "다른 기기 메모")
  }

  func test_쓰던_메모는_밖에서_바뀌어도_입력이_남는다() throws {
    let viewModel = makeViewModel(try article("첫 글", in: app))
    viewModel.editedMemo = "쓰던 메모"

    try writeFromOutside { try self.article("첫 글", in: $0).userMemo = "다른 기기 메모" }
    viewModel.refresh()
    XCTAssertEqual(viewModel.editedMemo, "쓰던 메모")

    viewModel.commitPendingEdits()
    XCTAssertEqual(try storedMemo("첫 글"), "쓰던 메모")
  }

  func test_다른_글로_바꾸면_쓰던_메모와_문장_메모를_저장한다() throws {
    let viewModel = makeViewModel(try article("첫 글", in: app))
    viewModel.editedMemo = "쓰던 메모"
    viewModel.beginCommentAdding(to: try XCTUnwrap(viewModel.highlights.first))
    viewModel.draftCommentText = "문장 메모"

    viewModel.updateArticle(try article("둘째 글", in: app))

    XCTAssertEqual(try storedMemo("첫 글"), "쓰던 메모")
    XCTAssertEqual(try storedComments("첫 글"), ["문장 메모"])
    XCTAssertEqual(try storedMemo("둘째 글"), "")
    XCTAssertEqual(viewModel.editedMemo, "")
  }

  func test_밖에서_지운_글은_쓰던_메모가_있어도_건드리지_않는다() throws {
    let viewModel = makeViewModel(try article("첫 글", in: app))
    viewModel.editedMemo = "쓰던 메모"

    try writeFromOutside { $0.delete(try self.article("첫 글", in: $0)) }
    viewModel.commitPendingEdits()
    viewModel.refresh()

    XCTAssertEqual(try makeContext().fetch(FetchDescriptor<ArticleItem>()).map(\.title), ["둘째 글"])
  }

  private func makeContext() throws -> ModelContext {
    let schema = Schema(versionedSchema: TapTapSchemaV2.self)
    let configuration = ModelConfiguration(
      schema: schema,
      url: folder.appendingPathComponent("store.sqlite"),
      cloudKitDatabase: .none
    )
    return ModelContext(try ModelContainer(for: schema, configurations: [configuration]))
  }

  private func makeViewModel(_ article: ArticleItem) -> LinkDetailViewModel {
    LinkDetailViewModel(article: article, persistence: SwiftDataLinkDetailPersistence(modelContext: app))
  }

  private func writeFromOutside(_ change: (ModelContext) throws -> Void) throws {
    let context = try makeContext()
    try change(context)
    try context.save()
  }

  private func article(_ title: String, in context: ModelContext) throws -> ArticleItem {
    try XCTUnwrap(context.fetch(FetchDescriptor<ArticleItem>(predicate: #Predicate { $0.title == title })).first)
  }

  private func storedMemo(_ title: String) throws -> String {
    try article(title, in: makeContext()).userMemo
  }

  private func storedComments(_ title: String) throws -> [String] {
    try XCTUnwrap(article(title, in: makeContext()).highlights?.first).comments.map(\.text)
  }
}
