import XCTest

@testable import Core

final class ExtensionAnalyticsQueueTests: XCTestCase {
  private var suiteName: String!
  private var defaults: UserDefaults!

  override func setUp() {
    suiteName = "queue-tests-\(UUID().uuidString)"
    defaults = UserDefaults(suiteName: suiteName)
  }

  override func tearDown() {
    defaults.removePersistentDomain(forName: suiteName)
  }

  func test_비우면_넣은_순서와_내용이_그대로_나온다() {
    let store = makeStore()

    store.append(name: "highlight_created", properties: ["text_length": "12"])
    store.append(name: "memo_saved", properties: ["is_edit": "false"])

    let drained = store.drain()
    XCTAssertEqual(drained.map(\.name), ["highlight_created", "memo_saved"])
    XCTAssertEqual(drained.first?.properties, ["text_length": "12"])
    XCTAssertEqual(store.drain(), [])
  }

  func test_보관함에_들어간_항목만_바로_보냈다고_표시한다() {
    let accepted = makeStore(sendsDirectly: true)
    accepted.append(name: "link_save", properties: [:])
    XCTAssertEqual(accepted.drain().map(\.isSentDirectly), [true])

    let refused = makeStore(sendsDirectly: false)
    refused.append(name: "link_save", properties: [:])
    XCTAssertEqual(refused.drain().map(\.isSentDirectly), [false])
  }

  func test_표시가_없는_옛_항목은_바로_보내지_않은_것으로_읽는다() {
    defaults.set(
      [["name": "link_save", "properties": ["link_source": "share_extension"], "occurredAt": 100.0, "isOncePerInstall": false]],
      forKey: "analytics.pendingExtensionEvents"
    )

    let drained = makeStore().drain()

    XCTAssertEqual(drained.map(\.isSentDirectly), [false])
    XCTAssertEqual(drained.first?.occurredAt, Date(timeIntervalSince1970: 100))
  }

  func test_이백_건을_넘으면_오래된_것부터_버린다() {
    let store = makeStore()

    (0..<205).forEach { store.append(name: "e\($0)", properties: [:]) }

    let drained = store.drain()
    XCTAssertEqual(drained.count, 200)
    XCTAssertEqual(drained.first?.name, "e5")
    XCTAssertEqual(drained.last?.name, "e204")
  }

  func test_이름이_빈_이벤트는_넣지_않는다() {
    let recorder = DirectRecorder(accepts: true)
    let store = makeStore(recorder: recorder)

    store.append(name: "", properties: [:])

    XCTAssertEqual(store.drain(), [])
    XCTAssertEqual(recorder.names, [])
  }

  func test_설치당_한_번_이벤트는_대기_중이면_다시_넣지_않는다() {
    let recorder = DirectRecorder(accepts: true)
    let store = makeStore(recorder: recorder)

    store.appendOncePerInstall(name: "extension_activated", properties: [:])
    store.appendOncePerInstall(name: "extension_activated", properties: [:])

    XCTAssertEqual(recorder.names, ["extension_activated"])
    XCTAssertFalse(store.hasDeliveredOncePerInstall(name: "extension_activated"))
    XCTAssertEqual(store.drain().map(\.name), ["extension_activated"])
  }

  func test_설치당_한_번_이벤트는_앱이_비운_뒤에는_다시_넣지_않는다() {
    let recorder = DirectRecorder(accepts: true)
    let store = makeStore(recorder: recorder)
    store.appendOncePerInstall(name: "extension_activated", properties: [:])
    _ = store.drain()

    store.appendOncePerInstall(name: "extension_activated", properties: [:])

    XCTAssertTrue(store.hasDeliveredOncePerInstall(name: "extension_activated"))
    XCTAssertTrue(defaults.bool(forKey: "analytics.sentOnce.extension_activated"))
    XCTAssertEqual(store.drain(), [])
    XCTAssertEqual(recorder.names, ["extension_activated"])
  }

  func test_옛_빌드가_남긴_보냄_표시가_있으면_다시_넣지_않는다() {
    defaults.set(true, forKey: "analytics.sentOnce.extension_activated")
    let recorder = DirectRecorder(accepts: true)
    let store = makeStore(recorder: recorder)

    store.appendOncePerInstall(name: "extension_activated", properties: [:])

    XCTAssertTrue(store.hasDeliveredOncePerInstall(name: "extension_activated"))
    XCTAssertEqual(store.drain(), [])
    XCTAssertEqual(recorder.names, [])
  }

  func test_대기열에서_밀려난_설치당_한_번_이벤트는_바로_다시_보내지_않는다() {
    let recorder = DirectRecorder(accepts: true)
    let store = makeStore(recorder: recorder)
    store.appendOncePerInstall(name: "extension_activated", properties: [:])
    (0..<200).forEach { store.append(name: "e\($0)", properties: [:]) }

    store.appendOncePerInstall(name: "extension_activated", properties: [:])

    XCTAssertEqual(recorder.names.filter { $0 == "extension_activated" }.count, 1)
    let readded = store.drain().last
    XCTAssertEqual(readded?.name, "extension_activated")
    XCTAssertEqual(readded?.isSentDirectly, true)
  }

  func test_보관함에_넣었던_설치당_한_번_이벤트는_전송이_꺼진_뒤에도_표시를_붙인다() {
    let recorder = DirectRecorder(accepts: true)
    let store = makeStore(recorder: recorder)
    store.appendOncePerInstall(name: "extension_activated", properties: [:])
    (0..<200).forEach { store.append(name: "e\($0)", properties: [:]) }
    recorder.accepts = false

    store.appendOncePerInstall(name: "extension_activated", properties: [:])

    XCTAssertEqual(recorder.names.filter { $0 == "extension_activated" }.count, 1)
    XCTAssertEqual(store.drain().last?.isSentDirectly, true)
  }

  func test_바로_보내지_못한_설치당_한_번_이벤트는_밀려난_뒤_다시_시도한다() {
    let recorder = DirectRecorder(accepts: false)
    let store = makeStore(recorder: recorder)
    store.appendOncePerInstall(name: "extension_activated", properties: [:])
    (0..<200).forEach { store.append(name: "e\($0)", properties: [:]) }
    recorder.accepts = true

    store.appendOncePerInstall(name: "extension_activated", properties: [:])

    XCTAssertEqual(recorder.names.filter { $0 == "extension_activated" }.count, 2)
    XCTAssertEqual(store.drain().last?.isSentDirectly, true)
  }

  private func makeStore(sendsDirectly: Bool = false) -> ExtensionAnalyticsStore {
    makeStore(recorder: DirectRecorder(accepts: sendsDirectly))
  }

  private func makeStore(recorder: DirectRecorder) -> ExtensionAnalyticsStore {
    ExtensionAnalyticsStore(defaults: defaults) { name, _, _ in
      recorder.record(name)
    }
  }
}

private final class DirectRecorder {
  var accepts: Bool
  private(set) var names: [String] = []

  init(accepts: Bool) {
    self.accepts = accepts
  }

  func record(_ name: String) -> Bool {
    names.append(name)
    return accepts
  }
}
