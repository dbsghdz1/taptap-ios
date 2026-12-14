//
//  ExtensionAnalyticsQueue.swift
//  Core
//

import Foundation

public struct QueuedAnalyticsEvent: Sendable, Equatable {
  public let name: String
  public let properties: [String: String]
  public let occurredAt: Date
  public let isSentDirectly: Bool

  public init(name: String, properties: [String: String], occurredAt: Date, isSentDirectly: Bool = false) {
    self.name = name
    self.properties = properties
    self.occurredAt = occurredAt
    self.isSentDirectly = isSentDirectly
  }

  public var typedProperties: [String: ExtensionEventValue] {
    ExtensionEventTyping.typedProperties(properties)
  }
}

public enum ExtensionAnalyticsQueue {
  static let appGroupID = "group.com.nbs.dev.ADA.shared"
  private static let lock = NSLock()

  private static var store: ExtensionAnalyticsStore? {
    UserDefaults(suiteName: appGroupID).map {
      ExtensionAnalyticsStore(defaults: $0, sendDirectly: sendDirectly)
    }
  }

  public static func append(name: String, properties: [String: String]) {
    lock.withLock { store?.append(name: name, properties: properties) }
  }

  public static func appendOncePerInstall(name: String, properties: [String: String]) {
    lock.withLock { store?.appendOncePerInstall(name: name, properties: properties) }
  }

  public static func hasDeliveredOncePerInstall(name: String) -> Bool {
    store?.hasDeliveredOncePerInstall(name: name) ?? false
  }

  public static func drain() -> [QueuedAnalyticsEvent] {
    lock.withLock { store?.drain() ?? [] }
  }

  private static func sendDirectly(name: String, properties: [String: String], occurredAt: Date) -> Bool {
    #if os(iOS)
    return ExtensionEventUploader.shared.enqueue(name: name, properties: properties, occurredAt: occurredAt)
    #else
    return false
    #endif
  }
}

struct ExtensionAnalyticsStore {
  private static let storageKey = "analytics.pendingExtensionEvents"
  private static let sentOnceKeyPrefix = "analytics.sentOnce."
  private static let sentDirectlyOnceKeyPrefix = "analytics.sentDirectlyOnce."
  private static let sentDirectlyKey = "isSentDirectly"
  private static let maxCount = 200

  let defaults: UserDefaults
  let sendDirectly: (String, [String: String], Date) -> Bool

  private var pending: [[String: Any]] {
    defaults.array(forKey: Self.storageKey) as? [[String: Any]] ?? []
  }

  func append(name: String, properties: [String: String]) {
    store(name: name, properties: properties, isOncePerInstall: false)
  }

  func appendOncePerInstall(name: String, properties: [String: String]) {
    guard !hasDeliveredOncePerInstall(name: name),
          !pending.contains(where: { $0["name"] as? String == name }) else { return }

    store(name: name, properties: properties, isOncePerInstall: true)
  }

  func hasDeliveredOncePerInstall(name: String) -> Bool {
    defaults.bool(forKey: Self.sentOnceKeyPrefix + name)
  }

  func drain() -> [QueuedAnalyticsEvent] {
    let stored = pending
    defaults.removeObject(forKey: Self.storageKey)
    for entry in stored where entry["isOncePerInstall"] as? Bool == true {
      guard let name = entry["name"] as? String else { continue }
      defaults.set(true, forKey: Self.sentOnceKeyPrefix + name)
    }

    return stored.compactMap { entry in
      guard let name = entry["name"] as? String else { return nil }
      let properties = entry["properties"] as? [String: String] ?? [:]
      let timestamp = entry["occurredAt"] as? TimeInterval ?? Date().timeIntervalSince1970
      return QueuedAnalyticsEvent(
        name: name,
        properties: properties,
        occurredAt: Date(timeIntervalSince1970: timestamp),
        isSentDirectly: entry[Self.sentDirectlyKey] as? Bool ?? false
      )
    }
  }

  private func store(name: String, properties: [String: String], isOncePerInstall: Bool) {
    guard !name.isEmpty else { return }

    let occurredAt = Date()
    var entry: [String: Any] = [
      "name": name,
      "properties": properties,
      "occurredAt": occurredAt.timeIntervalSince1970,
      "isOncePerInstall": isOncePerInstall
    ]
    if isSentDirectly(name: name, properties: properties, occurredAt: occurredAt, isOncePerInstall: isOncePerInstall) {
      entry[Self.sentDirectlyKey] = true
    }

    var stored = pending
    stored.append(entry)

    if stored.count > Self.maxCount {
      stored.removeFirst(stored.count - Self.maxCount)
    }

    defaults.set(stored, forKey: Self.storageKey)
  }

  private func isSentDirectly(
    name: String,
    properties: [String: String],
    occurredAt: Date,
    isOncePerInstall: Bool
  ) -> Bool {
    let sentDirectlyOnceKey = Self.sentDirectlyOnceKeyPrefix + name
    if isOncePerInstall, defaults.bool(forKey: sentDirectlyOnceKey) {
      return true
    }
    guard sendDirectly(name, properties, occurredAt) else { return false }
    if isOncePerInstall {
      defaults.set(true, forKey: sentDirectlyOnceKey)
    }
    return true
  }
}
