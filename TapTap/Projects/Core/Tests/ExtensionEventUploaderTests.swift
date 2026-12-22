import XCTest

@testable import Core

final class ExtensionEventUploaderTests: XCTestCase {
  private var directory: URL!
  private var outbox: ExtensionEventOutbox!

  private let context = ExtensionEventContext(
    apiKey: "test-key",
    deviceID: "DEVICE-1",
    idfv: "IDFV-1",
    appVersion: "1.3.1",
    osName: "ios",
    osVersion: "26.5",
    deviceModel: "iPhone17,3",
    language: "ko-KR",
    appLanguage: "ja"
  )

  override func setUp() {
    directory = FileManager.default.temporaryDirectory
      .appendingPathComponent("uploader-\(UUID().uuidString)", isDirectory: true)
    outbox = ExtensionEventOutbox(directory: directory)
  }

  override func tearDown() {
    try? FileManager.default.removeItem(at: directory)
  }

  func test_요청_본문에_기기와_이벤트_정보가_실린다() throws {
    let event = OutboxEvent(
      insertID: "insert-1",
      name: "link_save",
      properties: ["link_source": "share_extension", "has_category": "true", "highlight_count": "2"],
      occurredAt: Date(timeIntervalSince1970: 1_700_000_000)
    )

    let request = try XCTUnwrap(ExtensionEventRequest.urlRequest(events: [event], context: context, timeout: 5))
    let body = try json(request)
    let sent = try XCTUnwrap((body["events"] as? [[String: Any]])?.first)
    let properties = try XCTUnwrap(sent["event_properties"] as? [String: Any])

    XCTAssertEqual(request.url, URL(string: "https://api2.amplitude.com/2/httpapi"))
    XCTAssertEqual(request.httpMethod, "POST")
    XCTAssertEqual(request.value(forHTTPHeaderField: "Content-Type"), "application/json")
    XCTAssertEqual(body["api_key"] as? String, "test-key")
    XCTAssertEqual(sent["device_id"] as? String, "DEVICE-1")
    XCTAssertEqual(sent["event_type"] as? String, "link_save")
    XCTAssertEqual(sent["time"] as? Int64, 1_700_000_000_000)
    XCTAssertEqual(sent["insert_id"] as? String, "insert-1")
    XCTAssertEqual(sent["app_version"] as? String, "1.3.1")
    XCTAssertEqual(sent["platform"] as? String, "iOS")
    XCTAssertEqual(sent["os_name"] as? String, "ios")
    XCTAssertEqual(sent["os_version"] as? String, "26.5")
    XCTAssertEqual(sent["device_manufacturer"] as? String, "Apple")
    XCTAssertEqual(sent["device_model"] as? String, "iPhone17,3")
    XCTAssertEqual(sent["language"] as? String, "ko-KR")
    XCTAssertEqual(sent["idfv"] as? String, "IDFV-1")
    XCTAssertEqual(sent["ip"] as? String, "$remote")
    XCTAssertEqual(sent["library"] as? String, "taptap-extension/1")
    XCTAssertNil(sent["session_id"])
    XCTAssertEqual((sent["user_properties"] as? [String: Any])?["app_language"] as? String, "ja")
    XCTAssertNil(sent["app_language"])
    XCTAssertEqual(properties["link_source"] as? String, "share_extension")
    XCTAssertEqual(properties["occurred_at"] as? String, "2023-11-14T22:13:20Z")
    XCTAssertEqual(properties["delivered_by"] as? String, "direct")
  }

  func test_속성_타입은_앱이_보내던_것과_같다() throws {
    let event = OutboxEvent(
      insertID: "insert-1",
      name: "highlight_created",
      properties: ["text_length": "12", "is_practice": "true", "has_category": "true", "color": "yellow"],
      occurredAt: Date(timeIntervalSince1970: 0)
    )

    let request = try XCTUnwrap(ExtensionEventRequest.urlRequest(events: [event], context: context, timeout: 5))
    let text = try XCTUnwrap(request.httpBody.flatMap { String(data: $0, encoding: .utf8) })

    XCTAssertTrue(text.contains("\"text_length\":12"))
    XCTAssertTrue(text.contains("\"is_practice\":true"))
    XCTAssertTrue(text.contains("\"has_category\":\"true\""))
    XCTAssertTrue(text.contains("\"color\":\"yellow\""))
  }

  func test_하이라이트와_확장_켜짐에는_사용자_속성이_붙는다() throws {
    let highlight = ExtensionEventRequest.payload(for: event("highlight_created"), context: context)
    let activation = ExtensionEventRequest.payload(for: event("extension_activated"), context: context)
    let memo = ExtensionEventRequest.payload(for: event("memo_saved"), context: context)

    XCTAssertEqual((highlight["user_properties"] as? [String: Any])?["has_highlighted"] as? Bool, true)
    XCTAssertEqual((activation["user_properties"] as? [String: Any])?["has_activated_extension"] as? Bool, true)
    XCTAssertEqual((highlight["user_properties"] as? [String: Any])?["app_language"] as? String, "ja")
    XCTAssertEqual((memo["user_properties"] as? [String: Any])?["app_language"] as? String, "ja")
    XCTAssertNil((memo["user_properties"] as? [String: Any])?["has_highlighted"])
  }

  func test_값이_없는_기기_정보는_싣지_않는다() {
    let bare = ExtensionEventContext(
      apiKey: "test-key",
      deviceID: "DEVICE-1",
      idfv: nil,
      appVersion: nil,
      osName: "ios",
      osVersion: "26.5",
      deviceModel: "iPhone17,3",
      language: nil,
      appLanguage: nil
    )

    let payload = ExtensionEventRequest.payload(for: event("memo_saved"), context: bare)

    XCTAssertNil(payload["idfv"])
    XCTAssertNil(payload["app_version"])
    XCTAssertNil(payload["language"])
    XCTAssertNil(payload["user_properties"])
  }

  func test_받았다는_응답이면_보관함에서_지운다() {
    let transport = RecordingTransport(statuses: [200])
    let uploader = makeUploader(transport: transport)
    enqueue(3, with: uploader)

    uploader.upload(until: .distantFuture)

    XCTAssertEqual(transport.eventCounts, [3])
    XCTAssertEqual(outbox.count, 0)
  }

  func test_한_요청에_열_건까지만_담는다() {
    let transport = RecordingTransport(statuses: [200, 200, 200])
    let uploader = makeUploader(transport: transport)
    enqueue(25, with: uploader)

    uploader.upload(until: .distantFuture)

    XCTAssertEqual(transport.eventCounts, [10, 10, 5])
    XCTAssertEqual(outbox.count, 0)
  }

  func test_서버_오류면_남겨_두고_멈춘다() {
    let transport = RecordingTransport(statuses: [500])
    let uploader = makeUploader(transport: transport)
    enqueue(12, with: uploader)

    uploader.upload(until: .distantFuture)

    XCTAssertEqual(transport.eventCounts, [10])
    XCTAssertEqual(outbox.count, 12)
  }

  func test_연결에_실패하면_남겨_둔다() {
    let transport = RecordingTransport(statuses: [nil])
    let uploader = makeUploader(transport: transport)
    enqueue(2, with: uploader)

    uploader.upload(until: .distantFuture)

    XCTAssertEqual(outbox.count, 2)
  }

  func test_잘못된_요청이라는_응답이면_지운다() {
    let transport = RecordingTransport(statuses: [400])
    let uploader = makeUploader(transport: transport)
    enqueue(1, with: uploader)

    uploader.upload(until: .distantFuture)

    XCTAssertEqual(transport.eventCounts, [1])
    XCTAssertEqual(outbox.count, 0)
  }

  func test_본문이_너무_크다는_응답이면_지운다() {
    let transport = RecordingTransport(statuses: [413])
    let uploader = makeUploader(transport: transport)
    enqueue(1, with: uploader)

    uploader.upload(until: .distantFuture)

    XCTAssertEqual(outbox.count, 0)
  }

  func test_잘못된_요청이_섞인_묶음은_한_건씩_다시_보내_틀린_것만_버린다() {
    let transport = RecordingTransport(statuses: [400, 200, 400, 200])
    let uploader = makeUploader(transport: transport)
    enqueue(3, with: uploader)

    uploader.upload(until: .distantFuture)

    XCTAssertEqual(transport.eventCounts, [3, 1, 1, 1])
    XCTAssertEqual(transport.acceptedTimes, [1_700_000_000_000, 1_700_000_002_000])
    XCTAssertEqual(outbox.count, 0)
  }

  func test_본문이_너무_크다는_묶음도_한_건씩_다시_보낸다() {
    let transport = RecordingTransport(statuses: [413, 200, 200])
    let uploader = makeUploader(transport: transport)
    enqueue(2, with: uploader)

    uploader.upload(until: .distantFuture)

    XCTAssertEqual(transport.eventCounts, [2, 1, 1])
    XCTAssertEqual(outbox.count, 0)
  }

  func test_한_건씩_다시_보내다_응답이_오지_않으면_정한_시간에_멈추고_남긴다() {
    let transport = RecordingTransport(statuses: [400], answersWhenEmpty: false)
    let uploader = makeUploader(transport: transport)
    enqueue(3, with: uploader)
    let started = Date()

    uploader.upload(until: Date().addingTimeInterval(0.3))

    XCTAssertLessThan(Date().timeIntervalSince(started), 3)
    XCTAssertEqual(transport.eventCounts, [3, 1])
    XCTAssertEqual(outbox.count, 3)
  }

  func test_한_건씩_다시_보내다_서버_오류가_나면_나머지는_남긴다() {
    let transport = RecordingTransport(statuses: [400, 200, 500])
    let uploader = makeUploader(transport: transport)
    enqueue(3, with: uploader)

    uploader.upload(until: .distantFuture)

    XCTAssertEqual(transport.eventCounts, [3, 1, 1])
    XCTAssertEqual(outbox.count, 2)
  }

  func test_요청이_너무_잦다는_응답이면_남겨_둔다() {
    let transport = RecordingTransport(statuses: [429])
    let uploader = makeUploader(transport: transport)
    enqueue(2, with: uploader)

    uploader.upload(until: .distantFuture)

    XCTAssertEqual(transport.eventCounts, [2])
    XCTAssertEqual(outbox.count, 2)
  }

  func test_이백대_응답은_모두_받은_것으로_본다() {
    let transport = RecordingTransport(statuses: [204])
    let uploader = makeUploader(transport: transport)
    enqueue(2, with: uploader)

    uploader.upload(until: .distantFuture)

    XCTAssertEqual(outbox.count, 0)
  }

  func test_응답이_오지_않으면_정한_시간까지만_기다리고_남긴다() {
    let uploader = ExtensionEventUploader(
      outbox: outbox,
      transport: SilentTransport(),
      context: { [context] in context },
      isEnabled: { true }
    )
    enqueue(1, with: uploader)
    let started = Date()

    uploader.upload(until: Date().addingTimeInterval(0.3))

    XCTAssertLessThan(Date().timeIntervalSince(started), 3)
    XCTAssertEqual(outbox.count, 1)
  }

  func test_Debug_빌드는_원격_전송을_켰을_때만_보낸다() {
    XCTAssertFalse(isDeliveryEnabled(hasAPIKey: true, isDebugBuild: true, isDebugRemoteDeliveryEnabled: false))
    XCTAssertTrue(isDeliveryEnabled(hasAPIKey: true, isDebugBuild: true, isDebugRemoteDeliveryEnabled: true))
  }

  func test_Release_빌드는_Debug_설정과_상관없이_보낸다() {
    XCTAssertTrue(isDeliveryEnabled(hasAPIKey: true, isDebugBuild: false, isDebugRemoteDeliveryEnabled: false))
    XCTAssertTrue(isDeliveryEnabled(hasAPIKey: true, isDebugBuild: false, isDebugRemoteDeliveryEnabled: true))
  }

  func test_키가_없으면_어느_빌드도_보내지_않는다() {
    XCTAssertFalse(isDeliveryEnabled(hasAPIKey: false, isDebugBuild: false, isDebugRemoteDeliveryEnabled: true))
    XCTAssertFalse(isDeliveryEnabled(hasAPIKey: false, isDebugBuild: true, isDebugRemoteDeliveryEnabled: true))
  }

  func test_남겨_둔_이벤트는_다음_전송_때_같은_식별자로_나간다() throws {
    let transport = RecordingTransport(statuses: [503, 200])
    let uploader = makeUploader(transport: transport)
    enqueue(1, with: uploader)

    uploader.upload(until: .distantFuture)
    uploader.upload(until: .distantFuture)

    XCTAssertEqual(transport.insertIDs.count, 2)
    XCTAssertEqual(Set(transport.insertIDs).count, 1)
    XCTAssertEqual(outbox.count, 0)
  }

  func test_꺼져_있으면_보관함에_넣지_않고_보내지도_않는다() {
    let transport = RecordingTransport(statuses: [])
    let uploader = makeUploader(transport: transport, isEnabled: false)

    let isStored = uploader.enqueue(name: "memo_saved", properties: [:], occurredAt: Date())
    uploader.upload(until: .distantFuture)

    XCTAssertFalse(isStored)
    XCTAssertEqual(outbox.count, 0)
    XCTAssertEqual(transport.eventCounts, [])
  }

  func test_기기_식별자를_모르면_보내지_않고_남긴다() {
    let transport = RecordingTransport(statuses: [])
    let uploader = ExtensionEventUploader(
      outbox: outbox,
      transport: transport,
      context: { nil },
      isEnabled: { true }
    )
    enqueue(2, with: uploader)

    uploader.upload(until: .distantFuture)

    XCTAssertEqual(transport.eventCounts, [])
    XCTAssertEqual(outbox.count, 2)
  }

  func test_정한_시간이_지났으면_보내지_않는다() {
    let transport = RecordingTransport(statuses: [])
    let uploader = makeUploader(transport: transport)
    enqueue(2, with: uploader)

    uploader.upload(until: .distantPast)

    XCTAssertEqual(transport.eventCounts, [])
    XCTAssertEqual(outbox.count, 2)
  }

  func test_전송이_끝나면_알려_준다() {
    let transport = RecordingTransport(statuses: [200])
    let uploader = makeUploader(transport: transport)
    enqueue(1, with: uploader)
    let finished = expectation(description: "flush")

    uploader.flush { finished.fulfill() }

    wait(for: [finished], timeout: 5)
    XCTAssertEqual(outbox.count, 0)
  }

  func test_앱이_적어_둔_기기_식별자를_먼저_쓴다() {
    let stored = makeContext(storedDeviceID: "SDK-ID", idfv: "IDFV-1")
    let fallback = makeContext(storedDeviceID: nil, idfv: "IDFV-1")
    let empty = makeContext(storedDeviceID: "", idfv: "IDFV-1")

    XCTAssertEqual(stored?.deviceID, "SDK-ID")
    XCTAssertEqual(stored?.idfv, "IDFV-1")
    XCTAssertEqual(fallback?.deviceID, "IDFV-1")
    XCTAssertEqual(empty?.deviceID, "IDFV-1")
  }

  func test_쓸_수_있는_기기_식별자가_없으면_만들지_않는다() {
    XCTAssertNil(makeContext(storedDeviceID: nil, idfv: nil))
    XCTAssertNil(makeContext(storedDeviceID: nil, idfv: "00000000-0000-0000-0000-000000000000"))
  }

  private func isDeliveryEnabled(hasAPIKey: Bool, isDebugBuild: Bool, isDebugRemoteDeliveryEnabled: Bool) -> Bool {
    ExtensionEventUploader.isDeliveryEnabled(
      hasAPIKey: hasAPIKey,
      isDebugBuild: isDebugBuild,
      isDebugRemoteDeliveryEnabled: isDebugRemoteDeliveryEnabled
    )
  }

  private func makeUploader(transport: RecordingTransport, isEnabled: Bool = true) -> ExtensionEventUploader {
    let context = context
    return ExtensionEventUploader(
      outbox: outbox,
      transport: transport,
      context: { context },
      isEnabled: { isEnabled }
    )
  }

  private func enqueue(_ count: Int, with uploader: ExtensionEventUploader) {
    for index in 0..<count {
      uploader.enqueue(
        name: "memo_saved",
        properties: ["surface": "safari_extension"],
        occurredAt: Date(timeIntervalSince1970: TimeInterval(1_700_000_000 + index))
      )
    }
  }

  private func makeContext(storedDeviceID: String?, idfv: String?) -> ExtensionEventContext? {
    ExtensionEventUploader.makeContext(
      apiKey: "test-key",
      storedDeviceID: storedDeviceID,
      idfv: idfv,
      appVersion: "1.3.1",
      osName: "ios",
      osVersion: "26.5",
      deviceModel: "iPhone17,3",
      language: "ko-KR"
    )
  }

  private func event(_ name: String) -> OutboxEvent {
    OutboxEvent(insertID: UUID().uuidString, name: name, properties: [:], occurredAt: Date(timeIntervalSince1970: 0))
  }

  private func json(_ request: URLRequest) throws -> [String: Any] {
    let data = try XCTUnwrap(request.httpBody)
    return try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
  }
}

private struct SilentTransport: ExtensionEventTransport {
  func send(_ request: URLRequest, completion: @escaping @Sendable (Int?) -> Void) {}
}

private final class RecordingTransport: ExtensionEventTransport, @unchecked Sendable {
  private let lock = NSLock()
  private var statuses: [Int?]
  private var bodies: [[String: Any]] = []
  private var answers: [Int?] = []
  private let answersWhenEmpty: Bool

  init(statuses: [Int?], answersWhenEmpty: Bool = true) {
    self.statuses = statuses
    self.answersWhenEmpty = answersWhenEmpty
  }

  func send(_ request: URLRequest, completion: @escaping @Sendable (Int?) -> Void) {
    let (status, answers): (Int?, Bool) = lock.withLock {
      let body = request.httpBody.flatMap { try? JSONSerialization.jsonObject(with: $0) } as? [String: Any]
      bodies.append(body ?? [:])
      guard !statuses.isEmpty else {
        self.answers.append(nil)
        return (nil, answersWhenEmpty)
      }
      let status = statuses.removeFirst()
      self.answers.append(status)
      return (status, true)
    }
    if answers {
      completion(status)
    }
  }

  var acceptedTimes: [Int64] {
    lock.withLock {
      zip(bodies, answers).filter { $0.1 == 200 }.flatMap { body, _ in
        (body["events"] as? [[String: Any]] ?? []).compactMap { $0["time"] as? Int64 }
      }
    }
  }

  var eventCounts: [Int] {
    lock.withLock { bodies.map { ($0["events"] as? [[String: Any]])?.count ?? 0 } }
  }

  var insertIDs: [String] {
    lock.withLock {
      bodies.flatMap { ($0["events"] as? [[String: Any]] ?? []).compactMap { $0["insert_id"] as? String } }
    }
  }
}
