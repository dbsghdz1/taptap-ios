//
//  AnalyticsUserProperty.swift
//  AnalyticsKit
//
//  Created by 홍 on 9/5/26.
//

import Foundation

public enum AnalyticsUserProperty: Equatable, Sendable {
  case hasOnboarded(Bool)

  case savedLinkCount(Int)

  case categoryCount(Int)

  case hasHighlighted(Bool)

  case hasActivatedExtension(Bool)

  case deviceShell(String)

  case isExtensionEnabled(Bool)

  case appLanguage(String)

  var name: String {
    switch self {
    case .hasOnboarded: return "has_onboarded"
    case .savedLinkCount: return "saved_link_count"
    case .categoryCount: return "category_count"
    case .hasHighlighted: return "has_highlighted"
    case .hasActivatedExtension: return "has_activated_extension"
    case .deviceShell: return "device_shell"
    case .isExtensionEnabled: return "extension_enabled"
    case .appLanguage: return "app_language"
    }
  }

  var value: AnalyticsValue {
    switch self {
    case .hasOnboarded(let value): return .bool(value)
    case .savedLinkCount(let count): return .countBucket(count)
    case .categoryCount(let count): return .countBucket(count)
    case .hasHighlighted(let value): return .bool(value)
    case .hasActivatedExtension(let value): return .bool(value)
    case .deviceShell(let shell): return .string(shell)
    case .isExtensionEnabled(let value): return .bool(value)
    case .appLanguage(let language): return .string(language)
    }
  }
}
