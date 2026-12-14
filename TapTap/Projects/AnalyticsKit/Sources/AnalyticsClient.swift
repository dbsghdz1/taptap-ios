//
//  AnalyticsClient.swift
//  AnalyticsKit
//
//  Created by 홍 on 9/5/26.
//

import Foundation

import ComposableArchitecture

public struct AnalyticsClient: Sendable {
  public var start: @Sendable () -> Void
  public var trackEvent: @Sendable (AnalyticsEvent) -> Void
  public var trackEventExcluding: @Sendable (AnalyticsEvent, Set<String>) -> Void
  public var setUserProperty: @Sendable (AnalyticsUserProperty) -> Void
  public var setUserID: @Sendable (String?) -> Void
  public var setCollectionEnabled: @Sendable (Bool) -> Void
  public var deviceIdentifier: @Sendable (String) -> String?

  public init(
    start: @escaping @Sendable () -> Void,
    trackEvent: @escaping @Sendable (AnalyticsEvent) -> Void,
    trackEventExcluding: @escaping @Sendable (AnalyticsEvent, Set<String>) -> Void,
    setUserProperty: @escaping @Sendable (AnalyticsUserProperty) -> Void,
    setUserID: @escaping @Sendable (String?) -> Void,
    setCollectionEnabled: @escaping @Sendable (Bool) -> Void,
    deviceIdentifier: @escaping @Sendable (String) -> String?
  ) {
    self.start = start
    self.trackEvent = trackEvent
    self.trackEventExcluding = trackEventExcluding
    self.setUserProperty = setUserProperty
    self.setUserID = setUserID
    self.setCollectionEnabled = setCollectionEnabled
    self.deviceIdentifier = deviceIdentifier
  }
}

public extension AnalyticsClient {
  func track(_ event: some AnalyticsEventConvertible) {
    trackEvent(event.event)
  }

  func track(_ event: ExtensionEvent) {
    trackEventExcluding(event.event, event.excludedProviders)
  }
}

public extension AnalyticsClient {
  static func live(service: AnalyticsService) -> AnalyticsClient {
    AnalyticsClient(
      start: { service.start() },
      trackEvent: { service.track($0) },
      trackEventExcluding: { service.track($0, excluding: $1) },
      setUserProperty: { service.setUserProperty($0) },
      setUserID: { service.setUserID($0) },
      setCollectionEnabled: { service.setCollectionEnabled($0) },
      deviceIdentifier: { service.deviceIdentifier(ofProvider: $0) }
    )
  }

  static let noop = AnalyticsClient(
    start: {},
    trackEvent: { _ in },
    trackEventExcluding: { _, _ in },
    setUserProperty: { _ in },
    setUserID: { _ in },
    setCollectionEnabled: { _ in },
    deviceIdentifier: { _ in nil }
  )
}

extension AnalyticsClient: DependencyKey {
  public static let liveValue = AnalyticsClient.live(service: .shared)

  public static let testValue = AnalyticsClient.noop

  public static let previewValue = AnalyticsClient.live(
    service: AnalyticsService(providers: [ConsoleAnalyticsProvider()])
  )
}

public extension DependencyValues {
  var analytics: AnalyticsClient {
    get { self[AnalyticsClient.self] }
    set { self[AnalyticsClient.self] = newValue }
  }
}
