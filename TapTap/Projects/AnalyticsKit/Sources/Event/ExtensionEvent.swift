//
//  ExtensionEvent.swift
//  AnalyticsKit
//
//  Created by 홍 on 9/7/26.
//

import Foundation

public struct ExtensionEvent: AnalyticsEventConvertible {
  public enum DeliveryTrigger: String, Sendable {
    case appLaunch = "app_launch"
    case foreground
  }

  private let name: String
  private let parameters: [String: AnalyticsValue]
  private let occurredAt: Date
  private let deliveredBy: DeliveryTrigger
  private let isSentDirectly: Bool

  public init(
    name: String,
    parameters: [String: AnalyticsValue],
    occurredAt: Date,
    deliveredBy: DeliveryTrigger,
    isSentDirectly: Bool = false
  ) {
    self.name = name
    self.parameters = parameters
    self.occurredAt = occurredAt
    self.deliveredBy = deliveredBy
    self.isSentDirectly = isSentDirectly
  }

  var excludedProviders: Set<String> {
    isSentDirectly ? [AmplitudeAnalyticsProvider.providerIdentifier] : []
  }

  public var event: AnalyticsEvent {
    var parameters = self.parameters
    parameters["occurred_at"] = .string(Self.formatter.string(from: occurredAt))
    parameters["delivered_by"] = .string(deliveredBy.rawValue)

    return AnalyticsEvent(name: name, parameters: parameters)
  }

  private static let formatter: ISO8601DateFormatter = {
    let formatter = ISO8601DateFormatter()
    formatter.formatOptions = [.withInternetDateTime]
    return formatter
  }()
}
