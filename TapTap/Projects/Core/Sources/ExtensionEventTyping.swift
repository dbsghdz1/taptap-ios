import Foundation

public enum ExtensionEventValue: Equatable, Sendable {
  case string(String)
  case int(Int)
  case bool(Bool)

  public var jsonValue: Any {
    switch self {
    case .string(let value): return value
    case .int(let value): return value
    case .bool(let value): return value
    }
  }
}

public enum ExtensionEventTyping {
  public static func typedProperties(_ properties: [String: String]) -> [String: ExtensionEventValue] {
    properties.reduce(into: [String: ExtensionEventValue]()) { result, property in
      result[property.key] = typedValue(forKey: property.key, rawValue: property.value)
    }
  }

  public static func typedValue(forKey key: String, rawValue: String) -> ExtensionEventValue {
    switch key {
    case "is_edit", "is_practice", "is_granted", "is_change":
      return .bool(rawValue == "true")
    case "text_length", "count", "lead_hours":
      return Int(rawValue).map(ExtensionEventValue.int) ?? .string(rawValue)
    default:
      return .string(rawValue)
    }
  }

  public static func occurredAtText(_ date: Date) -> String {
    formatter.string(from: date)
  }

  private static let formatter: ISO8601DateFormatter = {
    let formatter = ISO8601DateFormatter()
    formatter.formatOptions = [.withInternetDateTime]
    return formatter
  }()
}
