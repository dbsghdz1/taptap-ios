import SwiftData
import XCTest

@testable import Core

@MainActor
final class HighlightSyncTests: XCTestCase {
  private let url = "https://example.com/a"
  private var container: ModelContainer!

  override func setUp() async throws {
    container = try ModelContainer(
      for: ArticleItem.self, CategoryItem.self, HighlightItem.self,
      configurations: ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none)
    )
  }

  func test_처음_하이라이트하면_글과_함께_저장된다() throws {
    try sync([draft("1")], [.save(id: "1")])

    XCTAssertEqual(try saved(), ["1": []])
    XCTAssertNil(try article()?.category)
  }

  func test_Safari_기록이_지워진_뒤_하나를_더_남겨도_앱의_것은_남는다() throws {
    try sync([draft("1"), draft("2")], [.save(id: "2")])

    try sync([draft("3")], [.save(id: "3")])

    XCTAssertEqual(Set(try saved().keys), ["1", "2", "3"])
  }

  func test_다른_하이라이트의_색을_바꿔도_앱에서_고친_메모는_남는다() throws {
    try sync([draft("1", memos: [memo(10, "옛 메모")]), draft("2")], [.save(id: "1")])
    try edit { $0.comments = [self.memo(10, "앱에서 고친 메모")] }

    try sync([draft("1", memos: [memo(10, "옛 메모")], isSynced: true), draft("2", type: "Why", isSynced: true)], [.color(id: "2")])

    XCTAssertEqual(try saved()["1"], ["앱에서 고친 메모"])
    XCTAssertEqual(try article()?.highlights?.first { $0.id == "2" }?.type, "Why")
  }

  func test_앱에서_지운_하이라이트는_되살아나지_않는다() throws {
    try sync([draft("1"), draft("2")], [.save(id: "2")])
    let context = ModelContext(container)
    try context.delete(model: HighlightItem.self, where: #Predicate { $0.id == "1" })
    try context.save()

    try sync([draft("1", isSynced: true), draft("2", isSynced: true), draft("3")], [.save(id: "3")])

    XCTAssertEqual(Set(try saved().keys), ["2", "3"])
  }

  func test_메모는_바꾼_것만_더하고_고치고_지운다() throws {
    try sync([draft("1", memos: [memo(10, "가")])], [.save(id: "1")])
    try edit { $0.comments.append(self.memo(99, "앱에서 더한 메모")) }

    try sync([draft("1", memos: [memo(10, "나"), memo(11, "다")], isSynced: true)], [.memo(id: "1", memoID: 10), .memo(id: "1", memoID: 11)])
    XCTAssertEqual(try saved()["1"], ["나", "앱에서 더한 메모", "다"])

    try sync([draft("1", memos: [memo(11, "다")], isSynced: true)], [.memoRemoved(id: "1", memoID: 10)])
    XCTAssertEqual(try saved()["1"], ["앱에서 더한 메모", "다"])
  }

  func test_Safari에서_지운_것만_앱에서_지워진다() throws {
    try sync([draft("1"), draft("2")], [.save(id: "2")])

    try sync([draft("2", isSynced: true)], [.remove(id: "1")])

    XCTAssertEqual(Array(try saved().keys), ["2"])
  }

  func test_없을_때만_저장은_이미_있는_글을_건드리지_않는다() throws {
    try sync([draft("1")], [.save(id: "1")])
    try HighlightSync(url: url, title: "글", imageURL: nil, drafts: [draft("2")], changes: []).saveIfMissing(in: ModelContext(container))

    XCTAssertEqual(Array(try saved().keys), ["1"])
  }

  func test_메시지를_변경으로_바꾼다() {
    XCTAssertEqual(HighlightChange(message: ["kind": "memo", "id": "1", "memoId": NSNumber(value: 10)]), .memo(id: "1", memoID: 10))
    XCTAssertEqual(HighlightChange(message: ["kind": "remove", "id": "1"]), .remove(id: "1"))
    XCTAssertNil(HighlightChange(message: ["kind": "memo", "id": "1"]))
  }

  private func sync(_ drafts: [HighlightDraft], _ changes: [HighlightChange]) throws {
    try HighlightSync(url: url, title: "글", imageURL: nil, drafts: drafts, changes: changes).apply(in: ModelContext(container))
  }

  private func draft(_ id: String, type: String = "What", memos: [Comment] = [], isSynced: Bool = false) -> HighlightDraft {
    HighlightDraft(id: id, sentence: "문장 \(id)", type: type, comments: memos, isSynced: isSynced)
  }

  private func memo(_ id: Double, _ text: String) -> Comment {
    Comment(id: id, type: "General", text: text)
  }

  private func edit(_ change: (HighlightItem) -> Void) throws {
    let context = ModelContext(container)
    try context.fetch(FetchDescriptor<HighlightItem>(predicate: #Predicate { $0.id == "1" })).forEach(change)
    try context.save()
  }

  private func article() throws -> ArticleItem? {
    try container.mainContext.fetch(FetchDescriptor<ArticleItem>()).first
  }

  private func saved() throws -> [String: [String]] {
    let context = ModelContext(container)
    let highlights = try context.fetch(FetchDescriptor<ArticleItem>()).flatMap { $0.highlights ?? [] }
    return Dictionary(uniqueKeysWithValues: highlights.map { ($0.id, $0.comments.map(\.text)) })
  }
}
