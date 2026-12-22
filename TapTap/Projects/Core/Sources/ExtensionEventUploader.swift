#if os(iOS)
import Foundation
import UIKit

struct ExtensionEventContext: Equatable, Sendable {
  let apiKey: String
  let deviceID: String
  let idfv: String?
  let appVersion: String?
  let osName: String
  let osVersion: String
  let deviceModel: String
  let language: String?
  let appLanguage: String?
}

enum ExtensionEventRequest {
  static let endpoint = URL(string: "https://api2.amplitude.com/2/httpapi")!
  static let library = "taptap-extension/1"
  static let batchSize = 10

  static func urlRequest(
    events: [OutboxEvent],
    context: ExtensionEventContext,
    timeout: TimeInterval
  ) -> URLRequest? {
    guard let data = try? JSONSerialization.data(withJSONObject: body(events: events, context: context)) else {
      return nil
    }
    var request = URLRequest(url: endpoint)
    request.httpMethod = "POST"
    request.timeoutInterval = timeout
    request.setValue("application/json", forHTTPHeaderField: "Content-Type")
    request.httpBody = data
    return request
  }

  static func body(events: [OutboxEvent], context: ExtensionEventContext) -> [String: Any] {
    [
      "api_key": context.apiKey,
      "events": events.map { payload(for: $0, context: context) }
    ]
  }

  static func payload(for event: OutboxEvent, context: ExtensionEventContext) -> [String: Any] {
    var properties = ExtensionEventTyping.typedProperties(event.properties).mapValues(\.jsonValue)
    properties["occurred_at"] = ExtensionEventTyping.occurredAtText(event.occurredAt)
    properties["delivered_by"] = "direct"

    var payload: [String: Any] = [
      "device_id": context.deviceID,
      "event_type": event.name,
      "time": Int64((event.occurredAt.timeIntervalSince1970 * 1000).rounded()),
      "insert_id": event.insertID,
      "event_properties": properties,
      "platform": "iOS",
      "os_name": context.osName,
      "os_version": context.osVersion,
      "device_manufacturer": "Apple",
      "device_model": context.deviceModel,
      "ip": "$remote",
      "library": library
    ]
    if let appVersion = context.appVersion {
      payload["app_version"] = appVersion
    }
    if let language = context.language {
      payload["language"] = language
    }
    if let idfv = context.idfv {
      payload["idfv"] = idfv
    }
    var userProperties = userProperties(for: event.name) ?? [:]
    if let appLanguage = context.appLanguage {
      userProperties["app_language"] = appLanguage
    }
    if !userProperties.isEmpty {
      payload["user_properties"] = userProperties
    }
    return payload
  }

  static func userProperties(for eventName: String) -> [String: Any]? {
    switch eventName {
    case "highlight_created":
      return ["has_highlighted": true]
    case "extension_activated":
      return ["has_activated_extension": true]
    default:
      return nil
    }
  }
}

protocol ExtensionEventTransport: Sendable {
  func send(_ request: URLRequest, completion: @escaping @Sendable (Int?) -> Void)
}

struct URLSessionEventTransport: ExtensionEventTransport {
  private static let session: URLSession = {
    let configuration = URLSessionConfiguration.ephemeral
    configuration.waitsForConnectivity = false
    return URLSession(configuration: configuration)
  }()

  func send(_ request: URLRequest, completion: @escaping @Sendable (Int?) -> Void) {
    Self.session.dataTask(with: request) { _, response, _ in
      completion((response as? HTTPURLResponse)?.statusCode)
    }.resume()
  }
}

public final class ExtensionEventUploader: Sendable {
  public static let shared = ExtensionEventUploader(
    outbox: ExtensionEventOutbox.appGroup(ExtensionAnalyticsQueue.appGroupID),
    transport: URLSessionEventTransport(),
    context: { ExtensionEventUploader.liveContext() },
    isEnabled: { ExtensionEventUploader.isLiveDeliveryEnabled() }
  )

  private let outbox: ExtensionEventOutbox?
  private let transport: any ExtensionEventTransport
  private let context: @Sendable () -> ExtensionEventContext?
  private let isEnabled: @Sendable () -> Bool
  private let queue = DispatchQueue(label: "com.nbs.taptap.extension-event-uploader")

  init(
    outbox: ExtensionEventOutbox?,
    transport: any ExtensionEventTransport,
    context: @escaping @Sendable () -> ExtensionEventContext?,
    isEnabled: @escaping @Sendable () -> Bool
  ) {
    self.outbox = outbox
    self.transport = transport
    self.context = context
    self.isEnabled = isEnabled
  }

  @discardableResult
  func enqueue(name: String, properties: [String: String], occurredAt: Date) -> Bool {
    guard isEnabled(), let outbox else { return false }
    return outbox.enqueue(
      OutboxEvent(insertID: UUID().uuidString, name: name, properties: properties, occurredAt: occurredAt)
    )
  }

  public func flush(timeout: TimeInterval = 5, completion: (@Sendable () -> Void)? = nil) {
    let deadline = Date().addingTimeInterval(timeout)
    queue.async {
      self.upload(until: deadline)
      completion?()
    }
  }

  func upload(until deadline: Date) {
    guard isEnabled(), let outbox, let context = context() else { return }
    var attempted = Set<String>()

    while true {
      let batch = outbox.pending(limit: ExtensionEventRequest.batchSize)
      let insertIDs = Set(batch.map(\.event.insertID))
      guard !batch.isEmpty, attempted.isDisjoint(with: insertIDs) else { return }
      attempted.formUnion(insertIDs)

      switch send(batch, context: context, deadline: deadline) {
      case .accepted:
        outbox.remove(batch)
      case .rejected where batch.count == 1:
        outbox.remove(batch)
      case .rejected:
        guard sendOneByOne(batch, from: outbox, context: context, deadline: deadline) else { return }
      case .failed:
        return
      }
    }
  }

  private enum Outcome {
    case accepted
    case rejected
    case failed
  }

  private func sendOneByOne(
    _ batch: [StoredOutboxEvent],
    from outbox: ExtensionEventOutbox,
    context: ExtensionEventContext,
    deadline: Date
  ) -> Bool {
    for stored in batch {
      switch send([stored], context: context, deadline: deadline) {
      case .accepted, .rejected:
        outbox.remove([stored])
      case .failed:
        return false
      }
    }
    return true
  }

  private func send(_ events: [StoredOutboxEvent], context: ExtensionEventContext, deadline: Date) -> Outcome {
    let remaining = deadline.timeIntervalSinceNow
    guard remaining > 0,
          let request = ExtensionEventRequest.urlRequest(
            events: events.map(\.event),
            context: context,
            timeout: remaining
          ),
          let status = status(of: request, timeout: remaining) else { return .failed }

    switch status {
    case 200..<300:
      return .accepted
    case 400, 413:
      return .rejected
    default:
      return .failed
    }
  }

  private func status(of request: URLRequest, timeout: TimeInterval) -> Int? {
    let result = StatusBox()
    let semaphore = DispatchSemaphore(value: 0)
    transport.send(request) { status in
      result.set(status)
      semaphore.signal()
    }
    guard semaphore.wait(timeout: .now() + timeout) == .success else { return nil }
    return result.value
  }
}

public extension ExtensionEventUploader {
  static func saveDeviceID(_ deviceID: String?) {
    guard let deviceID, !deviceID.isEmpty else { return }
    defaults?.set(deviceID, forKey: DefaultsKey.deviceID)
  }

  static func setDebugRemoteDeliveryEnabled(_ isEnabled: Bool) {
    #if DEBUG
    defaults?.set(isEnabled, forKey: DefaultsKey.isRemoteDeliveryEnabled)
    #endif
  }
}

extension ExtensionEventUploader {
  enum DefaultsKey {
    static let deviceID = "analytics.amplitudeDeviceID"
    static let isRemoteDeliveryEnabled = "analytics.isRemoteDeliveryEnabled"
  }

  static var defaults: UserDefaults? {
    UserDefaults(suiteName: ExtensionAnalyticsQueue.appGroupID)
  }

  static func isLiveDeliveryEnabled() -> Bool {
    isDeliveryEnabled(
      hasAPIKey: apiKey != nil,
      isDebugBuild: isDebugBuild,
      isDebugRemoteDeliveryEnabled: defaults?.bool(forKey: DefaultsKey.isRemoteDeliveryEnabled) ?? false
    )
  }

  static func isDeliveryEnabled(hasAPIKey: Bool, isDebugBuild: Bool, isDebugRemoteDeliveryEnabled: Bool) -> Bool {
    guard hasAPIKey else { return false }
    return isDebugBuild ? isDebugRemoteDeliveryEnabled : true
  }

  private static var isDebugBuild: Bool {
    #if DEBUG
    return true
    #else
    return false
    #endif
  }

  static func liveContext() -> ExtensionEventContext? {
    guard let apiKey else { return nil }
    let idfv = UIDevice.current.identifierForVendor?.uuidString
    return makeContext(
      apiKey: apiKey,
      storedDeviceID: defaults?.string(forKey: DefaultsKey.deviceID),
      idfv: idfv,
      appVersion: containingAppBundle?.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String,
      osName: UIDevice.current.systemName.lowercased(),
      osVersion: UIDevice.current.systemVersion,
      deviceModel: deviceModel,
      language: Locale.preferredLanguages.first,
      appLanguage: containingAppBundle.flatMap { DisplayLanguage.current(bundle: $0) }
    )
  }

  static func makeContext(
    apiKey: String,
    storedDeviceID: String?,
    idfv: String?,
    appVersion: String?,
    osName: String,
    osVersion: String,
    deviceModel: String,
    language: String?,
    appLanguage: String? = nil
  ) -> ExtensionEventContext? {
    let validIDFV = idfv.flatMap { $0 == emptyIDFV ? nil : $0 }
    let stored = storedDeviceID.flatMap { $0.isEmpty ? nil : $0 }
    guard let deviceID = stored ?? validIDFV else { return nil }
    return ExtensionEventContext(
      apiKey: apiKey,
      deviceID: deviceID,
      idfv: validIDFV,
      appVersion: appVersion,
      osName: osName,
      osVersion: osVersion,
      deviceModel: deviceModel,
      language: language,
      appLanguage: appLanguage
    )
  }

  private static let emptyIDFV = "00000000-0000-0000-0000-000000000000"

  private static let containingAppBundle: Bundle? = {
    var url = Bundle.main.bundleURL
    if url.pathExtension == "appex" {
      url = url.deletingLastPathComponent().deletingLastPathComponent()
    }
    return Bundle(url: url)
  }()

  private static let apiKey: String? = {
    guard let value = containingAppBundle?.object(forInfoDictionaryKey: "AMPLITUDE_API_KEY") as? String else {
      return nil
    }
    let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
    return trimmed.isEmpty ? nil : trimmed
  }()

  private static let deviceModel: String = {
    var size = 0
    sysctlbyname("hw.machine", nil, &size, nil, 0)
    guard size > 0 else { return "unknown" }
    var value = [CChar](repeating: 0, count: size)
    guard sysctlbyname("hw.machine", &value, &size, nil, 0) == 0 else { return "unknown" }
    let machine = String(cString: value)
    return machine == "i386" || machine == "x86_64" ? "Simulator" : machine
  }()
}

private final class StatusBox: @unchecked Sendable {
  private let lock = NSLock()
  private var status: Int?

  var value: Int? {
    lock.withLock { status }
  }

  func set(_ status: Int?) {
    lock.withLock { self.status = status }
  }
}
#endif
