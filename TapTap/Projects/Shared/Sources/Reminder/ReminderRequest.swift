import Foundation
import Observation

public struct ReminderRequest: Equatable, Sendable {
  public let articleID: String
  public let kind: PlannedReminder.Kind

  public init(articleID: String, kind: PlannedReminder.Kind) {
    self.articleID = articleID
    self.kind = kind
  }

  public init?(userInfo: [AnyHashable: Any]) {
    guard
      let articleID = userInfo["articleID"] as? String,
      let kind = (userInfo["kind"] as? String).flatMap(PlannedReminder.Kind.init(rawValue:))
    else { return nil }
    self.init(articleID: articleID, kind: kind)
  }

  var userInfo: [String: String] {
    ["articleID": articleID, "kind": kind.rawValue]
  }
}

@MainActor
@Observable
public final class ReminderRouter {
  public static let shared = ReminderRouter()

  public var request: ReminderRequest?

  private init() {}

  public func take() -> ReminderRequest? {
    defer { request = nil }
    return request
  }
}
