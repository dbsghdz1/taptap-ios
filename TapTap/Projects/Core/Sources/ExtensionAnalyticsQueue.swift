//
//  ExtensionAnalyticsQueue.swift
//  Core
//

import Foundation

public struct QueuedAnalyticsEvent: Sendable, Equatable {
  public let name: String
  public let properties: [String: String]
  public let occurredAt: Date

  public init(name: String, properties: [String: String], occurredAt: Date) {
    self.name = name
    self.properties = properties
    self.occurredAt = occurredAt
  }
}

public enum ExtensionAnalyticsQueue {
  private static let appGroupID = "group.com.nbs.dev.ADA.shared"
  private static let storageKey = "analytics.pendingExtensionEvents"
  private static let sentOnceKeyPrefix = "analytics.sentOnce."
  private static let maxCount = 200
  private static let lock = NSLock()

  private static var defaults: UserDefaults? {
    UserDefaults(suiteName: appGroupID)
  }

  public static func append(name: String, properties: [String: String]) {
    lock.withLock { store(name: name, properties: properties, isOncePerInstall: false) }
  }

  private static func store(name: String, properties: [String: String], isOncePerInstall: Bool) {
    guard let defaults, !name.isEmpty else { return }

    var stored = defaults.array(forKey: storageKey) as? [[String: Any]] ?? []
    stored.append([
      "name": name,
      "properties": properties,
      "occurredAt": Date().timeIntervalSince1970,
      "isOncePerInstall": isOncePerInstall
    ])

    if stored.count > maxCount {
      stored.removeFirst(stored.count - maxCount)
    }

    defaults.set(stored, forKey: storageKey)
  }

  public static func appendOncePerInstall(name: String, properties: [String: String]) {
    lock.withLock {
      guard let defaults else { return }
      let pending = defaults.array(forKey: storageKey) as? [[String: Any]] ?? []
      guard !defaults.bool(forKey: sentOnceKeyPrefix + name),
            !pending.contains(where: { $0["name"] as? String == name }) else { return }

      store(name: name, properties: properties, isOncePerInstall: true)
    }
  }

  public static func hasDeliveredOncePerInstall(name: String) -> Bool {
    defaults?.bool(forKey: sentOnceKeyPrefix + name) ?? false
  }

  public static func drain() -> [QueuedAnalyticsEvent] {
    let stored: [[String: Any]] = lock.withLock {
      guard let defaults else { return [] }
      let pending = defaults.array(forKey: storageKey) as? [[String: Any]] ?? []
      defaults.removeObject(forKey: storageKey)
      for entry in pending where entry["isOncePerInstall"] as? Bool == true {
        guard let name = entry["name"] as? String else { continue }
        defaults.set(true, forKey: sentOnceKeyPrefix + name)
      }
      return pending
    }

    return stored.compactMap { entry in
      guard let name = entry["name"] as? String else { return nil }
      let properties = entry["properties"] as? [String: String] ?? [:]
      let timestamp = entry["occurredAt"] as? TimeInterval ?? Date().timeIntervalSince1970
      return QueuedAnalyticsEvent(
        name: name,
        properties: properties,
        occurredAt: Date(timeIntervalSince1970: timestamp)
      )
    }
  }
}
