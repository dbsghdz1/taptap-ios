import XCTest

@testable import Core

final class ExtensionEventOutboxTests: XCTestCase {
  private var directory: URL!

  override func setUp() {
    directory = FileManager.default.temporaryDirectory
      .appendingPathComponent("outbox-\(UUID().uuidString)", isDirectory: true)
  }

  override func tearDown() {
    try? FileManager.default.removeItem(at: directory)
  }

  func test_넣은_이벤트는_생긴_순서로_나온다() {
    let outbox = ExtensionEventOutbox(directory: directory)

    outbox.enqueue(event("late", at: 300))
    outbox.enqueue(event("early", at: 100))
    outbox.enqueue(event("middle", at: 200))

    XCTAssertEqual(outbox.pending(limit: 10).map(\.event.name), ["early", "middle", "late"])
  }

  func test_넣은_내용이_그대로_나온다() {
    let outbox = ExtensionEventOutbox(directory: directory)
    let saved = OutboxEvent(
      insertID: "id-1",
      name: "link_save",
      properties: ["link_source": "share_extension", "has_category": "true"],
      occurredAt: Date(timeIntervalSince1970: 1_700_000_000)
    )

    XCTAssertTrue(outbox.enqueue(saved))

    XCTAssertEqual(outbox.pending(limit: 10).map(\.event), [saved])
  }

  func test_한_번에_꺼내는_수를_넘지_않는다() {
    let outbox = ExtensionEventOutbox(directory: directory)
    (1...5).forEach { outbox.enqueue(event("e\($0)", at: TimeInterval($0))) }

    XCTAssertEqual(outbox.pending(limit: 2).map(\.event.name), ["e1", "e2"])
  }

  func test_지운_이벤트는_다시_나오지_않는다() {
    let outbox = ExtensionEventOutbox(directory: directory)
    (1...3).forEach { outbox.enqueue(event("e\($0)", at: TimeInterval($0))) }

    outbox.remove(outbox.pending(limit: 2))

    XCTAssertEqual(outbox.pending(limit: 10).map(\.event.name), ["e3"])
  }

  func test_상한을_넘으면_오래된_것부터_지운다() {
    let outbox = ExtensionEventOutbox(directory: directory, maxCount: 3)

    (1...5).forEach { outbox.enqueue(event("e\($0)", at: TimeInterval($0))) }

    XCTAssertEqual(outbox.pending(limit: 10).map(\.event.name), ["e3", "e4", "e5"])
  }

  func test_읽을_수_없는_파일은_지우고_건너뛴다() throws {
    let outbox = ExtensionEventOutbox(directory: directory)
    outbox.enqueue(event("good", at: 200))
    let broken = directory.appendingPathComponent("000000000000100-broken.json")
    try Data("not json".utf8).write(to: broken)

    XCTAssertEqual(outbox.pending(limit: 10).map(\.event.name), ["good"])
    XCTAssertFalse(FileManager.default.fileExists(atPath: broken.path))
  }

  func test_폴더가_없어도_비어_있다고_답한다() {
    let outbox = ExtensionEventOutbox(directory: directory)

    XCTAssertEqual(outbox.pending(limit: 10), [])
    XCTAssertEqual(outbox.count, 0)
  }

  private func event(_ name: String, at seconds: TimeInterval) -> OutboxEvent {
    OutboxEvent(
      insertID: UUID().uuidString,
      name: name,
      properties: [:],
      occurredAt: Date(timeIntervalSince1970: seconds)
    )
  }
}
